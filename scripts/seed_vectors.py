#!/usr/bin/env python3
"""One-shot script: embed policy documents and upsert into Pinecone."""

import asyncio
import sys
from pathlib import Path

from counter.config import Settings
from counter.rag.embeddings import EmbeddingService
from counter.rag.vectorstore import create_vector_store


async def seed():
    settings = Settings()

    if not settings.pinecone_api_key:
        print("ERROR: PINECONE_API_KEY not set. Add it to .env or export it.")
        sys.exit(1)

    store = create_vector_store(settings)
    embedder = EmbeddingService(
        model_name=settings.embedding_model,
        project_id=settings.gcp_project_id,
        region=settings.gcp_region,
    )

    policies_dir = settings.data_dir / "policies"
    policy_files = sorted(policies_dir.glob("*.md"))

    if not policy_files:
        print(f"No policy files found in {policies_dir}")
        sys.exit(1)

    print(f"Seeding {len(policy_files)} policy documents...")

    for policy_file in policy_files:
        text = policy_file.read_text()
        doc_id = policy_file.stem
        print(f"  Embedding {policy_file.name} ({len(text)} chars)...", end=" ")

        embedding = await embedder.embed(text)
        await store.upsert(
            id=doc_id,
            embedding=embedding,
            text=text,
            metadata={"source": policy_file.name, "type": "policy"},
        )
        print("done")

    print(f"\nSeeded {len(policy_files)} documents into Pinecone index '{settings.pinecone_index_name}'")


if __name__ == "__main__":
    asyncio.run(seed())
