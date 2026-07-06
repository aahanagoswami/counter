from pathlib import Path
from typing import Literal

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    counter_mode: Literal["demo", "enterprise"] = "demo"
    model_name: str = "gemini-2.5-flash"
    embedding_model: str = "text-embedding-005"
    vector_store_type: Literal["pinecone", "vertex"] = "pinecone"
    pinecone_api_key: str = ""
    pinecone_index_name: str = "counter-policies"
    gcp_project_id: str = "counter-06292026"
    gcp_region: str = "us-central1"
    data_dir: Path = Path("data")

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8")
