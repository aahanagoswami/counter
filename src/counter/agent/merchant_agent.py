from google.adk.agents import Agent

from counter.agent.prompts import MERCHANT_SYSTEM_PROMPT
from counter.config import Settings
from counter.rag.grounding import GroundingService
from counter.tools.catalog_tool import (
    check_inventory,
    get_product_details,
    search_products,
)


def create_merchant_agent(settings: Settings, grounding: GroundingService) -> Agent:
    async def grounding_callback(callback_context, llm_request):
        if not grounding.enabled:
            return None

        user_message = ""
        if llm_request.contents:
            for content in reversed(llm_request.contents):
                if content.role == "user" and content.parts:
                    user_message = content.parts[0].text or ""
                    break

        if not user_message:
            return None

        context = await grounding.retrieve(user_message)
        if context:
            base = llm_request.config.system_instruction or ""
            llm_request.config.system_instruction = (
                f"{base}\n\n## Policy Context (from RAG retrieval)\n{context}"
            )
        return None

    return Agent(
        name="counter_merchant",
        model=settings.model_name,
        instruction=MERCHANT_SYSTEM_PROMPT,
        tools=[search_products, get_product_details, check_inventory],
        before_model_callback=grounding_callback,
    )
