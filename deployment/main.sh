#!/usr/bin/env bash
#
# Deployed den Face Recognition Script mit einem input und output bucket auf AWS
#
# Verwendung:
#   main.sh
#   .env Datei in ../.env
#
# Dependencies: zip, aws cli, npm
# Autor: Alexander Wolf
# Datum: 2026-12-16
# Version: 1.0.0

# -------------
# -- Quellen --
# -------------
# Bash:
# source:             https://www.gnu.org/software/bash/manual/html_node/Bash-Builtins.html
# set -euo pipefail:  https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html
# :?                  https://www.gnu.org/software/bash/manual/html_node/Shell-Parameter-Expansion.html
# Funktionen:         https://www.gnu.org/software/bash/manual/html_node/Shell-Functions.html
#
# Tools:
#   zip: https://manpages.ubuntu.com/manpages/noble/man1/zip.1.html
#   npm: https://docs.npmjs.com/cli/commands/npm-ci
#
# AWS CLI:
#   Umgebungsvariablen (AWS_DEFAULT_REGION): https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-envvars.html
#   Parameter aus Dateien (fileb://):        https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-parameters-file.html
#   --query / --output text:                 https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-filter.html
#
# AWS CLI Befehle:
#   sts get-caller-identity:              https://docs.aws.amazon.com/cli/latest/reference/sts/get-caller-identity.html
#   s3 mb:                                https://docs.aws.amazon.com/cli/latest/reference/s3/mb.html
#   s3api head-bucket:                    https://docs.aws.amazon.com/cli/latest/reference/s3api/head-bucket.html
#   s3api put-public-access-block:        https://docs.aws.amazon.com/cli/latest/reference/s3api/put-public-access-block.html
#   s3api put-bucket-policy:              https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-policy.html
#   s3api put-bucket-notification-configuration:
#                                         https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-notification-configuration.html
#   lambda get-function:                  https://docs.aws.amazon.com/cli/latest/reference/lambda/get-function.html
#   lambda create-function:               https://docs.aws.amazon.com/cli/latest/reference/lambda/create-function.html
#   lambda update-function-code:          https://docs.aws.amazon.com/cli/latest/reference/lambda/update-function-code.html
#   lambda update-function-configuration: https://docs.aws.amazon.com/cli/latest/reference/lambda/update-function-configuration.html
#   lambda wait function-active-v2:       https://docs.aws.amazon.com/cli/latest/reference/lambda/wait/function-active-v2.html
#   lambda wait function-updated-v2:      https://docs.aws.amazon.com/cli/latest/reference/lambda/wait/function-updated-v2.html
#   lambda add-permission:                https://docs.aws.amazon.com/cli/latest/reference/lambda/add-permission.html
#   lambda remove-permission:             https://docs.aws.amazon.com/cli/latest/reference/lambda/remove-permission.html

# Bei Fehlern, ungesetzten Variablen und fehlgeschlagenen Pipelines sofort abbrechen 
set -euo pipefail

# ---------------
# -- VARIABLES --
# ---------------

# Verzeichnis des Scripts holen
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Falls ENV_FILE Variable nicht gesetzt ist, den Standardpfad für die .env Datei nehmen
ENV_FILE="${ENV_FILE:-$SCRIPT_DIR/../.env}"

# Fehlermeldung und exit 1, falls ENV_FILE nicht existiert
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Env file not found: $ENV_FILE" >&2
  exit 1
fi

# .env Datei laden
set -a
source "$ENV_FILE"
set +a

# Validierung der notwendigen Variablen, die von der .env Datei geladen wurden
: "${INPUT_BUCKET:?missing in $ENV_FILE}"
: "${OUTPUT_BUCKET:?missing in $ENV_FILE}"
: "${FUNCTION_NAME:?missing in $ENV_FILE}"
: "${RUNTIME:?missing in $ENV_FILE}"
: "${HANDLER:?missing in $ENV_FILE}"
: "${REGION:?missing in $ENV_FILE}"
: "${SOURCE_FOLDER:?missing in $ENV_FILE}"
: "${ZIP_FILE:?missing in $ENV_FILE}"

# Account ID und Role ARN von der aws cli nehmen für spätere commands
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/LabRole"

# AWS Region exportieren, damit aws cli diese verwendet
export AWS_DEFAULT_REGION="$REGION"

# ----------------------
# -- HELPER FUNCTIONS --
# ----------------------

#######################################
# Prüft, ob ein bucket bereits existiert
#
# Arguments:
#   $1 - Bucket Name
#
# Outputs: Nichts
#
# Returns:
#   0 - Bucket existiert und ist für den aktuellen Benutzer zugreifbar
#   1 - Bucket existiert nicht, oder der Zugriff ist nicht erlaubt
#       (z. B. 404 Not Found, 403 Forbidden, Netzwerk- oder Credentials-Fehler)
#######################################
bucket_exists() {
    aws s3api head-bucket --bucket "$1" >/dev/null 2>&1
}

#######################################
# Prüft, ob eine funktion bereits existiert
#
# Arguments:
#   $1 - Function Name
#
# Outputs: Nichts
#
# Returns:
#   0 - Funktion existiert und ist für den aktuellen Benutzer zugreifbar
#   1 - Funktion existiert nicht, oder der Zugriff ist nicht erlaubt
#       (z. B. 404 Not Found, 403 Forbidden, Netzwerk- oder Credentials-Fehler)
#######################################
function_exists() {
    aws lambda get-function --function-name "$1" >/dev/null 2>&1
}

#######################################
# Erstellt einen Bucket (falls noch nicht vorhanden) und macht ihn öffentlich
# lesbar oder beschreibbar.
#
# Ablauf:
#   1. Bucket anlegen falls er noch nicht bereits angelegt ist
#   2. Block-Public-Access-Einstellungen deaktivieren
#   3. Bucket Policy für anonymen Zugriff setzen
#
# Arguments:
#   $1 - Bucket Name
#   $2 - Modus:
#          "write" - öffentlicher Schreibzugriff (s3:PutObject, Sid "PublicWrite")
#          "read"  - öffentlicher Lesezugriff (s3:GetObject, Sid "PublicRead");
#                    jeder andere Wert wird ebenfalls als "read" behandelt
#
# Outputs: Statusmeldung, ob der Bucket angelegt oder übersprungen wurde
#
#######################################
create_public_bucket() {
    local bucket="$1"
    local mode="$2"

    if bucket_exists "$bucket"; then
        echo "Bucket $bucket exists, skipping creation"
    else
        echo "Creating bucket $bucket"
        aws s3 mb "s3://$bucket" >/dev/null
    fi

    # Die folgenden Aufrufe überschreiben nur
    aws s3api put-public-access-block \
      --bucket "$bucket" \
      --public-access-block-configuration \
      "BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false"

    local action
    local sid
    if [[ "$mode" == "write" ]]; then
        sid="PublicWrite"; action="s3:PutObject"
    else
        sid="PublicRead"; action="s3:GetObject"
    fi

    local policy
    policy='{
        "Version": "2012-10-17",
        "Statement": [{
            "Sid": "'"$sid"'",
            "Effect": "Allow",
            "Principal": "*",
            "Action": "'"$action"'",
            "Resource": "arn:aws:s3:::'"$bucket"'/*"
        }]
    }'

    aws s3api put-bucket-policy --bucket "$bucket" --policy "$policy"
}


#######################################
# Legt die Lambda-Funktion neu an oder aktualisiert Code und Konfiguration, 
# falls sie bereits existiert. Wartet jeweils bis die Funktion bereit ist 
# und speichert ihre ARN.
#
# Ablauf (Funktion existiert):
#   1. Code aus out/$ZIP_FILE hochladen und warten
#   2. Konfiguration (Runtime, Handler, Rolle, Umgebungsvariablen) aktualisieren
# Ablauf (Funktion existiert nicht):
#   1. Funktion mit Code und Konfiguration erstellen und warten
#
# Globals:
#   FUNCTION_NAME - (lesend) Name der Lambda-Funktion
#   ZIP_FILE      - (lesend) Dateiname des Deployment-Pakets in out/
#   RUNTIME       - (lesend) Lambda-Runtime
#   HANDLER       - (lesend) Handler der Funktion
#   ROLE_ARN      - (lesend) ARN der Ausführungsrolle
#   OUTPUT_BUCKET - (lesend) Wird als Umgebungsvariable OUTPUT_BUCKET übergeben
#   FUNCTION_ARN  - (schreibend) ARN der deployten Funktion
#
# Outputs: Statusmeldung, ob die Funktion erstellt oder aktualisiert wird
#
#######################################
deploy_lambda() {
    if function_exists "$FUNCTION_NAME"; then
        echo "Function $FUNCTION_NAME exists, updating code and configuration"

        aws lambda update-function-code \
          --function-name "$FUNCTION_NAME" \
          --zip-file "fileb://out/$ZIP_FILE" >/dev/null
        aws lambda wait function-updated-v2 --function-name "$FUNCTION_NAME"

        aws lambda update-function-configuration \
          --function-name "$FUNCTION_NAME" \
          --runtime "$RUNTIME" \
          --handler "$HANDLER" \
          --role "$ROLE_ARN" \
          --timeout 30 \
          --memory-size 256 \
          --environment "Variables={OUTPUT_BUCKET=$OUTPUT_BUCKET}" >/dev/null
        aws lambda wait function-updated-v2 --function-name "$FUNCTION_NAME"
    else
        echo "Creating function $FUNCTION_NAME"
        aws lambda create-function \
          --function-name "$FUNCTION_NAME" \
          --runtime "$RUNTIME" \
          --handler "$HANDLER" \
          --role "$ROLE_ARN" \
          --timeout 30 \
          --memory-size 256 \
          --zip-file "fileb://out/$ZIP_FILE" \
          --environment "Variables={OUTPUT_BUCKET=$OUTPUT_BUCKET}" >/dev/null
        aws lambda wait function-active-v2 --function-name "$FUNCTION_NAME"
    fi

    FUNCTION_ARN="$(aws lambda get-function \
      --function-name "$FUNCTION_NAME" \
      --query Configuration.FunctionArn --output text)"
}

#######################################
# Erlaubt dem S3-Service die Lambda-Funktion aus dem Input-Bucket heraus
# aufzurufen (für S3-Event-Benachrichtigungen).
#
# Eine bereits vorhandene Permission mit gleicher Statement-ID wird zuerst 
# entfernt und dann neu angelegt, da add-permission bei einer bestehenden 
# ID mit einem Fehler abbricht.
#
# Globals:
#   FUNCTION_NAME - (lesend) Name der Lambda-Funktion
#   INPUT_BUCKET  - (lesend) Input Bucket Name
#   ACCOUNT_ID    - (lesend) AWS-Account-ID
#
# Arguments:
#   Keine
#
# Outputs: Nichts (Ausgaben der AWS-Aufrufe werden nach /dev/null verworfen)
#
#######################################
add_s3_invoke_permission() {
    local sid="AllowS3InvokeFromInputBucket"

    # Alte Permission entfernen (falls vorhanden), dann neu setzen
    aws lambda remove-permission \
      --function-name "$FUNCTION_NAME" \
      --statement-id "$sid" >/dev/null 2>&1 || true

    aws lambda add-permission \
      --function-name "$FUNCTION_NAME" \
      --statement-id "$sid" \
      --action "lambda:InvokeFunction" \
      --principal "s3.amazonaws.com" \
      --source-arn "arn:aws:s3:::${INPUT_BUCKET}" \
      --source-account "$ACCOUNT_ID" >/dev/null
}

# ----------
# -- MAIN --
# ----------

# Erstellt out/ Ordner
mkdir -p out
# Löscht temporäre ZIP Datei
rm -f "out/$ZIP_FILE"

# Pfad, wo die ZIP Datei hin soll
OUT_PATH="$(pwd)/out/$ZIP_FILE"
# Ändert den Pfad zum Ordner des Scripts, installiert die npm Pakete
# und erstellt ein zip-Archiv
(cd "$SOURCE_FOLDER" && npm ci --no-audit --no-fund > /dev/null 2>&1 && zip -qr "$OUT_PATH" . > /dev/null)

# Erstellt beide Buckets mit den benötigten Berechtigungen
create_public_bucket "$INPUT_BUCKET" write
create_public_bucket "$OUTPUT_BUCKET" read

# Erstellt die Lambda Funktion, falls nicht vorhanden, sonst wird sie geupdated
deploy_lambda
# Gibt dem S3-Service die benötigten Berechtigungen für den Aufruf der Lambda
# Funktion aus dem Input Bucket
add_s3_invoke_permission

# Erstellt die S3-Event-Benachrichtigung, damit falls etwas im Input Bucket landet
# die Funktion aufgerufen wird
aws s3api put-bucket-notification-configuration \
  --bucket "$INPUT_BUCKET" \
  --notification-configuration "{
      \"LambdaFunctionConfigurations\": [
        {
          \"Id\": \"facerecognition-on-upload\",
          \"LambdaFunctionArn\": \"$FUNCTION_ARN\",
          \"Events\": [\"s3:ObjectCreated:*\"]
        }
      ]
  }"

echo "Done."