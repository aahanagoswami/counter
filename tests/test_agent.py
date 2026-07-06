from counter.agent.merchant_agent import create_merchant_agent
from counter.agent.prompts import MERCHANT_SYSTEM_PROMPT
from counter.config import Settings
from counter.rag.grounding import GroundingService


def test_agent_has_correct_name():
    settings = Settings(pinecone_api_key="")
    grounding = GroundingService(settings)
    agent = create_merchant_agent(settings, grounding)
    assert agent.name == "counter_merchant"


def test_agent_has_three_tools():
    settings = Settings(pinecone_api_key="")
    grounding = GroundingService(settings)
    agent = create_merchant_agent(settings, grounding)
    assert len(agent.tools) == 3


def test_agent_uses_configured_model():
    settings = Settings(pinecone_api_key="", model_name="gemini-2.5-pro")
    grounding = GroundingService(settings)
    agent = create_merchant_agent(settings, grounding)
    assert agent.model == "gemini-2.5-pro"


def test_agent_instruction_matches_prompt():
    settings = Settings(pinecone_api_key="")
    grounding = GroundingService(settings)
    agent = create_merchant_agent(settings, grounding)
    assert agent.instruction == MERCHANT_SYSTEM_PROMPT


def test_agent_has_before_model_callback():
    settings = Settings(pinecone_api_key="")
    grounding = GroundingService(settings)
    agent = create_merchant_agent(settings, grounding)
    assert agent.before_model_callback is not None
