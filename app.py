import os
import io
from dotenv import load_dotenv
from flask import Flask, request, jsonify, render_template
from langchain_groq import ChatGroq
from langchain.text_splitter import RecursiveCharacterTextSplitter
from langchain_openai import AzureOpenAIEmbeddings
from langchain_community.vectorstores import AzureSearch
from langchain.prompts import PromptTemplate
from azure.core.credentials import AzureKeyCredential
from azure.search.documents import SearchClient
from azure.storage.blob import BlobServiceClient
from azure.ai.formrecognizer import DocumentAnalysisClient
import logging

# Load environment variables from .env file
load_dotenv()

# Configure comprehensive logging for Azure App Service
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.StreamHandler()  # Output to stdout for Azure App Service logs
    ]
)
logger = logging.getLogger(__name__)

# Log startup information
logger.info("="*60)
logger.info("RAG Web App Starting...")
logger.info("="*60)

app = Flask(__name__)

# Azure Configuration from environment variables
AZURE_SEARCH_ENDPOINT = os.getenv("AZURE_SEARCH_ENDPOINT")
AZURE_SEARCH_KEY = os.getenv("AZURE_SEARCH_KEY")
AZURE_SEARCH_INDEX_NAME = os.getenv("AZURE_SEARCH_INDEX_NAME", "documents-index")

AZURE_OPENAI_ENDPOINT = os.getenv("AZURE_OPENAI_ENDPOINT")
AZURE_OPENAI_KEY = os.getenv("AZURE_OPENAI_KEY")
AZURE_OPENAI_EMBEDDING_DEPLOYMENT = os.getenv("AZURE_OPENAI_EMBEDDING_DEPLOYMENT", "text-embedding-ada-002")
AZURE_OPENAI_API_VERSION = os.getenv("AZURE_OPENAI_API_VERSION", "2024-02-01")

AZURE_STORAGE_CONNECTION_STRING = os.getenv("AZURE_STORAGE_CONNECTION_STRING")
AZURE_STORAGE_CONTAINER = os.getenv("AZURE_STORAGE_CONTAINER", "documents")

# Azure Document Intelligence (Form Recognizer)
AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT = os.getenv("AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT")
AZURE_DOCUMENT_INTELLIGENCE_KEY = os.getenv("AZURE_DOCUMENT_INTELLIGENCE_KEY")

GROQ_API_KEY = os.getenv("GROQ_API_KEY")
GROQ_MODEL = os.getenv("GROQ_MODEL", "mixtral-8x7b-32768")

# Initialize components
def initialize_rag_agent():
    """Initialize the RAG agent with LangGraph and Azure services"""
    try:
        logger.info("Starting RAG agent initialization...")
        
        from langgraph.prebuilt import create_react_agent
        from langchain.tools.retriever import create_retriever_tool
        
        logger.info(f"Azure OpenAI Endpoint: {AZURE_OPENAI_ENDPOINT}")
        logger.info(f"Azure Search Endpoint: {AZURE_SEARCH_ENDPOINT}")
        logger.info(f"Groq Model: {GROQ_MODEL}")
        
        # Initialize Azure OpenAI Embeddings
        logger.info("Initializing Azure OpenAI Embeddings...")
        embeddings = AzureOpenAIEmbeddings(
            azure_endpoint=AZURE_OPENAI_ENDPOINT,
            api_key=AZURE_OPENAI_KEY,
            azure_deployment=AZURE_OPENAI_EMBEDDING_DEPLOYMENT,
            api_version=AZURE_OPENAI_API_VERSION
        )
        logger.info("✓ Azure OpenAI Embeddings initialized")
        
        # Initialize Azure Cognitive Search Vector Store
        logger.info("Initializing Azure AI Search Vector Store...")
        vector_store = AzureSearch(
            azure_search_endpoint=AZURE_SEARCH_ENDPOINT,
            azure_search_key=AZURE_SEARCH_KEY,
            index_name=AZURE_SEARCH_INDEX_NAME,
            embedding_function=embeddings.embed_query
        )
        logger.info("✓ Azure AI Search Vector Store initialized")
        
        # Initialize Groq LLM
        logger.info("Initializing Groq LLM...")
        llm = ChatGroq(
            api_key=GROQ_API_KEY,
            model=GROQ_MODEL,
            temperature=0
        )
        logger.info("✓ Groq LLM initialized")
        
        # Create retriever from vector store
        logger.info("Creating retriever...")
        retriever = vector_store.as_retriever(search_type="similarity")
        logger.info("✓ Retriever created")
        
        # Create retriever tool for the agent
        logger.info("Creating retriever tool...")
        retriever_tool = create_retriever_tool(
            retriever,
            name="search_documents",
            description="Search for information in uploaded documents. Use this tool to find relevant context before answering questions about the documents. Input should be a search query."
        )
        logger.info("✓ Retriever tool created")
        
        tools = [retriever_tool]
        
        # Create LangGraph ReAct agent
        logger.info("Creating LangGraph ReAct agent...")
        agent_executor = create_react_agent(
            llm,
            tools,
            state_modifier="You are a helpful AI assistant that answers questions based on uploaded documents. "
                          "Always search the documents first before answering. "
                          "If you cannot find relevant information, say so clearly."
        )
        logger.info("✓ LangGraph ReAct agent created")
        
        logger.info("="*60)
        logger.info("LangGraph RAG agent initialized successfully!")
        logger.info("="*60)
        return agent_executor, vector_store, embeddings
    
    except Exception as e:
        logger.error(f"Error initializing RAG agent: {str(e)}")
        raise

def extract_text_from_pdf(file_content: bytes, filename: str) -> str:
    """
    Extract text from PDF using Azure Document Intelligence (Form Recognizer)
    Falls back to PyPDF2 if Document Intelligence is not configured
    """
    # Try Azure Document Intelligence first (better OCR and layout understanding)
    if AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT and AZURE_DOCUMENT_INTELLIGENCE_KEY:
        try:
            logger.info(f"Using Azure Document Intelligence to extract text from {filename}")
            document_analysis_client = DocumentAnalysisClient(
                endpoint=AZURE_DOCUMENT_INTELLIGENCE_ENDPOINT,
                credential=AzureKeyCredential(AZURE_DOCUMENT_INTELLIGENCE_KEY)
            )
            
            # Analyze document with "prebuilt-read" model for text extraction
            poller = document_analysis_client.begin_analyze_document(
                "prebuilt-read",
                document=file_content
            )
            result = poller.result()
            
            # Extract text with page information
            content = ""
            for page_num, page in enumerate(result.pages, start=1):
                content += f"\n--- Page {page_num} ---\n"
                # Get text in reading order
                for line in page.lines:
                    content += line.content + "\n"
            
            logger.info(f"Successfully extracted {len(content)} characters using Document Intelligence")
            return content
            
        except Exception as e:
            logger.warning(f"Document Intelligence failed, falling back to PyPDF2: {str(e)}")
    
    # Fallback to PyPDF2
    try:
        logger.info(f"Using PyPDF2 to extract text from {filename}")
        from PyPDF2 import PdfReader
        
        pdf_file = io.BytesIO(file_content)
        pdf_reader = PdfReader(pdf_file)
        content = ""
        for page_num, page in enumerate(pdf_reader.pages, start=1):
            content += f"\n--- Page {page_num} ---\n"
            content += page.extract_text() + "\n"
        
        logger.info(f"Successfully extracted {len(content)} characters using PyPDF2")
        return content
        
    except Exception as e:
        logger.error(f"Failed to extract text from PDF: {str(e)}")
        raise Exception(f"Unable to extract text from PDF: {str(e)}")


# Global variables
agent_executor = None
vector_store = None
embeddings = None

@app.route('/')
def home():
    """Render the home page"""
    return render_template('index.html')

@app.route('/health')
def health():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "service": "RAG Web App"}), 200

@app.route('/api/query', methods=['POST'])
def query():
    """Handle RAG queries using LangGraph agent"""
    global agent_executor
    
    try:
        logger.info("-" * 60)
        logger.info("Received query request")
        
        data = request.get_json()
        question = data.get('question', '')
        logger.info(f"Question: {question}")
        
        if not question:
            logger.warning("No question provided in request")
            return jsonify({"error": "Question is required"}), 400
        
        # Initialize agent if not already done
        if agent_executor is None:
            logger.info("Agent not initialized, initializing now...")
            agent_executor, _, _ = initialize_rag_agent()
        else:
            logger.info("Using existing agent executor")
        
        # Get answer from LangGraph RAG agent
        logger.info("Invoking LangGraph agent...")
        result = agent_executor.invoke({"messages": [("user", question)]})
        logger.info(f"Agent invocation complete. Result keys: {result.keys()}")
        
        # Extract the final answer from messages
        messages = result.get('messages', [])
        logger.info(f"Received {len(messages)} messages from agent")
        
        answer = "No answer generated"
        intermediate_steps = []
        
        # Process messages to extract answer and steps
        for i, msg in enumerate(messages):
            logger.info(f"Message {i}: type={type(msg).__name__}, has_content={hasattr(msg, 'content')}")
            
            if hasattr(msg, 'content'):
                # AIMessage with final answer
                if hasattr(msg, 'type') and msg.type == 'ai':
                    answer = msg.content
                    logger.info(f"Found AI answer: {answer[:100]}...")
                # ToolMessage with intermediate results
                elif hasattr(msg, 'type') and msg.type == 'tool':
                    tool_result = {
                        "tool": msg.name if hasattr(msg, 'name') else "search_documents",
                        "result": str(msg.content)[:200] + "..." if len(str(msg.content)) > 200 else str(msg.content)
                    }
                    intermediate_steps.append(tool_result)
                    logger.info(f"Found tool result: {tool_result['tool']}")
        
        response = {
            "answer": answer,
            "intermediate_steps": intermediate_steps,
            "message_count": len(messages)
        }
        
        logger.info(f"Returning response with answer length: {len(answer)}")
        logger.info("-" * 60)
        return jsonify(response), 200
    
    except Exception as e:
        logger.error(f"Error processing query: {str(e)}")
        import traceback
        logger.error(f"Full traceback:\n{traceback.format_exc()}")
        return jsonify({"error": str(e)}), 500

@app.route('/api/upload', methods=['POST'])
def upload_document():
    """Upload and index a document"""
    global vector_store, embeddings
    
    try:
        if 'file' not in request.files:
            return jsonify({"error": "No file provided"}), 400
        
        file = request.files['file']
        
        if file.filename == '':
            return jsonify({"error": "No file selected"}), 400
        
        # Read file content based on file type
        file_content = file.read()
        filename = file.filename.lower()
        
        # Extract text from file
        if filename.endswith('.pdf'):
            # Use Azure Document Intelligence or PyPDF2 for PDF extraction
            content = extract_text_from_pdf(file_content, file.filename)
        else:
            # Handle text files
            try:
                content = file_content.decode('utf-8')
            except UnicodeDecodeError:
                # Try other encodings
                try:
                    content = file_content.decode('latin-1')
                except:
                    return jsonify({"error": "Unable to decode file. Please upload a text or PDF file."}), 400
        
        if not content.strip():
            return jsonify({"error": "No text content found in file"}), 400
        
        # Initialize components if needed
        if vector_store is None or embeddings is None:
            _, vector_store, embeddings = initialize_rag_agent()
        
        # Split text into chunks
        text_splitter = RecursiveCharacterTextSplitter(
            chunk_size=1000,
            chunk_overlap=200,
            length_function=len
        )
        chunks = text_splitter.split_text(content)
        
        # Add to vector store
        metadatas = [{"source": file.filename, "chunk": i} for i in range(len(chunks))]
        vector_store.add_texts(texts=chunks, metadatas=metadatas)
        
        # Optional: Upload to Azure Blob Storage
        if AZURE_STORAGE_CONNECTION_STRING:
            blob_service_client = BlobServiceClient.from_connection_string(AZURE_STORAGE_CONNECTION_STRING)
            blob_client = blob_service_client.get_blob_client(
                container=AZURE_STORAGE_CONTAINER,
                blob=file.filename
            )
            blob_client.upload_blob(file_content, overwrite=True)
        
        logger.info(f"Document {file.filename} uploaded and indexed successfully")
        return jsonify({
            "message": "Document uploaded and indexed successfully",
            "filename": file.filename,
            "chunks": len(chunks)
        }), 200
    
    except Exception as e:
        logger.error(f"Error uploading document: {str(e)}")
        return jsonify({"error": str(e)}), 500

@app.route('/api/documents', methods=['GET'])
def list_documents():
    """List all indexed documents"""
    try:
        if AZURE_STORAGE_CONNECTION_STRING:
            blob_service_client = BlobServiceClient.from_connection_string(AZURE_STORAGE_CONNECTION_STRING)
            container_client = blob_service_client.get_container_client(AZURE_STORAGE_CONTAINER)
            
            blobs = []
            for blob in container_client.list_blobs():
                blobs.append({
                    "name": blob.name,
                    "size": blob.size,
                    "last_modified": blob.last_modified.isoformat()
                })
            
            return jsonify({"documents": blobs}), 200
        else:
            return jsonify({"documents": []}), 200
    
    except Exception as e:
        logger.error(f"Error listing documents: {str(e)}")
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    port = int(os.getenv('PORT', 8000))
    app.run(host='0.0.0.0', port=port, debug=False)
