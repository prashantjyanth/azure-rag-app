#!/bin/bash

# Azure RAG Web App Deployment Script
# This script automates the deployment of the RAG application to Azure App Service

set -e

echo "🚀 Azure RAG Web App Deployment Script"
echo "========================================"

# Configuration
RESOURCE_GROUP="prashantrg"
APP_SERVICE_NAME="prashant-app"
APP_SERVICE_PLAN="ASP-prashantrg-905f"
LOCATION="koreacentral"
CONTAINER_REGISTRY_NAME="prashantregistry"
IMAGE_NAME="rag-webapp"
IMAGE_TAG="latest"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Azure CLI is installed
if ! command -v az &> /dev/null; then
    print_error "Azure CLI is not installed. Please install it first."
    exit 1
fi

# Check if logged in to Azure
print_info "Checking Azure login status..."
if ! az account show &> /dev/null; then
    print_warning "Not logged in to Azure. Logging in..."
    az login
fi

# Check if .env file exists
if [ ! -f .env ]; then
    print_error ".env file not found. Please create it from .env.example"
    exit 1
fi

# Load environment variables
print_info "Loading environment variables..."
source .env

# Build Docker image
print_info "Building Docker image..."
docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .

# Create Azure Container Registry if it doesn't exist
print_info "Checking if Container Registry exists..."
if ! az acr show --name ${CONTAINER_REGISTRY_NAME} --resource-group ${RESOURCE_GROUP} &> /dev/null; then
    print_warning "Container Registry not found. Creating..."
    az acr create \
        --resource-group ${RESOURCE_GROUP} \
        --name ${CONTAINER_REGISTRY_NAME} \
        --sku Basic \
        --location ${LOCATION}
fi

# Enable admin user on ACR
print_info "Enabling admin user on Container Registry..."
az acr update --name ${CONTAINER_REGISTRY_NAME} --admin-enabled true

# Get ACR credentials
print_info "Getting Container Registry credentials..."
ACR_USERNAME=$(az acr credential show --name ${CONTAINER_REGISTRY_NAME} --query username -o tsv)
ACR_PASSWORD=$(az acr credential show --name ${CONTAINER_REGISTRY_NAME} --query passwords[0].value -o tsv)
ACR_LOGIN_SERVER=$(az acr show --name ${CONTAINER_REGISTRY_NAME} --query loginServer -o tsv)

# Login to ACR
print_info "Logging in to Container Registry..."
echo ${ACR_PASSWORD} | docker login ${ACR_LOGIN_SERVER} --username ${ACR_USERNAME} --password-stdin

# Tag image for ACR
print_info "Tagging image for Container Registry..."
docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}

# Push image to ACR
print_info "Pushing image to Container Registry..."
docker push ${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}

# Configure App Service to use the container
print_info "Configuring App Service..."
az webapp config container set \
    --name ${APP_SERVICE_NAME} \
    --resource-group ${RESOURCE_GROUP} \
    --docker-custom-image-name ${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG} \
    --docker-registry-server-url https://${ACR_LOGIN_SERVER} \
    --docker-registry-server-user ${ACR_USERNAME} \
    --docker-registry-server-password ${ACR_PASSWORD}

# Configure App Service settings
print_info "Configuring App Service settings..."
az webapp config appsettings set \
    --name ${APP_SERVICE_NAME} \
    --resource-group ${RESOURCE_GROUP} \
    --settings \
        WEBSITES_PORT=8000 \
        DOCKER_ENABLE_CI=true \
        AZURE_SEARCH_ENDPOINT="${AZURE_SEARCH_ENDPOINT}" \
        AZURE_SEARCH_KEY="${AZURE_SEARCH_KEY}" \
        AZURE_SEARCH_INDEX_NAME="${AZURE_SEARCH_INDEX_NAME}" \
        AZURE_OPENAI_ENDPOINT="${AZURE_OPENAI_ENDPOINT}" \
        AZURE_OPENAI_KEY="${AZURE_OPENAI_KEY}" \
        AZURE_OPENAI_EMBEDDING_DEPLOYMENT="${AZURE_OPENAI_EMBEDDING_DEPLOYMENT}" \
        AZURE_OPENAI_API_VERSION="${AZURE_OPENAI_API_VERSION}" \
        AZURE_STORAGE_CONNECTION_STRING="${AZURE_STORAGE_CONNECTION_STRING}" \
        AZURE_STORAGE_CONTAINER="${AZURE_STORAGE_CONTAINER}" \
        GROQ_API_KEY="${GROQ_API_KEY}" \
        GROQ_MODEL="${GROQ_MODEL}"

# Restart App Service
print_info "Restarting App Service..."
az webapp restart --name ${APP_SERVICE_NAME} --resource-group ${RESOURCE_GROUP}

# Get App Service URL
APP_URL=$(az webapp show --name ${APP_SERVICE_NAME} --resource-group ${RESOURCE_GROUP} --query defaultHostName -o tsv)

print_info "Deployment completed successfully!"
echo ""
echo "========================================"
echo "🎉 Your RAG Web App is now deployed!"
echo "========================================"
echo ""
echo "App URL: https://${APP_URL}"
echo ""
echo "Next steps:"
echo "1. Wait a few minutes for the container to start"
echo "2. Visit https://${APP_URL}/health to check the health status"
echo "3. Access the app at https://${APP_URL}"
echo ""
print_warning "Note: It may take 2-3 minutes for the container to fully start."
