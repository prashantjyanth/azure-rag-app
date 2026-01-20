# Azure Service Principal Setup for GitHub Actions
# This script creates a service principal and outputs the credentials in the format needed for GitHub

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Azure Service Principal Setup" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

$SUBSCRIPTION_ID = (az account show --query id -o tsv)
$RESOURCE_GROUP = "prashant-rg"
$SP_NAME = "github-actions-rag-app"

Write-Host "`nCurrent Subscription: $SUBSCRIPTION_ID" -ForegroundColor Yellow
Write-Host "Resource Group: $RESOURCE_GROUP" -ForegroundColor Yellow
Write-Host "Service Principal Name: $SP_NAME" -ForegroundColor Yellow

Write-Host "`nCreating service principal..." -ForegroundColor Yellow

# Create service principal with contributor role on the resource group
$SP_OUTPUT = az ad sp create-for-rbac `
    --name $SP_NAME `
    --role contributor `
    --scopes /subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RESOURCE_GROUP `
    --sdk-auth

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Service principal created successfully!" -ForegroundColor Green
    
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "GitHub Secret: AZURE_CREDENTIALS" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "`nCopy the following JSON and add it as a GitHub secret:" -ForegroundColor Yellow
    Write-Host "`n$SP_OUTPUT`n" -ForegroundColor White
    
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Instructions" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "`n1. Go to your GitHub repository" -ForegroundColor Yellow
    Write-Host "2. Navigate to: Settings → Secrets and variables → Actions" -ForegroundColor Yellow
    Write-Host "3. Click 'New repository secret'" -ForegroundColor Yellow
    Write-Host "4. Name: AZURE_CREDENTIALS" -ForegroundColor Yellow
    Write-Host "5. Value: Paste the JSON above" -ForegroundColor Yellow
    Write-Host "6. Click 'Add secret'" -ForegroundColor Yellow
    
    Write-Host "`n⚠ IMPORTANT: Save this JSON securely!" -ForegroundColor Red
    Write-Host "You won't be able to retrieve it again." -ForegroundColor Red
    
}
else {
    Write-Host "❌ Failed to create service principal" -ForegroundColor Red
    Write-Host "Please check your Azure CLI login and permissions" -ForegroundColor Yellow
}

Write-Host "`n"
