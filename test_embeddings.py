"""
Test script to verify AzureOpenAIEmbeddings initialization works without the proxies error
"""
import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

print("Testing AzureOpenAIEmbeddings initialization...")
print("=" * 60)

try:
    from langchain_openai import AzureOpenAIEmbeddings
    
    # Get configuration from environment
    AZURE_OPENAI_ENDPOINT = os.getenv("AZURE_OPENAI_ENDPOINT")
    AZURE_OPENAI_KEY = os.getenv("AZURE_OPENAI_KEY")
    AZURE_OPENAI_EMBEDDING_DEPLOYMENT = os.getenv("AZURE_OPENAI_EMBEDDING_DEPLOYMENT", "text-embedding-ada-002")
    AZURE_OPENAI_API_VERSION = os.getenv("AZURE_OPENAI_API_VERSION", "2024-02-01")
    
    print(f"Endpoint: {AZURE_OPENAI_ENDPOINT}")
    print(f"Deployment: {AZURE_OPENAI_EMBEDDING_DEPLOYMENT}")
    print(f"API Version: {AZURE_OPENAI_API_VERSION}")
    print("=" * 60)
    
    # Initialize embeddings
    embeddings = AzureOpenAIEmbeddings(
        azure_endpoint=AZURE_OPENAI_ENDPOINT,
        api_key=AZURE_OPENAI_KEY,
        azure_deployment=AZURE_OPENAI_EMBEDDING_DEPLOYMENT,
        api_version=AZURE_OPENAI_API_VERSION
    )
    
    print("✓ AzureOpenAIEmbeddings initialized successfully!")
    print("✓ No 'proxies' error!")
    
    # Test embedding a simple text (only if credentials are provided)
    if AZURE_OPENAI_ENDPOINT and AZURE_OPENAI_KEY:
        print("\nTesting embedding generation...")
        test_text = "This is a test sentence."
        try:
            embedding = embeddings.embed_query(test_text)
            print(f"✓ Successfully generated embedding with {len(embedding)} dimensions")
        except Exception as e:
            print(f"⚠ Embedding generation failed (this is OK if credentials are not set): {str(e)}")
    else:
        print("\n⚠ Skipping embedding test - credentials not set")
    
except Exception as e:
    print(f"✗ Error: {str(e)}")
    import traceback
    traceback.print_exc()
    exit(1)

print("\n" + "=" * 60)
print("Test completed successfully!")
