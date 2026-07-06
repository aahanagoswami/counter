import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.staticfiles import StaticFiles
from google.adk.runners import Runner

from counter.agent.merchant_agent import create_merchant_agent
from counter.api.routes import router, session_service
from counter.config import Settings
from counter.rag.grounding import GroundingService

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    settings = Settings()
    logger.info(
        "Starting Counter in %s mode (model: %s)", settings.counter_mode, settings.model_name
    )

    grounding = GroundingService(settings)
    agent = create_merchant_agent(settings, grounding)

    runner = Runner(
        agent=agent,
        app_name="counter_merchant",
        session_service=session_service,
    )

    app.state.settings = settings
    app.state.grounding = grounding
    app.state.runner = runner

    grounding_status = "enabled" if grounding.enabled else "disabled (no Pinecone key)"
    logger.info("Counter ready — grounding %s", grounding_status)
    yield


app = FastAPI(title="Counter", lifespan=lifespan)
app.include_router(router)
app.mount("/", StaticFiles(directory="src/counter/static", html=True), name="static")
