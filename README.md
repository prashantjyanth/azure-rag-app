# Azure RAG Web Application

Enterprise-grade RAG (Retrieval-Augmented Generation) application using LangGraph, Azure AI Services, and Groq LLM.

## 🏗️ Architecture

- **LangGraph ReAct Agent** - Intelligent reasoning and tool usage
- **Azure Document Intelligence** - OCR for PDF processing
- **Azure AI Search** - Vector storage and semantic search
- **Azure OpenAI** - Text embeddings
- **Groq LLM** - Fast inference
- **Azure Blob Storage** - Document storage

## 🚀 Features

- ✅ PDF upload with intelligent OCR
- ✅ Text file upload with encoding fallback
- ✅ Semantic search with vector embeddings
- ✅ LangGraph agent for complex reasoning
- ✅ Comprehensive logging
- ✅ Docker containerization
- ✅ CI/CD with GitHub Actions

## 📋 Prerequisites

- Python 3.11+
- Docker & Docker Compose
- Azure subscription
- Groq API key
- GitHub account

## 🔧 Local Development

### 1. Clone the repository
```bash
git clone https://github.com/YOUR_USERNAME/azure-rag-app.git
cd azure-rag-app
```

### 2. Set up environment
```bash
cp .env.example .env
# Edit .env with your credentials
```

### 3. Run with Docker Compose
```bash
docker-compose up --build
```

### 4. Test locally
```bash
# Health check
curl http://localhost:8000/health

# Upload document
curl -X POST http://localhost:8000/api/upload \
  -F "file=@document.pdf"

# Query
curl -X POST http://localhost:8000/api/query \
  -H "Content-Type: application/json" \
  -d '{"question": "What is this about?"}'
```

## 🌿 Branching Strategy

We follow **Git Flow** with environment-specific branches:

```
main (production)
  ↑
staging
  ↑
develop
  ↑
feature/* branches
```

### Branch Purposes

| Branch | Purpose | Deploys To | Auto-Deploy |
|--------|---------|------------|-------------|
| `main` | Production-ready code | Production | ✅ Yes |
| `staging` | Pre-production testing | Staging | ✅ Yes |
| `develop` | Integration branch | Staging | ✅ Yes |
| `feature/*` | New features | Testing (via PR) | ⚠️ On PR |
| `bugfix/*` | Bug fixes | Testing (via PR) | ⚠️ On PR |
| `hotfix/*` | Emergency fixes | Testing → Production | ⚠️ Manual |

## 🔄 Development Workflow

### Creating a Feature

```bash
# 1. Create feature branch from develop
git checkout develop
git pull origin develop
git checkout -b feature/your-feature-name

# 2. Make changes and commit
git add .
git commit -m "feat: add your feature"

# 3. Push and create PR
git push origin feature/your-feature-name
# Create PR to develop branch on GitHub
```

### Pull Request Process

1. **Create PR** from `feature/*` to `develop`
2. **Automated Checks** run:
   - Linting (flake8)
   - Unit tests
   - Docker build
   - Container health check
3. **Deploy to Testing** environment automatically
4. **Code Review** by team member
5. **Merge** to `develop` after approval

### Release Process

```bash
# 1. Merge develop to staging
git checkout staging
git merge develop
git push origin staging
# Auto-deploys to staging environment

# 2. Test in staging
# Run manual tests, smoke tests, etc.

# 3. Merge staging to main for production
git checkout main
git merge staging
git push origin main
# Auto-deploys to production
# Creates GitHub release automatically
```

## 🌍 Environments

| Environment | URL | Branch | Purpose |
|-------------|-----|--------|---------|
| **Testing** | https://prashant-app-test.azurewebsites.net | PR branches | Feature testing |
| **Staging** | https://prashant-app-staging.azurewebsites.net | `develop` | Pre-production |
| **Production** | https://prashant-app.azurewebsites.net | `main` | Live application |

## 🔐 GitHub Secrets Required

Add these secrets in GitHub Settings → Secrets and variables → Actions:

```
AZURE_CREDENTIALS          # Azure service principal JSON
AZURE_SEARCH_ENDPOINT      # Azure AI Search endpoint
AZURE_SEARCH_KEY           # Azure AI Search key
AZURE_OPENAI_ENDPOINT      # Azure OpenAI endpoint
AZURE_OPENAI_KEY           # Azure OpenAI key
GROQ_API_KEY               # Groq API key
AZURE_STORAGE_CONNECTION_STRING  # Azure Storage connection
AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT  # Document Intelligence endpoint
AZURE_DOCUMENT_INTELLIGENCE_KEY      # Document Intelligence key
```

## 📦 Deployment

### Automatic Deployment

- **PR to develop** → Deploys to Testing
- **Push to develop** → Deploys to Staging
- **Push to main** → Deploys to Production

### Manual Deployment

```powershell
# Local deployment script
.\deploy.ps1
```

## 🧪 Testing

```bash
# Run tests
pytest tests/

# Run with coverage
pytest tests/ --cov=app --cov-report=html

# Lint code
flake8 app.py
```

## 📊 Monitoring

### View Logs

```bash
# Azure App Service logs
az webapp log tail --name prashant-app --resource-group prashant-rg

# Docker Compose logs
docker-compose logs -f rag-webapp
```

### Health Checks

- Testing: https://prashant-app-test.azurewebsites.net/health
- Staging: https://prashant-app-staging.azurewebsites.net/health
- Production: https://prashant-app.azurewebsites.net/health

## 📝 API Documentation

### Endpoints

#### GET /health
Health check endpoint

**Response:**
```json
{
  "status": "healthy",
  "service": "RAG Web App"
}
```

#### POST /api/upload
Upload a document (PDF or text)

**Request:**
```bash
curl -X POST /api/upload -F "file=@document.pdf"
```

**Response:**
```json
{
  "message": "Document uploaded and indexed successfully",
  "filename": "document.pdf",
  "chunks": 15
}
```

#### POST /api/query
Query the documents

**Request:**
```json
{
  "question": "What is the main topic?"
}
```

**Response:**
```json
{
  "answer": "The main topic is...",
  "intermediate_steps": [...],
  "message_count": 5
}
```

#### GET /api/documents
List uploaded documents

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'feat: add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request to `develop`

### Commit Message Convention

Follow [Conventional Commits](https://www.conventionalcommits.org/):

- `feat:` New feature
- `fix:` Bug fix
- `docs:` Documentation changes
- `style:` Code style changes (formatting)
- `refactor:` Code refactoring
- `test:` Adding tests
- `chore:` Maintenance tasks

## 📄 License

MIT License - see LICENSE file for details

## 👥 Team

- **Prashant** - Initial work

## 🔗 Links

- [Azure Portal](https://portal.azure.com)
- [GitHub Actions](https://github.com/YOUR_USERNAME/azure-rag-app/actions)
- [Production App](https://prashant-app.azurewebsites.net)
