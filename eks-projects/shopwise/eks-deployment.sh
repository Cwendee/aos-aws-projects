#!/bin/bash

# ================================================================
# Define variables
# ================================================================

# Cluster variables
REGION="us-east-1"
CLUSTER_NAME="dev-shopwise-eks-cluster"
AWS_ACCOUNT_ID="851890292046"

# Namespace
NAMESPACE="dev-shopwise-eks-namespace"

# Service account variables
SERVICE_ACCOUNT_NAME="dev-shopwise-eks-service-account"
SECRET_MANAGER_ACCESS_POLICY_NAME="dev-policy-s3-secrets-manager"

# Manifest file names
AUTH_CONFIG_FILE_NAME="aws-auth-patch.yaml"
SECRET_PROVIDER_CLASS_FILE_NAME="secret-provider-class.yaml"
DEPLOYMENT_FILE_NAME="deployment.yaml"
SERVICE_FILE_NAME="service.yaml"

echo "================ Checking Tools ================"

# ================================================================
# Verify required tools are installed
# ================================================================

kubectl version --client || { echo "kubectl not installed"; exit 1; }
eksctl version || { echo "eksctl not installed"; exit 1; }
helm version || { echo "Helm not installed"; exit 1; }

echo "================ Updating Kubeconfig ================"

# ================================================================
# Configure kubectl to connect to EKS cluster
# ================================================================

aws eks --region "$REGION" update-kubeconfig --name "$CLUSTER_NAME"

kubectl config get-contexts

kubectl config use-context "arn:aws:eks:$REGION:$AWS_ACCOUNT_ID:cluster/$CLUSTER_NAME"

echo "================ Creating Namespace ================"

# ================================================================
# Create and configure namespace
# ================================================================

kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -

kubectl config set-context --current --namespace="$NAMESPACE"

kubectl config view --minify | grep namespace

echo "================ Installing CSI Driver ================"

# ================================================================
# Install Secrets Store CSI Driver
# ================================================================

helm repo add secrets-store-csi-driver \
  https://kubernetes-sigs.github.io/secrets-store-csi-driver/charts

helm repo update

helm install csi-secrets-store \
  secrets-store-csi-driver/secrets-store-csi-driver \
  --namespace kube-system || echo "CSI Driver already installed"

kubectl -n kube-system get pods -l "app=secrets-store-csi-driver"

kubectl apply -f https://raw.githubusercontent.com/aws/secrets-store-csi-driver-provider-aws/main/deployment/aws-provider-installer.yaml

echo "================ Associating OIDC Provider ================"

# ================================================================
# Associate IAM OIDC provider with EKS cluster
# ================================================================

eksctl utils associate-iam-oidc-provider \
  --region="$REGION" \
  --cluster="$CLUSTER_NAME" \
  --approve

echo "================ Creating IAM Service Account ================"

# ================================================================
# Create IAM service account for Secrets Manager access
# ================================================================

eksctl create iamserviceaccount \
    --name "$SERVICE_ACCOUNT_NAME" \
    --namespace "$NAMESPACE" \
    --region "$REGION" \
    --cluster "$CLUSTER_NAME" \
    --attach-policy-arn "arn:aws:iam::$AWS_ACCOUNT_ID:policy/$SECRET_MANAGER_ACCESS_POLICY_NAME" \
    --approve \
    --override-existing-serviceaccounts

echo "================ Applying Manifests ================"

# ================================================================
# Apply Kubernetes manifests
# ================================================================

kubectl apply -f "$AUTH_CONFIG_FILE_NAME"
kubectl apply -f "$SECRET_PROVIDER_CLASS_FILE_NAME"
kubectl apply -f "$DEPLOYMENT_FILE_NAME"
kubectl apply -f "$SERVICE_FILE_NAME"

echo "================ Checking Resources ================"

kubectl get pods -n "$NAMESPACE"
kubectl get services -n "$NAMESPACE"

echo "========== Deployment Script Completed Successfully =========="
