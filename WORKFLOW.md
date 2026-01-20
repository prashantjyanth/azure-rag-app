# Development Workflow Guide

## 🌿 Branching Strategy

```
main (production)
  ↑
staging
  ↑
develop
  ↑
feature/* branches
```

## 📋 Branch Descriptions

### `main` - Production Branch
- **Purpose**: Production-ready code only
- **Protection**: Requires PR approval, passing tests
- **Deploys To**: Production (https://prashant-app.azurewebsites.net)
- **Auto-Deploy**: ✅ Yes (on push)
- **Merge From**: `staging` only

### `staging` - Pre-Production Branch
- **Purpose**: Final testing before production
- **Protection**: Requires PR approval
- **Deploys To**: Staging (https://prashant-app-staging.azurewebsites.net)
- **Auto-Deploy**: ✅ Yes (on push)
- **Merge From**: `develop` only

### `develop` - Integration Branch
- **Purpose**: Integration of features
- **Protection**: Requires PR approval
- **Deploys To**: Staging (https://prashant-app-staging.azurewebsites.net)
- **Auto-Deploy**: ✅ Yes (on push)
- **Merge From**: `feature/*`, `bugfix/*` branches

### `feature/*` - Feature Branches
- **Purpose**: New feature development
- **Naming**: `feature/short-description`
- **Deploys To**: Testing (via PR)
- **Created From**: `develop`
- **Merges To**: `develop`

### `bugfix/*` - Bug Fix Branches
- **Purpose**: Non-critical bug fixes
- **Naming**: `bugfix/issue-number-description`
- **Created From**: `develop`
- **Merges To**: `develop`

### `hotfix/*` - Emergency Fix Branches
- **Purpose**: Critical production fixes
- **Naming**: `hotfix/issue-description`
- **Created From**: `main`
- **Merges To**: `main` AND `develop`

## 🔄 Workflows

### 1. Feature Development

```bash
# Start from develop
git checkout develop
git pull origin develop

# Create feature branch
git checkout -b feature/add-new-search-algorithm

# Make changes
# ... code, code, code ...

# Commit changes
git add .
git commit -m "feat: implement new search algorithm"

# Push to GitHub
git push origin feature/add-new-search-algorithm

# Create Pull Request on GitHub
# PR: feature/add-new-search-algorithm → develop
```

**What Happens:**
1. ✅ Automated tests run
2. ✅ Docker image builds
3. ✅ Deploys to Testing environment
4. 👀 Code review required
5. ✅ Merge to `develop` after approval
6. ✅ Auto-deploys to Staging

### 2. Bug Fix

```bash
# Start from develop
git checkout develop
git pull origin develop

# Create bugfix branch
git checkout -b bugfix/123-fix-pdf-parsing

# Fix the bug
# ... fix, fix, fix ...

# Commit
git add .
git commit -m "fix: resolve PDF parsing issue #123"

# Push and create PR
git push origin bugfix/123-fix-pdf-parsing
# PR: bugfix/123-fix-pdf-parsing → develop
```

### 3. Release to Staging

```bash
# Merge develop to staging
git checkout staging
git pull origin staging
git merge develop

# Push to trigger deployment
git push origin staging
```

**What Happens:**
1. ✅ Auto-deploys to Staging
2. ✅ Smoke tests run
3. 🧪 Manual testing in staging
4. 📊 Monitor logs and metrics

### 4. Release to Production

```bash
# After staging is tested and approved
git checkout main
git pull origin main
git merge staging

# Push to trigger production deployment
git push origin main
```

**What Happens:**
1. ✅ Auto-deploys to Production
2. ✅ Smoke tests run
3. 🏷️ GitHub release created automatically
4. 📦 Docker images tagged with version
5. 📊 Monitor production metrics

### 5. Hotfix (Emergency)

```bash
# Create hotfix from main
git checkout main
git pull origin main
git checkout -b hotfix/critical-security-fix

# Fix the issue
# ... urgent fix ...

# Commit
git add .
git commit -m "fix!: patch critical security vulnerability"

# Push and create PR to main
git push origin hotfix/critical-security-fix
# PR: hotfix/critical-security-fix → main

# After merge to main, also merge to develop
git checkout develop
git merge hotfix/critical-security-fix
git push origin develop
```

## 🧪 Testing Strategy

### Automated Tests (CI)
- **Linting**: flake8
- **Unit Tests**: pytest
- **Docker Build**: Validates Dockerfile
- **Container Health**: Ensures app starts correctly

### Manual Testing

#### Testing Environment
- **URL**: https://prashant-app-test.azurewebsites.net
- **When**: On every PR
- **Purpose**: Feature validation

**Test Checklist:**
- [ ] Health endpoint responds
- [ ] Upload PDF document
- [ ] Upload text document
- [ ] Query returns relevant results
- [ ] Agent reasoning is logical
- [ ] Logs are comprehensive
- [ ] No errors in Azure logs

#### Staging Environment
- **URL**: https://prashant-app-staging.azurewebsites.net
- **When**: Before production release
- **Purpose**: Final validation

**Test Checklist:**
- [ ] All testing checklist items
- [ ] Performance testing
- [ ] Load testing (if applicable)
- [ ] Security scan
- [ ] Accessibility check
- [ ] Cross-browser testing

#### Production Environment
- **URL**: https://prashant-app.azurewebsites.net
- **When**: After deployment
- **Purpose**: Smoke testing

**Test Checklist:**
- [ ] Health endpoint responds
- [ ] Basic functionality works
- [ ] No errors in logs
- [ ] Metrics look normal

## 📊 Monitoring

### Azure App Service Logs

```bash
# Real-time logs
az webapp log tail --name prashant-app --resource-group prashant-rg

# Download logs
az webapp log download --name prashant-app --resource-group prashant-rg
```

### GitHub Actions

- View workflow runs: `Actions` tab in GitHub
- Check deployment status
- Review test results
- Download artifacts

## 🚨 Rollback Procedure

### Quick Rollback (Production)

```bash
# Option 1: Revert the merge commit
git checkout main
git revert -m 1 HEAD
git push origin main

# Option 2: Deploy previous Docker image
az webapp config container set \
  --name prashant-app \
  --resource-group prashant-rg \
  --docker-custom-image-name prashantregistry.azurecr.io/rag-webapp:v<PREVIOUS_VERSION>

az webapp restart --name prashant-app --resource-group prashant-rg
```

## 📝 Commit Message Convention

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <subject>

<body>

<footer>
```

### Types
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation only
- `style`: Code style (formatting, missing semi-colons, etc.)
- `refactor`: Code refactoring
- `perf`: Performance improvement
- `test`: Adding tests
- `chore`: Maintenance tasks
- `ci`: CI/CD changes

### Examples

```bash
# Feature
git commit -m "feat(agent): add streaming support to LangGraph agent"

# Bug fix
git commit -m "fix(upload): handle special characters in filenames"

# Breaking change
git commit -m "feat(api)!: change query endpoint response format

BREAKING CHANGE: The /api/query endpoint now returns 'answer' instead of 'result'"

# Documentation
git commit -m "docs: update README with deployment instructions"
```

## 🔐 Security

### Secrets Management
- ✅ Never commit `.env` files
- ✅ Use GitHub Secrets for CI/CD
- ✅ Rotate credentials regularly
- ✅ Use Azure Key Vault for production

### Code Review Checklist
- [ ] No hardcoded secrets
- [ ] Input validation present
- [ ] Error handling implemented
- [ ] Logging doesn't expose sensitive data
- [ ] Dependencies are up to date
- [ ] Security best practices followed

## 📞 Support

### Issues
- Report bugs: GitHub Issues
- Feature requests: GitHub Discussions
- Security issues: Email (private)

### Documentation
- README.md - Getting started
- WORKFLOW.md - This file
- API docs - In README
- Architecture docs - COMPLETE_SUMMARY.md
