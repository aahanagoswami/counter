from pydantic import BaseModel, Field


class ChatRequest(BaseModel):
    message: str = Field(..., min_length=1, max_length=4096)
    session_id: str = Field(..., min_length=1, max_length=128)


class HealthResponse(BaseModel):
    status: str = "ok"
    mode: str = "demo"
    grounding_enabled: bool = False
