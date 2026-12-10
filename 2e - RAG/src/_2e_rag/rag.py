"""Small helpers used by the RAG examples."""

import json
from pathlib import Path

import chromadb


MODEL_ID = "google/embeddinggemma-2"
COLLECTION_NAME = "embeddinggemma_corpora"
PROJECT_FOLDER = Path(__file__).resolve().parents[2]
SOURCE_FILES = {
    "general_conference": PROJECT_FOLDER / "corpora/general-conference/talks.jsonl",
    "standard_works": PROJECT_FOLDER / "corpora/standard-works/verses.jsonl",
}


def load_source_metadata():
    """Read the talk and scripture details used to label search results."""
    source_metadata = {}

    for dataset, file_path in SOURCE_FILES.items():
        if not file_path.exists():
            raise FileNotFoundError(f"Can't find the source file: {file_path}")

        with file_path.open(encoding="utf-8") as file:
            for line in file:
                record = json.loads(line)
                source_metadata[(dataset, record["id"])] = record.get("metadata", {})

    return source_metadata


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
    query_vector = model.encode_query(query, convert_to_numpy=True)

    return collection.query(
        query_embeddings=[query_vector.tolist()],
        n_results=result_count,
        include=["documents", "metadatas", "distances"],
    )


def format_results(results, source_metadata):
    """Show each matching quote with its talk or scripture reference."""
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
        details = source_metadata.get((dataset, source), {})

        if dataset == "general_conference":
            title = details.get("title", "General Conference talk")
            speaker = details.get("speaker", "")
            conference = details.get("conference", "")
            citation = f'"{title}"'
            if speaker:
                citation += f" — {speaker}"
            if conference:
                citation += f" ({conference})"
            url = details.get("url", "")
        else:
            citation = details.get("reference", source)
            work = details.get("work", "")
            edition = details.get("edition", "")
            extra = ", ".join(value for value in (work, edition) if value)
            if extra:
                citation += f" ({extra})"
            url = ""

        quote = "\n".join(f"> {line}" for line in document.splitlines())
        passage = [
            f"[{index}] {citation}",
            f"Distance: {distance:.3f}",
            "Quote:",
            quote,
        ]
        if url:
            passage.append(f"Source: {url}")

        passages.append("\n".join(passage))

    return "\n\n".join(passages)
