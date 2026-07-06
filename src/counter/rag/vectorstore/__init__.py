from counter.config import Settings
from counter.rag.vectorstore.base import VectorStore


def create_vector_store(settings: Settings) -> VectorStore:
    if settings.vector_store_type == "pinecone":
        from counter.rag.vectorstore.pinecone_store import PineconeVectorStore

        return PineconeVectorStore(
            api_key=settings.pinecone_api_key,
            index_name=settings.pinecone_index_name,
        )
    elif settings.vector_store_type == "vertex":
        raise NotImplementedError(
            "Vertex AI Vector Search is planned for enterprise mode. "
            "Set use_pinecone=false in terraform.tfvars and implement VertexVectorStore."
        )
    else:
        raise ValueError(f"Unknown vector store type: {settings.vector_store_type}")
