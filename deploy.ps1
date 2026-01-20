# Complete Azure RAG App Deployment Script
# Handles: Build, Push, Configure, Environment Variables, and Storage Setup

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Azure RAG App - Complete Deployment" -ForegroundColor Green
Write-Host "With Document Intelligence & AI Search" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

# Configuration
$APP_NAME = "prashant-app"
$RESOURCE_GROUP = "prashant-rg"
$ACR_NAME = "prashantregistry"
$IMAGE_NAME = "rag-webapp"
$STORAGE_ACCOUNT = "prashant1storage"
$STORAGE_CONTAINER = "documents"

# Step 1: Check if .env file exists
Write-Host "`nStep 1: Checking .env file..." -ForegroundColor Yellow
if (-not (Test-Path .env)) {
    Write-Host "❌ .env file not found!" -ForegroundColor Red
    Write-Host "Please create a .env file with your configuration." -ForegroundColor Yellow
    Write-Host "You can copy .env.example and fill in your values." -ForegroundColor Yellow
    exit 1
}
Write-Host "✅ .env file found" -ForegroundColor Green

# Step 2: Create Azure Storage Container if it doesn't exist
Write-Host "`nStep 2: Checking Azure Storage Container..." -ForegroundColor Yellow
try {
    # Extract storage account key from .env
    $storageConnectionString = (Get-Content .env | Where-Object { $_ -match '^AZURE_STORAGE_CONNECTION_STRING=' }) -replace 'AZURE_STORAGE_CONNECTION_STRING=', ''
    
    if ($storageConnectionString) {
        # Extract account key from connection string
        if ($storageConnectionString -match 'AccountKey=([^;]+)') {
            $accountKey = $matches[1]
            
            # Check if container exists
            $containerExists = az storage container exists `
                --name $STORAGE_CONTAINER `
                --account-name $STORAGE_ACCOUNT `
                --account-key $accountKey `
                --query "exists" `
                --output tsv
            
            if ($containerExists -eq "false") {
                Write-Host "Creating storage container '$STORAGE_CONTAINER'..." -ForegroundColor Yellow
                az storage container create `
                    --name $STORAGE_CONTAINER `
                    --account-name $STORAGE_ACCOUNT `
                    --account-key $accountKey `
                    --output none
                Write-Host "✅ Storage container created" -ForegroundColor Green
            }
            else {
                Write-Host "✅ Storage container already exists" -ForegroundColor Green
            }
        }
    }
    else {
        Write-Host "⚠ Storage connection string not found in .env - skipping container creation" -ForegroundColor Yellow
    }
}
catch {
    Write-Host "⚠ Could not create storage container: $($_.Exception.Message)" -ForegroundColor Yellow
    Write-Host "Continuing with deployment..." -ForegroundColor Gray
}

# Step 3: Build Docker image
Write-Host "`nStep 3: Building Docker image..." -ForegroundColor Yellow
$localImageTag = "$IMAGE_NAME`:latest"
docker build -t $localImageTag .
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Docker build failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Docker image built" -ForegroundColor Green

# Step 4: Login to Azure Container Registry
Write-Host "`nStep 4: Logging into Azure Container Registry..." -ForegroundColor Yellow
az acr login --name $ACR_NAME
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ ACR login failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Logged into ACR" -ForegroundColor Green

# Step 5: Tag image
Write-Host "`nStep 5: Tagging image..." -ForegroundColor Yellow
$acrImageTag = "$ACR_NAME.azurecr.io/$IMAGE_NAME`:latest"
docker tag $localImageTag $acrImageTag
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Image tagging failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Image tagged" -ForegroundColor Green

# Step 6: Push image to ACR
Write-Host "`nStep 6: Pushing image to ACR..." -ForegroundColor Yellow
docker push $acrImageTag
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Image push failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Image pushed successfully" -ForegroundColor Green

# Step 7: Configure App Service container
Write-Host "`nStep 7: Configuring App Service container..." -ForegroundColor Yellow
$registryUrl = "https://$ACR_NAME.azurecr.io"
az webapp config container set `
    --name $APP_NAME `
    --resource-group $RESOURCE_GROUP `
    --docker-custom-image-name $acrImageTag `
    --docker-registry-server-url $registryUrl `
    --output none
Write-Host "✅ Container configured" -ForegroundColor Green

# Step 8: Set environment variables from .env file
Write-Host "`nStep 8: Setting environment variables from .env file..." -ForegroundColor Yellow
$envVars = @()
Get-Content .env | ForEach-Object {
    if ($_ -match '^([^#][^=]+)=(.+)$') {
        $key = $matches[1].Trim()
        $value = $matches[2].Trim()
        # Remove quotes if present
        $value = $value -replace '^["'']|["'']$', ''
        $envVars += "$key=$value"
        Write-Host "  - Setting: $key" -ForegroundColor Gray
    }
}

if ($envVars.Count -gt 0) {
    az webapp config appsettings set `
        --name $APP_NAME `
        --resource-group $RESOURCE_GROUP `
        --settings $envVars `
        --output none
    Write-Host "✅ Environment variables set ($($envVars.Count) variables)" -ForegroundColor Green
}
else {
    Write-Host "⚠ No environment variables found in .env file" -ForegroundColor Yellow
}

# Step 9: Restart App Service
Write-Host "`nStep 9: Restarting App Service..." -ForegroundColor Yellow
az webapp restart --name $APP_NAME --resource-group $RESOURCE_GROUP --output none
Write-Host "✅ App Service restarted" -ForegroundColor Green

# Summary
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "🎉 Deployment Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "`nApp URL: https://${APP_NAME}.azurewebsites.net" -ForegroundColor Cyan
Write-Host "`nFeatures Enabled:" -ForegroundColor Yellow
Write-Host "  ✅ Azure Document Intelligence (OCR)" -ForegroundColor Green
Write-Host "  ✅ Azure AI Search (Vector Store)" -ForegroundColor Green
Write-Host "  ✅ Azure OpenAI (Embeddings)" -ForegroundColor Green
Write-Host "  ✅ Groq LLM (Chat)" -ForegroundColor Green
Write-Host "  ✅ Azure Blob Storage (Documents)" -ForegroundColor Green
Write-Host "  ✅ PDF Support (with fallback)" -ForegroundColor Green

Write-Host "`nNext steps:" -ForegroundColor Yellow
Write-Host "1. Wait 2-3 minutes for the container to start"
Write-Host "2. Check health: https://${APP_NAME}.azurewebsites.net/health"
Write-Host "3. Upload a PDF: POST https://${APP_NAME}.azurewebsites.net/api/upload"
Write-Host "4. Query documents: POST https://${APP_NAME}.azurewebsites.net/api/query"

Write-Host "`nTo view logs:" -ForegroundColor Yellow
Write-Host "az webapp log tail --name $APP_NAME --resource-group $RESOURCE_GROUP" -ForegroundColor Gray

Write-Host "`nAPI Endpoints:" -ForegroundColor Yellow
Write-Host "  GET  /health          - Health check"
Write-Host "  POST /api/upload      - Upload document (PDF or text)"
Write-Host "  POST /api/query       - Query documents"
Write-Host "  GET  /api/documents   - List uploaded documents"

Write-Host "`n" -ForegroundColor Cyan
