import logging

from counter.config import Settings
from counter.rag.vectorstore.base import VectorStore

logger = logging.getLogger(__name__)


class GroundingService:
    def __init__(self, settings: Settings) -> None:
        self._store: VectorStore | None = None
        self._embedder = None
        self._settings = settings

        if not settings.pinecone_api_key:
            logger.warning("No PINECONE_API_KEY set — RAG grounding disabled.")
            return

        try:
            from counter.rag.embeddings import EmbeddingService
            from counter.rag.vectorstore import create_vector_store

            self._store = create_vector_store(settings)
            self._embedder = EmbeddingService(
                model_name=settings.embedding_model,
                project_id=settings.gcp_project_id,
                region=settings.gcp_region,
            )
        except Exception as e:
            logger.warning("Failed to initialize RAG grounding: %s", e)

    @property
    def enabled(self) -> bool:
        return self._store is not None and self._embedder is not None

    async def retrieve(self, query: str, top_k: int = 3) -> str:
        if not self.enabled:
            return ""

        query_embedding = await self._embedder.embed(query)  # type: ignore[union-attr]
        results = await self._store.search(query_embedding, top_k=top_k)  # type: ignore[union-attr]
        if not results:
            return ""

        sections = []
        for result in results:
            source = result.metadata.get("source", "unknown")
            sections.append(f"### Source: {source}\n{result.text}")
        return "\n\n".join(sections)
