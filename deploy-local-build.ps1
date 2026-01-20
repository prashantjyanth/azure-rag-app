# Local Build Deployment Script
# This script builds Docker image locally and pushes to ACR
# Works with Azure for Students subscription

param(
    [string]$ResourceGroup = "prashant-rg",
    [string]$AppServiceName = "prashant-app",
    [string]$Location = "koreacentral",
    [string]$RegistryName = "prashantregistry"
)

Write-Host "🚀 RAG Web App - Local Build Deployment" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check prerequisites
Write-Host "Step 1: Checking prerequisites..." -ForegroundColor Yellow

if (-not (Test-Path .env)) {
    Write-Host "❌ .env file not found!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ .env file found" -ForegroundColor Green

try {
    docker ps | Out-Null
    Write-Host "✅ Docker is running" -ForegroundColor Green
}
catch {
    Write-Host "❌ Docker is not running!" -ForegroundColor Red
    Write-Host "Please start Docker Desktop" -ForegroundColor Yellow
    exit 1
}

try {
    az account show | Out-Null
    Write-Host "✅ Logged into Azure" -ForegroundColor Green
}
catch {
    Write-Host "❌ Not logged into Azure" -ForegroundColor Red
    exit 1
}

# Step 2: Build Docker image locally
Write-Host ""
Write-Host "Step 2: Building Docker image locally..." -ForegroundColor Yellow
Write-Host "This may take a few minutes..." -ForegroundColor White

docker build -t rag-webapp:latest .

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Docker build failed!" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Image built successfully" -ForegroundColor Green

# Step 3: Setup Azure Container Registry
Write-Host ""
Write-Host "Step 3: Setting up Container Registry..." -ForegroundColor Yellow

# Check if ACR exists
$acrExists = az acr show --name $RegistryName --resource-group $ResourceGroup 2>$null
if (-not $acrExists) {
    Write-Host "Creating Container Registry..." -ForegroundColor White
    az acr create --resource-group $ResourceGroup --name $RegistryName --sku Basic --location $Location
}

# Enable admin user
az acr update --name $RegistryName --admin-enabled true | Out-Null

# Get ACR credentials
$acrLoginServer = az acr show --name $RegistryName --query loginServer -o tsv
$acrUsername = az acr credential show --name $RegistryName --query username -o tsv
$acrPassword = az acr credential show --name $RegistryName --query "passwords[0].value" -o tsv

Write-Host "✅ Container Registry ready" -ForegroundColor Green

# Step 4: Login to ACR and push image
Write-Host ""
Write-Host "Step 4: Pushing image to Container Registry..." -ForegroundColor Yellow

# Login to ACR
Write-Host "Logging in to ACR..." -ForegroundColor White
echo $acrPassword | docker login $acrLoginServer --username $acrUsername --password-stdin

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ ACR login failed!" -ForegroundColor Red
    exit 1
}

# Tag image
Write-Host "Tagging image..." -ForegroundColor White
docker tag rag-webapp:latest "${acrLoginServer}/rag-webapp:latest"

# Push image
Write-Host "Pushing image (this may take a few minutes)..." -ForegroundColor White
docker push "${acrLoginServer}/rag-webapp:latest"

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Image push failed!" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Image pushed successfully" -ForegroundColor Green

# Step 5: Configure App Service
Write-Host ""
Write-Host "Step 5: Configuring App Service..." -ForegroundColor Yellow

az webapp config container set `
    --name $AppServiceName `
    --resource-group $ResourceGroup `
    --docker-custom-image-name "${acrLoginServer}/rag-webapp:latest" `
    --docker-registry-server-url "https://${acrLoginServer}" `
    --docker-registry-server-user $acrUsername `
    --docker-registry-server-password $acrPassword | Out-Null

Write-Host "✅ Container configured" -ForegroundColor Green

# Step 6: Set environment variables
Write-Host ""
Write-Host "Step 6: Setting environment variables..." -ForegroundColor Yellow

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

# Step 7: Restart App Service
Write-Host ""
Write-Host "Step 7: Restarting App Service..." -ForegroundColor Yellow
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
