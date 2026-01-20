# Quick Setup Guide

## 🚀 Quick Start (5 minutes)

### Step 1: Configure Environment Variables

1. Copy the example environment file:
   ```powershell
   Copy-Item .env.example .env
   ```

2. Edit `.env` and add your actual credentials:
   - Get Azure Search key from Azure Portal → prashant-ai-search → Keys
   - Get Azure OpenAI key from Azure Portal → prashant-llm → Keys and Endpoint
   - Get Storage connection string from Azure Portal → prashant1storage → Access keys
   - Get Groq API key from https://console.groq.com/

### Step 2: Test Locally (Optional)

```powershell
# Using Docker Compose (recommended)
docker-compose up --build

# OR using Python directly
python -m venv venv
.\venv\Scripts\activate
pip install -r requirements.txt
python app.py
```

Visit http://localhost:8000

### Step 3: Deploy to Azure

```powershell
# Run the deployment script
.\deploy.ps1
```

That's it! Your app will be deployed to Azure App Service.

## 📋 Prerequisites Checklist

- [ ] Azure CLI installed (`az --version`)
- [ ] Docker installed (`docker --version`)
- [ ] Logged into Azure (`az login`)
- [ ] All Azure services created (listed in main README)
- [ ] Groq API key obtained
- [ ] `.env` file configured with all credentials

## 🔑 Getting Your API Keys

### Azure Search Key
1. Go to Azure Portal
2. Navigate to **prashant-ai-search**
3. Click **Keys** in the left menu
4. Copy the **Primary admin key**

### Azure OpenAI Key
1. Go to Azure Portal
2. Navigate to **prashant-llm**
3. Click **Keys and Endpoint**
4. Copy **KEY 1** and **Endpoint**

### Azure Storage Connection String
1. Go to Azure Portal
2. Navigate to **prashant1storage**
3. Click **Access keys**
4. Click **Show** and copy **Connection string**

### Groq API Key
1. Visit https://console.groq.com/
2. Sign up or log in
3. Go to **API Keys**
4. Create a new API key
5. Copy the key (you won't see it again!)

## 🎯 Deployment Options

### Option 1: Automated Script (Easiest)
```powershell
.\deploy.ps1
```

### Option 2: Azure CLI Manual
```powershell
# Build image
docker build -t rag-webapp:latest .

# Create ACR (if needed)
az acr create --resource-group prashantrg --name prashantregistry --sku Basic

# Push to ACR
az acr build --registry prashantregistry --image rag-webapp:latest .

# Deploy to App Service
az webapp config container set `
  --name prashant-app `
  --resource-group prashantrg `
  --docker-custom-image-name prashantregistry.azurecr.io/rag-webapp:latest
```

### Option 3: Azure DevOps Pipeline
1. Create Azure DevOps project
2. Import `azure-pipelines.yml`
3. Configure service connection
4. Run pipeline

## 🧪 Testing Your Deployment

### 1. Health Check
```powershell
curl https://prashant-app.azurewebsites.net/health
```

### 2. Upload a Test Document
Create a test file `test.txt`:
```
This is a test document about artificial intelligence.
AI is transforming how we build applications.
```

Upload via the web interface or API:
```powershell
curl -X POST -F "file=@test.txt" https://prashant-app.azurewebsites.net/api/upload
```

### 3. Query the System
```powershell
curl -X POST https://prashant-app.azurewebsites.net/api/query `
  -H "Content-Type: application/json" `
  -d '{"question": "What is this document about?"}'
```

## 🔧 Troubleshooting

### Container won't start
```powershell
# Check logs
az webapp log tail --name prashant-app --resource-group prashantrg

# Check configuration
az webapp config show --name prashant-app --resource-group prashantrg
```

### Environment variables not set
```powershell
# List current settings
az webapp config appsettings list --name prashant-app --resource-group prashantrg

# Set a specific setting
az webapp config appsettings set `
  --name prashant-app `
  --resource-group prashantrg `
  --settings WEBSITES_PORT=8000
```

### Search index doesn't exist
```powershell
# The index will be created automatically on first document upload
# Or create manually in Azure Portal → prashant-ai-search → Indexes
```

## 📊 Monitoring

### View Logs
```powershell
# Stream logs
az webapp log tail --name prashant-app --resource-group prashantrg

# Download logs
az webapp log download --name prashant-app --resource-group prashantrg
```

### Enable Application Insights
```powershell
az monitor app-insights component create `
  --app prashant-app-insights `
  --location koreacentral `
  --resource-group prashantrg `
  --application-type web

# Link to App Service
az webapp config appsettings set `
  --name prashant-app `
  --resource-group prashantrg `
  --settings APPLICATIONINSIGHTS_CONNECTION_STRING="<connection-string>"
```

## 🎨 Customization

### Change LLM Model
Edit `.env`:
```
GROQ_MODEL=llama2-70b-4096
```

Available models:
- `mixtral-8x7b-32768` (default)
- `llama2-70b-4096`
- `gemma-7b-it`

### Adjust Chunk Size
Edit `app.py`, line ~90:
```python
text_splitter = RecursiveCharacterTextSplitter(
    chunk_size=1000,  # Adjust this
    chunk_overlap=200  # And this
)
```

### Change Number of Retrieved Documents
Edit `app.py`, line ~70:
```python
retriever=vector_store.as_retriever(search_kwargs={"k": 3})  # Change k value
```

## 🚀 Next Steps

1. **Add Authentication**: Implement Azure AD authentication
2. **Add Rate Limiting**: Protect your API endpoints
3. **Implement Caching**: Use Redis for query caching
4. **Add More Document Types**: Support PDF, DOCX, etc.
5. **Improve UI**: Customize the web interface
6. **Set Up CI/CD**: Automate deployments with Azure DevOps

## 📞 Support

If you encounter issues:
1. Check the logs: `az webapp log tail --name prashant-app --resource-group prashantrg`
2. Verify all environment variables are set correctly
3. Ensure all Azure services are in the same region (Korea Central)
4. Check that your API keys are valid and not expired

---

Happy coding! 🎉
