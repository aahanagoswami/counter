from abc import ABC, abstractmethod
from dataclasses import dataclass


@dataclass
class SearchResult:
    text: str
    metadata: dict
    score: float


class VectorStore(ABC):
    @abstractmethod
    async def upsert(self, id: str, embedding: list[float], text: str, metadata: dict) -> None: ...

    @abstractmethod
    async def search(self, embedding: list[float], top_k: int = 3) -> list[SearchResult]: ...

    @abstractmethod
    async def delete(self, id: str) -> None: ...
