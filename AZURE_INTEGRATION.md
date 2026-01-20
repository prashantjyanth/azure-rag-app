# Azure Document Intelligence & AI Search Integration

## Overview
The application now uses **Azure Document Intelligence** (formerly Form Recognizer) for superior PDF text extraction and **Azure AI Search** for vector storage and retrieval.

## Features

### 🔍 Azure Document Intelligence
- **Superior OCR**: Better text extraction from scanned PDFs and images
- **Layout Understanding**: Preserves document structure and reading order
- **Multi-language Support**: Handles documents in multiple languages
- **Automatic Fallback**: Falls back to PyPDF2 if Document Intelligence is not configured

### 🔎 Azure AI Search
- **Vector Search**: Semantic search using embeddings
- **Hybrid Search**: Combines keyword and vector search
- **Scalable**: Handles large document collections
- **Integrated**: Works seamlessly with Azure OpenAI embeddings

## Configuration

### Required Environment Variables

Add these to your `.env` file:

```env
# Azure AI Search (Required)
AZURE_SEARCH_ENDPOINT=https://your-search-service.search.windows.net
AZURE_SEARCH_KEY=your-search-admin-key
AZURE_SEARCH_INDEX_NAME=documents-index

# Azure OpenAI (Required for embeddings)
AZURE_OPENAI_ENDPOINT=https://your-openai-service.openai.azure.com/
AZURE_OPENAI_KEY=your-openai-key
AZURE_OPENAI_EMBEDDING_DEPLOYMENT=text-embedding-ada-002
AZURE_OPENAI_API_VERSION=2024-02-01

# Azure Document Intelligence (Optional but recommended for PDFs)
AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT=https://your-doc-intel.cognitiveservices.azure.com/
AZURE_DOCUMENT_INTELLIGENCE_KEY=your-doc-intel-key

# Groq (Required for LLM)
GROQ_API_KEY=your-groq-api-key
GROQ_MODEL=mixtral-8x7b-32768
```

## How It Works

### PDF Processing Flow

1. **Upload PDF** → `/api/upload`
2. **Text Extraction**:
   - If Document Intelligence is configured → Use prebuilt-read model
   - Otherwise → Fallback to PyPDF2
3. **Text Chunking** → RecursiveCharacterTextSplitter
4. **Generate Embeddings** → Azure OpenAI
5. **Store in Vector DB** → Azure AI Search
6. **Optional** → Store original file in Azure Blob Storage

### Query Flow

1. **User Question** → `/api/query`
2. **Generate Query Embedding** → Azure OpenAI
3. **Vector Search** → Azure AI Search (retrieves top 3 relevant chunks)
4. **Generate Answer** → Groq LLM with context
5. **Return Response** → Answer + source documents

## API Endpoints

### Upload Document
```bash
POST /api/upload
Content-Type: multipart/form-data

# Upload PDF
curl -X POST http://localhost:8000/api/upload \
  -F "file=@document.pdf"

# Upload text file
curl -X POST http://localhost:8000/api/upload \
  -F "file=@document.txt"
```

**Response:**
```json
{
  "message": "Document uploaded and indexed successfully",
  "filename": "document.pdf",
  "chunks": 15
}
```

### Query Documents
```bash
POST /api/query
Content-Type: application/json

curl -X POST http://localhost:8000/api/query \
  -H "Content-Type: application/json" \
  -d '{"question": "What is the main topic of the document?"}'
```

**Response:**
```json
{
  "answer": "The main topic is...",
  "source_documents": [
    {
      "content": "Relevant text chunk...",
      "metadata": {
        "source": "document.pdf",
        "chunk": 0
      }
    }
  ]
}
```

### List Documents
```bash
GET /api/documents

curl http://localhost:8000/api/documents
```

## Azure Document Intelligence Benefits

### vs PyPDF2

| Feature | Document Intelligence | PyPDF2 |
|---------|----------------------|---------|
| **OCR Quality** | ✅ Excellent (AI-powered) | ⚠️ Basic (text layer only) |
| **Scanned PDFs** | ✅ Full support | ❌ No OCR |
| **Layout Preservation** | ✅ Yes | ⚠️ Limited |
| **Tables** | ✅ Structured extraction | ❌ No |
| **Handwriting** | ✅ Supported | ❌ No |
| **Multi-language** | ✅ 100+ languages | ⚠️ Limited |
| **Cost** | 💰 Pay per page | ✅ Free |

### When to Use Document Intelligence

✅ **Use Document Intelligence when:**
- Processing scanned documents or images
- Need high-quality OCR
- Documents contain tables, forms, or complex layouts
- Working with handwritten text
- Multi-language documents
- Production applications requiring accuracy

⚠️ **Use PyPDF2 when:**
- Processing simple text-based PDFs
- Cost is a concern
- Document Intelligence is not available
- Testing/development

## Azure AI Search Features

### Vector Search Configuration

The app automatically configures Azure AI Search with:
- **Vector fields** for semantic search
- **Embedding dimensions** matching Azure OpenAI model (1536 for text-embedding-ada-002)
- **Metadata fields** for filtering and source tracking

### Search Parameters

Current configuration:
```python
retriever = vector_store.as_retriever(
    search_kwargs={"k": 3}  # Returns top 3 most relevant chunks
)
```

You can customize:
- `k`: Number of results to retrieve
- `search_type`: "similarity" (default) or "hybrid"
- `score_threshold`: Minimum relevance score

## Deployment

### Local Testing
```powershell
# Build and run with Docker Compose
docker-compose up --build -d

# Test upload
Invoke-RestMethod -Uri http://localhost:8000/api/upload `
  -Method Post `
  -Form @{file = Get-Item "test.pdf"}
```

### Azure Deployment
```powershell
# Deploy with all environment variables
.\deploy-complete.ps1
```

This will:
1. Build Docker image
2. Push to Azure Container Registry
3. Configure App Service
4. Set all environment variables (including Document Intelligence)
5. Restart the app

## Monitoring & Logs

### View Application Logs
```powershell
az webapp log tail --name prashant-app --resource-group prashant-rg
```

### Check Document Intelligence Usage
```powershell
# View logs for Document Intelligence calls
docker-compose logs -f rag-webapp | grep "Document Intelligence"
```

You'll see:
- ✅ `Using Azure Document Intelligence to extract text from {filename}`
- ⚠️ `Document Intelligence failed, falling back to PyPDF2`
- ✅ `Successfully extracted {n} characters using Document Intelligence`

## Cost Optimization

### Document Intelligence Pricing
- **Free Tier**: 500 pages/month
- **Standard**: ~$1.50 per 1,000 pages

### Tips to Reduce Costs
1. **Cache processed documents** in Azure Blob Storage
2. **Use PyPDF2 for simple PDFs** (automatic fallback)
3. **Batch process** multiple documents
4. **Monitor usage** via Azure Portal

## Troubleshooting

### Document Intelligence Not Working

**Check logs:**
```powershell
docker-compose logs rag-webapp | grep "Document Intelligence"
```

**Common issues:**
1. ❌ Endpoint/key not set → Falls back to PyPDF2
2. ❌ Invalid credentials → Check `.env` file
3. ❌ Quota exceeded → Check Azure Portal usage
4. ❌ Network issues → Check firewall/proxy settings

### Azure AI Search Issues

**Index not found:**
```powershell
# The app will create the index automatically on first upload
# Check Azure Portal → AI Search → Indexes
```

**Connection errors:**
```powershell
# Verify credentials
az search service show --name your-search-service --resource-group your-rg
```

## Next Steps

1. ✅ Add your Document Intelligence credentials to `.env`
2. ✅ Deploy to Azure: `.\deploy-complete.ps1`
3. ✅ Upload test PDFs to verify OCR quality
4. ✅ Monitor logs for Document Intelligence usage
5. ✅ Adjust chunk size/overlap for your use case

## Resources

- [Azure Document Intelligence Docs](https://learn.microsoft.com/azure/ai-services/document-intelligence/)
- [Azure AI Search Docs](https://learn.microsoft.com/azure/search/)
- [Azure OpenAI Embeddings](https://learn.microsoft.com/azure/ai-services/openai/concepts/embeddings)
