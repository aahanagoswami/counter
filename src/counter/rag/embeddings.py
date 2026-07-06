from google import genai


class EmbeddingService:
    def __init__(
        self,
        model_name: str = "text-embedding-005",
        project_id: str = "",
        region: str = "us-central1",
    ) -> None:
        self._client = genai.Client(vertexai=True, project=project_id, location=region)
        self._model = model_name

    async def embed(self, text: str) -> list[float]:
        response = self._client.models.embed_content(model=self._model, contents=text)
        return list(response.embeddings[0].values)

    async def embed_batch(self, texts: list[str]) -> list[list[float]]:
        response = self._client.models.embed_content(model=self._model, contents=texts)
        return [list(e.values) for e in response.embeddings]
