#!/usr/bin/env bash
set -e

# ============================================
# CONFIGURATION SECTION
# ============================================

# Docker Image Configuration
IMAGE_NAME="shopwise"
IMAGE_TAG="latest"

# GitHub Configuration
GITHUB_USERNAME="Cwendee"
REPOSITORY_NAME="shopwise-app-code"
APPLICATION_CODE_FILE_NAME="shopwise"

# RDS Database Configuration
RDS_ENDPOINT="dev-shopwise-db.c65g6a0kc6ht.us-east-1.rds.amazonaws.com"
RDS_DB_NAME="applicationdb"
RDS_DB_USERNAME="admin"

# Application Configuration
DOMAIN_NAME="www.pruddieverse.com"

# AWS Secrets Manager Configuration
SECRET_NAME="dev-shopwise-secrets"
AWS_REGION="us-east-1"

echo "============================================"
echo "Starting Docker build process for $IMAGE_NAME..."
echo "Retrieving secrets from AWS Secrets Manager..."
echo "============================================"

# ============================================
# RETRIEVE SECRETS FROM AWS SECRETS MANAGER
# ============================================

SECRET_JSON=$(aws secretsmanager get-secret-value \
    --secret-id "$SECRET_NAME" \
    --region "$AWS_REGION" \
    --query SecretString \
    --output text)

if [ $? -ne 0 ]; then
    echo "❌ Error: Failed to retrieve secrets from AWS Secrets Manager"
    exit 1
fi

# Parse JSON using jq
PERSONAL_ACCESS_TOKEN=$(echo "$SECRET_JSON" | jq -r '.personal_access_token')
RDS_DB_PASSWORD=$(echo "$SECRET_JSON" | jq -r '.password')

# Validate secrets
if [[ -z "$PERSONAL_ACCESS_TOKEN" || -z "$RDS_DB_PASSWORD" ]]; then
    echo "❌ Error: Failed to parse secrets from JSON"
    exit 1
fi

echo "✔ Secrets retrieved and validated successfully!"

# ============================================
# PREPARE BUILDKIT SECRETS
# ============================================

export DOCKER_BUILDKIT=1

# Create temporary secret files
echo -n "$PERSONAL_ACCESS_TOKEN" > personal_access_token.secret
echo -n "$RDS_DB_PASSWORD" > rds_db_password.secret

echo "============================================"
echo "Building Docker image using BuildKit secrets"
echo "============================================"

# ============================================
# DOCKER BUILD
# ============================================

docker build \
    --secret id=personal_access_token,src=personal_access_token.secret \
    --secret id=rds_db_password,src=rds_db_password.secret \
    --build-arg GITHUB_USERNAME="$GITHUB_USERNAME" \
    --build-arg REPOSITORY_NAME="$REPOSITORY_NAME" \
    --build-arg APPLICATION_CODE_FILE_NAME="$APPLICATION_CODE_FILE_NAME" \
    --build-arg RDS_ENDPOINT="$RDS_ENDPOINT" \
    --build-arg RDS_DB_NAME="$RDS_DB_NAME" \
    --build-arg RDS_DB_USERNAME="$RDS_DB_USERNAME" \
    --build-arg DOMAIN_NAME="$DOMAIN_NAME" \
    -t "${IMAGE_NAME}:${IMAGE_TAG}" .

# Clean up secret files
rm -f personal_access_token.secret rds_db_password.secret

if [ $? -eq 0 ]; then
    echo "============================================"
    echo "✔ Docker image '${IMAGE_NAME}:${IMAGE_TAG}' built successfully!"
    echo "============================================"
else
    echo "❌ Docker build failed."
    exit 1
fi
