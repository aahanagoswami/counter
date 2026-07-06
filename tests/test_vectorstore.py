from counter.rag.vectorstore.base import SearchResult, VectorStore


class InMemoryVectorStore(VectorStore):
    """Test-only implementation for verifying the VectorStore interface contract."""

    def __init__(self) -> None:
        self._data: dict[str, dict] = {}

    async def upsert(self, id: str, embedding: list[float], text: str, metadata: dict) -> None:
        self._data[id] = {"embedding": embedding, "text": text, "metadata": metadata}

    async def search(self, embedding: list[float], top_k: int = 3) -> list[SearchResult]:
        results = []
        for entry in self._data.values():
            results.append(SearchResult(text=entry["text"], metadata=entry["metadata"], score=1.0))
        return results[:top_k]

    async def delete(self, id: str) -> None:
        self._data.pop(id, None)


async def test_upsert_and_search() -> None:
    store = InMemoryVectorStore()
    await store.upsert("doc-1", [0.1, 0.2], "Return policy text", {"source": "returns.md"})

    results = await store.search([0.1, 0.2], top_k=3)
    assert len(results) == 1
    assert results[0].text == "Return policy text"
    assert results[0].metadata["source"] == "returns.md"


async def test_search_empty_store() -> None:
    store = InMemoryVectorStore()
    results = await store.search([0.1, 0.2], top_k=3)
    assert len(results) == 0


async def test_delete() -> None:
    store = InMemoryVectorStore()
    await store.upsert("doc-1", [0.1, 0.2], "Some text", {"source": "test.md"})
    await store.delete("doc-1")

    results = await store.search([0.1, 0.2], top_k=3)
    assert len(results) == 0


async def test_search_respects_top_k() -> None:
    store = InMemoryVectorStore()
    await store.upsert("doc-1", [0.1], "Text 1", {"source": "a.md"})
    await store.upsert("doc-2", [0.2], "Text 2", {"source": "b.md"})
    await store.upsert("doc-3", [0.3], "Text 3", {"source": "c.md"})

    results = await store.search([0.1], top_k=2)
    assert len(results) == 2


async def test_grounding_service_disabled_without_key() -> None:
    from counter.config import Settings
    from counter.rag.grounding import GroundingService

    settings = Settings(pinecone_api_key="")
    service = GroundingService(settings)

    assert not service.enabled
    result = await service.retrieve("What is your return policy?")
    assert result == ""
