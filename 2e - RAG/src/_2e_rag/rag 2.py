"""Small helpers used by the RAG examples."""

from pathlib import Path

import chromadb


MODEL_ID = "google/embeddinggemma-2"
COLLECTION_NAME = "embeddinggemma_corpora"
PROJECT_FOLDER = Path(__file__).resolve().parents[2]


def load_embedding_model():
    """Load the same model that created the saved passage embeddings."""
    from sentence_transformers import SentenceTransformer

    print(f"Loading {MODEL_ID}...")
    return SentenceTransformer(MODEL_ID)


def get_collection():
    """Connect to the Chroma database running in Docker."""
    client = chromadb.HttpClient(host="127.0.0.1", port=8000)

    try:
        client.heartbeat()
    except Exception as error:
        raise SystemExit(
            "Chroma is not running. Open a terminal in 2e - RAG and run: "
            "docker compose up -d"
        ) from error

    try:
        return client.get_collection(COLLECTION_NAME)
    except Exception as error:
        raise SystemExit(
            "The Chroma collection is missing. Run: uv run 2e-rag-import-chroma"
        ) from error


def search_rag(query, model, collection, result_count=5):
    """Turn a question into a vector and search for similar passages."""
    query_vector = model.encode_query(query, convert_to_numpy=True)[0]

    return collection.query(
        query_embeddings=[query_vector.tolist()],
        n_results=result_count,
        include=["documents", "metadatas", "distances"],
    )


def format_results(results):
    """Make Chroma results easy to read or give to a chat model."""
    if not results["ids"] or not results["ids"][0]:
        return "No matching passages found."

    passages = []
    for index, (document, metadata, distance) in enumerate(
        zip(
            results["documents"][0],
            results["metadatas"][0],
            results["distances"][0],
        ),
        start=1,
    ):
        source = metadata.get("source_id", "unknown source")
        dataset = metadata.get("dataset", "unknown dataset")
        passages.append(
            f"[{index}] {dataset} | source: {source} | distance: {distance:.3f}\n"
            f"{document}"
        )

    return "\n\n".join(passages)
