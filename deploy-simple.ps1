# Simple Deployment Script - Fixed Version
# This script uses your actual resource group name and simplifies the deployment

param(
    [string]$ResourceGroup = "prashant-rg",  # Fixed: Using your actual resource group
    [string]$AppServiceName = "prashant-app",
    [string]$Location = "koreacentral"
)

Write-Host "🚀 RAG Web App - Simple Deployment" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check if .env file exists
Write-Host "Step 1: Checking .env file..." -ForegroundColor Yellow
if (-not (Test-Path .env)) {
    Write-Host "❌ .env file not found!" -ForegroundColor Red
    Write-Host "Creating .env from template..." -ForegroundColor Yellow
    Copy-Item .env.example .env
    Write-Host "✅ .env file created. Please edit it with your credentials:" -ForegroundColor Green
    Write-Host "   notepad .env" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Required values:" -ForegroundColor Yellow
    Write-Host "  - AZURE_SEARCH_ENDPOINT" -ForegroundColor White
    Write-Host "  - AZURE_SEARCH_KEY" -ForegroundColor White
    Write-Host "  - AZURE_OPENAI_ENDPOINT" -ForegroundColor White
    Write-Host "  - AZURE_OPENAI_KEY" -ForegroundColor White
    Write-Host "  - AZURE_STORAGE_CONNECTION_STRING" -ForegroundColor White
    Write-Host "  - GROQ_API_KEY" -ForegroundColor White
    Write-Host ""
    Write-Host "After editing .env, run this script again." -ForegroundColor Yellow
    exit 1
}
Write-Host "✅ .env file found" -ForegroundColor Green

# Step 2: Check Docker
Write-Host ""
Write-Host "Step 2: Checking Docker..." -ForegroundColor Yellow
try {
    docker --version | Out-Null
    Write-Host "✅ Docker is installed" -ForegroundColor Green
}
catch {
    Write-Host "❌ Docker is not installed or not in PATH" -ForegroundColor Red
    Write-Host "Please install Docker Desktop from: https://www.docker.com/products/docker-desktop" -ForegroundColor Yellow
    exit 1
}

# Check if Docker is running
try {
    docker ps | Out-Null
    Write-Host "✅ Docker is running" -ForegroundColor Green
}
catch {
    Write-Host "❌ Docker is not running!" -ForegroundColor Red
    Write-Host "Please start Docker Desktop and wait for it to fully start." -ForegroundColor Yellow
    Write-Host "Then run this script again." -ForegroundColor Yellow
    exit 1
}

# Step 3: Check Azure login
Write-Host ""
Write-Host "Step 3: Checking Azure login..." -ForegroundColor Yellow
try {
    az account show | Out-Null
    $subscription = az account show --query name -o tsv
    Write-Host "✅ Logged into Azure: $subscription" -ForegroundColor Green
}
catch {
    Write-Host "❌ Not logged into Azure" -ForegroundColor Red
    Write-Host "Please run: az login" -ForegroundColor Yellow
    exit 1
}

# Step 4: Check if resource group exists
Write-Host ""
Write-Host "Step 4: Checking resource group..." -ForegroundColor Yellow
$rgExists = az group exists --name $ResourceGroup
if ($rgExists -eq "true") {
    Write-Host "✅ Resource group '$ResourceGroup' exists" -ForegroundColor Green
}
else {
    Write-Host "❌ Resource group '$ResourceGroup' not found" -ForegroundColor Red
    Write-Host "Creating resource group..." -ForegroundColor Yellow
    az group create --name $ResourceGroup --location $Location
    Write-Host "✅ Resource group created" -ForegroundColor Green
}

# Step 5: Check if App Service exists
Write-Host ""
Write-Host "Step 5: Checking App Service..." -ForegroundColor Yellow
$appExists = az webapp show --name $AppServiceName --resource-group $ResourceGroup 2>$null
if ($appExists) {
    Write-Host "✅ App Service '$AppServiceName' exists" -ForegroundColor Green
}
else {
    Write-Host "❌ App Service '$AppServiceName' not found" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please create the App Service first:" -ForegroundColor Yellow
    Write-Host "1. Go to Azure Portal" -ForegroundColor White
    Write-Host "2. Create a new Web App" -ForegroundColor White
    Write-Host "3. Name: $AppServiceName" -ForegroundColor White
    Write-Host "4. Resource Group: $ResourceGroup" -ForegroundColor White
    Write-Host "5. Publish: Docker Container" -ForegroundColor White
    Write-Host "6. OS: Linux" -ForegroundColor White
    Write-Host ""
    Write-Host "Or use Azure CLI:" -ForegroundColor Yellow
    Write-Host "az appservice plan create --name myPlan --resource-group $ResourceGroup --is-linux --sku B1" -ForegroundColor Cyan
    Write-Host "az webapp create --name $AppServiceName --resource-group $ResourceGroup --plan myPlan --deployment-container-image-name nginx" -ForegroundColor Cyan
    exit 1
}

# Step 6: Build Docker image using Azure Container Registry
Write-Host ""
Write-Host "Step 6: Building and deploying..." -ForegroundColor Yellow
Write-Host "This will take a few minutes..." -ForegroundColor White

# Check if ACR exists, if not create it
$registryName = "prashantregistry"
Write-Host "Checking Container Registry..." -ForegroundColor White
$acrExists = az acr show --name $registryName --resource-group $ResourceGroup 2>$null
if (-not $acrExists) {
    Write-Host "Creating Container Registry..." -ForegroundColor Yellow
    az acr create --resource-group $ResourceGroup --name $registryName --sku Basic --location $Location
}

# Build and push using ACR
Write-Host "Building image in Azure Container Registry..." -ForegroundColor White
az acr build --registry $registryName --image rag-webapp:latest --file Dockerfile .

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Build failed!" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Image built successfully" -ForegroundColor Green

# Step 7: Configure App Service
Write-Host ""
Write-Host "Step 7: Configuring App Service..." -ForegroundColor Yellow

# Enable admin user on ACR
az acr update --name $registryName --admin-enabled true

# Get ACR credentials
$acrUsername = az acr credential show --name $registryName --query username -o tsv
$acrPassword = az acr credential show --name $registryName --query "passwords[0].value" -o tsv
$acrLoginServer = az acr show --name $registryName --query loginServer -o tsv

# Configure container
Write-Host "Setting container image..." -ForegroundColor White
az webapp config container set `
    --name $AppServiceName `
    --resource-group $ResourceGroup `
    --docker-custom-image-name "${acrLoginServer}/rag-webapp:latest" `
    --docker-registry-server-url "https://${acrLoginServer}" `
    --docker-registry-server-user $acrUsername `
    --docker-registry-server-password $acrPassword

# Step 8: Set environment variables
Write-Host ""
Write-Host "Step 8: Setting environment variables..." -ForegroundColor Yellow

# Load from .env
$envVars = @{}
Get-Content .env | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') {
        $envVars[$matches[1]] = $matches[2]
    }
}

# Set app settings
az webapp config appsettings set `
    --name $AppServiceName `
    --resource-group $ResourceGroup `
    --settings `
    WEBSITES_PORT=8000 `
    DOCKER_ENABLE_CI=true `
    "AZURE_SEARCH_ENDPOINT=$($envVars['AZURE_SEARCH_ENDPOINT'])" `
    "AZURE_SEARCH_KEY=$($envVars['AZURE_SEARCH_KEY'])" `
    "AZURE_SEARCH_INDEX_NAME=$($envVars['AZURE_SEARCH_INDEX_NAME'])" `
    "AZURE_OPENAI_ENDPOINT=$($envVars['AZURE_OPENAI_ENDPOINT'])" `
    "AZURE_OPENAI_KEY=$($envVars['AZURE_OPENAI_KEY'])" `
    "AZURE_OPENAI_EMBEDDING_DEPLOYMENT=$($envVars['AZURE_OPENAI_EMBEDDING_DEPLOYMENT'])" `
    "AZURE_OPENAI_API_VERSION=$($envVars['AZURE_OPENAI_API_VERSION'])" `
    "AZURE_STORAGE_CONNECTION_STRING=$($envVars['AZURE_STORAGE_CONNECTION_STRING'])" `
    "AZURE_STORAGE_CONTAINER=$($envVars['AZURE_STORAGE_CONTAINER'])" `
    "GROQ_API_KEY=$($envVars['GROQ_API_KEY'])" `
    "GROQ_MODEL=$($envVars['GROQ_MODEL'])" | Out-Null

Write-Host "✅ Environment variables set" -ForegroundColor Green

# Step 9: Restart App Service
Write-Host ""
Write-Host "Step 9: Restarting App Service..." -ForegroundColor Yellow
az webapp restart --name $AppServiceName --resource-group $ResourceGroup | Out-Null
Write-Host "✅ App Service restarted" -ForegroundColor Green

# Get App URL
$appUrl = az webapp show --name $AppServiceName --resource-group $ResourceGroup --query defaultHostName -o tsv

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "🎉 Deployment Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "App URL: https://$appUrl" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Wait 2-3 minutes for the container to start" -ForegroundColor White
Write-Host "2. Check health: https://$appUrl/health" -ForegroundColor White
Write-Host "3. Access app: https://$appUrl" -ForegroundColor White
Write-Host ""
Write-Host "To view logs:" -ForegroundColor Yellow
Write-Host "az webapp log tail --name $AppServiceName --resource-group $ResourceGroup" -ForegroundColor Cyan
Write-Host ""
