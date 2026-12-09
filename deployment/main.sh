#!/usr/bin/env bash
set -euo pipefail

# ---------------
# -- VARIABLES --
# ---------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${ENV_FILE:-$SCRIPT_DIR/../.env}"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Env file not found: $ENV_FILE" >&2
  exit 1
fi

set -a
source "$ENV_FILE"
set +a

: "${INPUT_BUCKET:?missing in $ENV_FILE}"
: "${OUTPUT_BUCKET:?missing in $ENV_FILE}"
: "${FUNCTION_NAME:?missing in $ENV_FILE}"
: "${RUNTIME:?missing in $ENV_FILE}"
: "${HANDLER:?missing in $ENV_FILE}"
: "${REGION:?missing in $ENV_FILE}"
: "${SOURCE_FOLDER:?missing in $ENV_FILE}"
: "${ZIP_FILE:?missing in $ENV_FILE}"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/LabRole"

export AWS_DEFAULT_REGION="$REGION"

# ----------------------
# -- HELPER FUNCTIONS --
# ----------------------
bucket_exists() {
    aws s3api head-bucket --bucket "$1" >/dev/null 2>&1
}

function_exists() {
    aws lambda get-function --function-name "$1" >/dev/null 2>&1
}

create_public_bucket() {
    local bucket="$1"
    local mode="$2" # "write" = PublicWrite, "read" = PublicRead

    if bucket_exists "$bucket"; then
        echo "Bucket $bucket exists, skipping creation"
    else
        echo "Creating bucket $bucket"
        aws s3 mb "s3://$bucket"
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
          --environment "Variables={OUTPUT_BUCKET=$OUTPUT_BUCKET}" >/dev/null
        aws lambda wait function-updated-v2 --function-name "$FUNCTION_NAME"
    else
        echo "Creating function $FUNCTION_NAME"
        aws lambda create-function \
          --function-name "$FUNCTION_NAME" \
          --runtime "$RUNTIME" \
          --handler "$HANDLER" \
          --role "$ROLE_ARN" \
          --zip-file "fileb://out/$ZIP_FILE" \
          --environment "Variables={OUTPUT_BUCKET=$OUTPUT_BUCKET}" >/dev/null
        aws lambda wait function-active-v2 --function-name "$FUNCTION_NAME"
    fi

    FUNCTION_ARN="$(aws lambda get-function \
      --function-name "$FUNCTION_NAME" \
      --query Configuration.FunctionArn --output text)"
}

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
mkdir -p out
rm -f "out/$ZIP_FILE"

OUT_PATH="$(pwd)/out/$ZIP_FILE"
(cd "$SOURCE_FOLDER" && npm ci --no-audit --no-fund && zip -qr "$OUT_PATH" .)

create_public_bucket "$INPUT_BUCKET" write
create_public_bucket "$OUTPUT_BUCKET" read

deploy_lambda
add_s3_invoke_permission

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