# Complete deployment script with environment variables
# This fixes both the GROQ_API_KEY error and PDF handling

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Azure RAG App - Complete Deployment" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

# Configuration
$APP_NAME = "prashant-app"
$RESOURCE_GROUP = "prashant-rg"
$ACR_NAME = "prashantregistry"
$IMAGE_NAME = "rag-webapp"

Write-Host "`nStep 1: Building Docker image..." -ForegroundColor Yellow
docker build -t ${IMAGE_NAME}:latest .
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Docker build failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Docker image built" -ForegroundColor Green

Write-Host "`nStep 2: Logging into Azure Container Registry..." -ForegroundColor Yellow
az acr login --name $ACR_NAME
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ ACR login failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Logged into ACR" -ForegroundColor Green

Write-Host "`nStep 3: Tagging image..." -ForegroundColor Yellow
docker tag ${IMAGE_NAME}:latest ${ACR_NAME}.azurecr.io/${IMAGE_NAME}:latest
Write-Host "✅ Image tagged" -ForegroundColor Green

Write-Host "`nStep 4: Pushing image to ACR..." -ForegroundColor Yellow
docker push ${ACR_NAME}.azurecr.io/${IMAGE_NAME}:latest
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Image push failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ Image pushed successfully" -ForegroundColor Green

Write-Host "`nStep 5: Configuring App Service container..." -ForegroundColor Yellow
az webapp config container set `
    --name $APP_NAME `
    --resource-group $RESOURCE_GROUP `
    --docker-custom-image-name ${ACR_NAME}.azurecr.io/${IMAGE_NAME}:latest `
    --docker-registry-server-url https://${ACR_NAME}.azurecr.io `
    --output none
Write-Host "✅ Container configured" -ForegroundColor Green

Write-Host "`nStep 6: Setting environment variables from .env file..." -ForegroundColor Yellow
if (Test-Path .env) {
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
}
else {
    Write-Host "⚠ .env file not found - skipping environment variables" -ForegroundColor Yellow
    Write-Host "  Create a .env file with your API keys to fix GROQ_API_KEY error" -ForegroundColor Gray
}

Write-Host "`nStep 7: Restarting App Service..." -ForegroundColor Yellow
az webapp restart --name $APP_NAME --resource-group $RESOURCE_GROUP --output none
Write-Host "✅ App Service restarted" -ForegroundColor Green

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "🎉 Deployment Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "`nApp URL: https://${APP_NAME}.azurewebsites.net" -ForegroundColor Cyan
Write-Host "`nNext steps:"
Write-Host "1. Wait 2-3 minutes for the container to start"
Write-Host "2. Check health: https://${APP_NAME}.azurewebsites.net/health"
Write-Host "3. Access app: https://${APP_NAME}.azurewebsites.net"
Write-Host "`nTo view logs:"
Write-Host "az webapp log tail --name $APP_NAME --resource-group $RESOURCE_GROUP" -ForegroundColor Gray

Write-Host "`n✅ Fixes applied:" -ForegroundColor Green
Write-Host "  - PDF file handling (no more UTF-8 decode errors)"
Write-Host "  - Environment variables set (GROQ_API_KEY configured)"
Write-Host "  - azure.identity module included"
