"""Load the saved vectors into a local Chroma database."""

from pathlib import Path

import chromadb
import numpy as np


PROJECT_FOLDER = Path(__file__).resolve().parents[2]
EMBEDDINGS_FOLDER = PROJECT_FOLDER / "embeddings"
COLLECTION_NAME = "embeddinggemma_corpora"
BATCH_SIZE = 500

DATASETS = ["general_conference", "standard_works"]


def import_dataset(collection, dataset_name):
    """Add one saved embedding file to the Chroma collection."""
    file_path = EMBEDDINGS_FOLDER / f"{dataset_name}_embeddings.npz"

    if not file_path.exists():
        raise FileNotFoundError(
            f"Can't find {file_path}. Run the embedding script first."
        )

    with np.load(file_path, allow_pickle=False) as data:
        ids = data["ids"]
        source_ids = data["source_ids"]
        texts = data["texts"]
        vectors = data["embeddings"]

        for start in range(0, len(ids), BATCH_SIZE):
            end = start + BATCH_SIZE
            metadata = [
                {"dataset": dataset_name, "source_id": str(source_id)}
                for source_id in source_ids[start:end]
            ]

            collection.upsert(
                ids=ids[start:end].tolist(),
                embeddings=vectors[start:end].tolist(),
                documents=texts[start:end].tolist(),
                metadatas=metadata,
            )

            print(f"Added {min(end, len(ids)):,} of {len(ids):,} {dataset_name} chunks")


def main():
    client = chromadb.HttpClient(host="127.0.0.1", port=8000)

    try:
        client.heartbeat()
    except Exception as error:
        raise SystemExit(
            "Chroma is not running. Start it with `docker compose up -d`."
        ) from error

    collection = client.get_or_create_collection(name=COLLECTION_NAME)

    for dataset_name in DATASETS:
        import_dataset(collection, dataset_name)

    print("Finished importing vectors into the Docker Chroma database.")


if __name__ == "__main__":
    main()
