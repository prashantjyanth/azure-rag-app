# GitHub Repository Setup Script
# This script initializes the Git repository and creates the branching structure

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "GitHub Repository Setup" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

# Step 1: Initialize Git repository
Write-Host "`nStep 1: Initializing Git repository..." -ForegroundColor Yellow
if (-not (Test-Path .git)) {
    git init
    Write-Host "✅ Git repository initialized" -ForegroundColor Green
}
else {
    Write-Host "✅ Git repository already exists" -ForegroundColor Green
}

# Step 2: Create .gitignore if not exists
Write-Host "`nStep 2: Checking .gitignore..." -ForegroundColor Yellow
if (Test-Path .gitignore) {
    Write-Host "✅ .gitignore exists" -ForegroundColor Green
}
else {
    Write-Host "⚠ .gitignore not found - please create it" -ForegroundColor Yellow
}

# Step 3: Add all files
Write-Host "`nStep 3: Adding files to Git..." -ForegroundColor Yellow
git add .
Write-Host "✅ Files added" -ForegroundColor Green

# Step 4: Create initial commit
Write-Host "`nStep 4: Creating initial commit..." -ForegroundColor Yellow
git commit -m "chore: initial commit with LangGraph RAG application

- LangGraph ReAct agent implementation
- Azure Document Intelligence integration
- Azure AI Search vector store
- Groq LLM integration
- Comprehensive logging
- Docker containerization
- CI/CD pipeline with GitHub Actions
- Multi-environment deployment (testing, staging, production)"

Write-Host "✅ Initial commit created" -ForegroundColor Green

# Step 5: Rename branch to main
Write-Host "`nStep 5: Setting up main branch..." -ForegroundColor Yellow
git branch -M main
Write-Host "✅ Main branch configured" -ForegroundColor Green

# Step 6: Create develop branch
Write-Host "`nStep 6: Creating develop branch..." -ForegroundColor Yellow
git checkout -b develop
Write-Host "✅ Develop branch created" -ForegroundColor Green

# Step 7: Create staging branch
Write-Host "`nStep 7: Creating staging branch..." -ForegroundColor Yellow
git checkout -b staging
Write-Host "✅ Staging branch created" -ForegroundColor Green

# Step 8: Return to main
Write-Host "`nStep 8: Returning to main branch..." -ForegroundColor Yellow
git checkout main
Write-Host "✅ On main branch" -ForegroundColor Green

# Step 9: Instructions for GitHub
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Next Steps" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

Write-Host "`n1. Create a new repository on GitHub:" -ForegroundColor Yellow
Write-Host "   https://github.com/new" -ForegroundColor Gray
Write-Host "   Repository name: azure-rag-app" -ForegroundColor Gray
Write-Host "   Description: Enterprise RAG application with LangGraph and Azure AI" -ForegroundColor Gray
Write-Host "   Visibility: Private (recommended) or Public" -ForegroundColor Gray

Write-Host "`n2. Add GitHub remote:" -ForegroundColor Yellow
Write-Host "   git remote add origin https://github.com/YOUR_USERNAME/azure-rag-app.git" -ForegroundColor Gray

Write-Host "`n3. Push all branches:" -ForegroundColor Yellow
Write-Host "   git push -u origin main" -ForegroundColor Gray
Write-Host "   git push -u origin develop" -ForegroundColor Gray
Write-Host "   git push -u origin staging" -ForegroundColor Gray

Write-Host "`n4. Set up GitHub Secrets:" -ForegroundColor Yellow
Write-Host "   Go to: Settings → Secrets and variables → Actions → New repository secret" -ForegroundColor Gray
Write-Host "   Add the following secrets:" -ForegroundColor Gray
Write-Host "   - AZURE_CREDENTIALS" -ForegroundColor Gray
Write-Host "   - AZURE_SEARCH_ENDPOINT" -ForegroundColor Gray
Write-Host "   - AZURE_SEARCH_KEY" -ForegroundColor Gray
Write-Host "   - AZURE_OPENAI_ENDPOINT" -ForegroundColor Gray
Write-Host "   - AZURE_OPENAI_KEY" -ForegroundColor Gray
Write-Host "   - GROQ_API_KEY" -ForegroundColor Gray
Write-Host "   - AZURE_STORAGE_CONNECTION_STRING" -ForegroundColor Gray
Write-Host "   - AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT" -ForegroundColor Gray
Write-Host "   - AZURE_DOCUMENT_INTELLIGENCE_KEY" -ForegroundColor Gray

Write-Host "`n5. Set up Branch Protection Rules:" -ForegroundColor Yellow
Write-Host "   Go to: Settings → Branches → Add rule" -ForegroundColor Gray
Write-Host "   Branch name pattern: main" -ForegroundColor Gray
Write-Host "   ✓ Require pull request reviews before merging" -ForegroundColor Gray
Write-Host "   ✓ Require status checks to pass before merging" -ForegroundColor Gray
Write-Host "   ✓ Require branches to be up to date before merging" -ForegroundColor Gray
Write-Host "   ✓ Do not allow bypassing the above settings" -ForegroundColor Gray

Write-Host "`n6. Set up Environments:" -ForegroundColor Yellow
Write-Host "   Go to: Settings → Environments" -ForegroundColor Gray
Write-Host "   Create three environments:" -ForegroundColor Gray
Write-Host "   - testing (no protection rules)" -ForegroundColor Gray
Write-Host "   - staging (optional: required reviewers)" -ForegroundColor Gray
Write-Host "   - production (required reviewers + wait timer)" -ForegroundColor Gray

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Repository Structure Created!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan

Write-Host "`nBranches created:" -ForegroundColor Yellow
Write-Host "  main     → Production" -ForegroundColor Green
Write-Host "  staging  → Pre-production" -ForegroundColor Yellow
Write-Host "  develop  → Integration" -ForegroundColor Cyan

Write-Host "`nCurrent branch:" -ForegroundColor Yellow
git branch --show-current

Write-Host "`n"
