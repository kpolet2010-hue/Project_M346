#!/usr/bin/env bash
set -euo pipefail

# TODO: Rerunability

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
create_public_bucket() {
    local bucket="$1"
    local mode="$2" # "write" = PublicWrite, "read" = PublicRead
    
    aws s3 mb "s3://$bucket"
    
    aws s3api put-public-access-block \
      --bucket "$bucket" \
      --public-access-block-configuration \
      "BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false"
    
    local policy
    if [[ "$mode" == "write" ]]; then
        policy='{
            "Version": "2012-10-17",
            "Statement": [{
                    "Sid": "PublicWrite",
                    "Effect": "Allow",
                    "Principal": "*",
                    "Action": "s3:PutObject",
                    "Resource": "arn:aws:s3:::'"$bucket"'/*"
            }]
        }'
    else
        policy='{
            "Version": "2012-10-17",
            "Statement": [{
                    "Sid": "PublicRead",
                    "Effect": "Allow",
                    "Principal": "*",
                    "Action": "s3:GetObject",
                    "Resource": "arn:aws:s3:::'"$bucket"'/*"
            }]
        }'
    fi
    
    aws s3api put-bucket-policy --bucket "$bucket" --policy "$policy"
}

# ----------
# -- MAIN --
# ----------
mkdir -p out
rm -f "out/$ZIP_FILE"

OUT_PATH="$(pwd)/out/$ZIP_FILE"
(cd "$SOURCE_FOLDER" && npm ci --no-audit --no-fund && zip -r "$OUT_PATH" .)

create_public_bucket "$INPUT_BUCKET" write
create_public_bucket "$OUTPUT_BUCKET" read

FUNCTION_ARN="$(aws lambda create-function \
  --function-name "$FUNCTION_NAME" \
  --runtime "$RUNTIME" \
  --handler "$HANDLER" \
  --role "$ROLE_ARN" \
  --zip-file "fileb://out/$ZIP_FILE" \
  --environment "Variables={OUTPUT_BUCKET=$OUTPUT_BUCKET}" \
  --query FunctionArn --output text)"

aws lambda wait function-active-v2 --function-name "$FUNCTION_NAME"

aws lambda add-permission \
  --function-name "$FUNCTION_NAME" \
  --statement-id "AllowS3InvokeFromInputBucket" \
  --action "lambda:InvokeFunction" \
  --principal "s3.amazonaws.com" \
  --source-arn "arn:aws:s3:::${INPUT_BUCKET}" \
  --source-account "$ACCOUNT_ID"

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