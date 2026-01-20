# Script to set environment variables in Azure App Service
# This fixes the GROQ_API_KEY error

Write-Host "Setting Azure App Service Environment Variables..." -ForegroundColor Cyan

# Load .env file
if (Test-Path .env) {
    Get-Content .env | ForEach-Object {
        if ($_ -match '^([^#][^=]+)=(.+)$') {
            $key = $matches[1].Trim()
            $value = $matches[2].Trim()
            
            # Remove quotes if present
            $value = $value -replace '^["'']|["'']$', ''
            
            Write-Host "Setting: $key" -ForegroundColor Yellow
            
            # Set environment variable in Azure App Service
            az webapp config appsettings set `
                --name prashant-app `
                --resource-group prashant-rg `
                --settings "$key=$value" `
                --output none
        }
    }
    Write-Host "`n✅ All environment variables set successfully!" -ForegroundColor Green
}
else {
    Write-Host "❌ .env file not found!" -ForegroundColor Red
    Write-Host "Please create a .env file with your configuration." -ForegroundColor Yellow
    exit 1
}

Write-Host "`nRestarting App Service..." -ForegroundColor Cyan
az webapp restart --name prashant-app --resource-group prashant-rg --output none
Write-Host "✅ App Service restarted" -ForegroundColor Green

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Environment variables configured!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "`nNext steps:"
Write-Host "1. Wait 1-2 minutes for the app to restart"
Write-Host "2. Check health: https://prashant-app.azurewebsites.net/health"
Write-Host "3. Test the app: https://prashant-app.azurewebsites.net"
