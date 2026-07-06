from pinecone import Pinecone

from counter.rag.vectorstore.base import SearchResult, VectorStore


class PineconeVectorStore(VectorStore):
    def __init__(self, api_key: str, index_name: str) -> None:
        self._pc = Pinecone(api_key=api_key)
        self._index = self._pc.Index(index_name)

    async def upsert(self, id: str, embedding: list[float], text: str, metadata: dict) -> None:
        metadata_with_text = {**metadata, "text": text}
        self._index.upsert(
            vectors=[{"id": id, "values": embedding, "metadata": metadata_with_text}]
        )

    async def search(self, embedding: list[float], top_k: int = 3) -> list[SearchResult]:
        results = self._index.query(vector=embedding, top_k=top_k, include_metadata=True)
        return [
            SearchResult(
                text=match.get("metadata", {}).pop("text", ""),
                metadata=match.get("metadata", {}),
                score=match.get("score", 0.0),
            )
            for match in results.get("matches", [])
        ]

    async def delete(self, id: str) -> None:
        self._index.delete(ids=[id])
