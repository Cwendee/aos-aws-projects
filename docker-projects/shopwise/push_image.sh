#!/bin/bash

# ============================================
# CONFIGURATION SECTION
# ============================================

ECR_REPO_NAME="shopwise"
LOCAL_IMAGE_NAME="shopwise"
IMAGE_TAG="latest"
AWS_REGION="us-east-1"
AWS_ACCOUNT_ID="851890292046"

# ============================================
# CHECK IF ECR REPOSITORY EXISTS
# ============================================

echo "Checking if ECR repository exists..."

aws ecr describe-repositories \
    --repository-names "$ECR_REPO_NAME" \
    --region "$AWS_REGION" >/dev/null 2>&1

if [ $? -eq 0 ]; then
    echo "✅ Repository already exists. Skipping creation."
else
    echo "⚠️ Repository does not exist. Creating repository..."
    aws ecr create-repository \
        --repository-name "$ECR_REPO_NAME" \
        --region "$AWS_REGION"

    if [ $? -eq 0 ]; then
        echo "✅ Repository created successfully!"
    else
        echo "❌ Failed to create ECR repository."
        exit 1
    fi
fi

# ============================================
# TAG AND PUSH DOCKER IMAGE
# ============================================

ECR_URI="$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$ECR_REPO_NAME:$IMAGE_TAG"

echo "Tagging Docker image..."
docker tag "$LOCAL_IMAGE_NAME:$IMAGE_TAG" "$ECR_URI"

if [ $? -ne 0 ]; then
    echo "❌ Failed to tag Docker image. Ensure '$LOCAL_IMAGE_NAME:$IMAGE_TAG' exists."
    docker images
    exit 1
fi

echo "Logging in to ECR..."
aws ecr get-login-password --region "$AWS_REGION" | \
    docker login --username AWS --password-stdin "$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"

if [ $? -ne 0 ]; then
    echo "❌ Failed to authenticate with ECR."
    exit 1
fi

echo "Pushing Docker image to ECR..."
docker push "$ECR_URI"

if [ $? -eq 0 ]; then
    echo "🎉 Docker image pushed successfully!"
    echo "📌 Image URI: $ECR_URI"
else
    echo "❌ Docker push failed."
    exit 1
fi
