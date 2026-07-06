import json
import logging
from typing import AsyncGenerator

from fastapi import APIRouter, Request
from google.adk.runners import Runner
from google.adk.sessions import InMemorySessionService
from google.genai import types
from sse_starlette.sse import EventSourceResponse

from counter.api.models import ChatRequest, HealthResponse

logger = logging.getLogger(__name__)

router = APIRouter()
session_service = InMemorySessionService()


async def _stream_agent_response(
    runner: Runner, user_id: str, session_id: str, message: str
) -> AsyncGenerator[dict, None]:
    content = types.Content(role="user", parts=[types.Part(text=message)])

    async for event in runner.run_async(
        user_id=user_id,
        session_id=session_id,
        new_message=content,
    ):
        if event.content and event.content.parts:
            for part in event.content.parts:
                if part.text:
                    yield {"data": json.dumps({"text": part.text, "done": False})}

        if event.turn_complete:
            yield {"data": json.dumps({"text": "", "done": True})}


@router.post("/chat")
async def chat(request: Request, body: ChatRequest):
    runner: Runner = request.app.state.runner

    await session_service.create_session(
        app_name="counter_merchant",
        user_id=body.session_id,
        session_id=body.session_id,
    )

    return EventSourceResponse(
        _stream_agent_response(
            runner=runner,
            user_id=body.session_id,
            session_id=body.session_id,
            message=body.message,
        )
    )


@router.get("/health")
async def health(request: Request) -> HealthResponse:
    return HealthResponse(
        status="ok",
        mode=request.app.state.settings.counter_mode,
        grounding_enabled=request.app.state.grounding.enabled,
    )
