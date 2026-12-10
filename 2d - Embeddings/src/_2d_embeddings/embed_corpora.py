"""Create EmbeddingGemma vectors for the local JSONL corpora."""

import json
from pathlib import Path

import numpy as np
from sentence_transformers import SentenceTransformer


PROJECT_FOLDER = Path(__file__).resolve().parents[2]
MODEL_ID = "google/embeddinggemma-2"
BATCH_SIZE = 32

DATASETS = {
    "general_conference": PROJECT_FOLDER / "corpora/general-conference/talks.jsonl",
    "standard_works": PROJECT_FOLDER / "corpora/standard-works/verses.jsonl",
}


def load_records(file_path):
    """Read a JSONL file and return its records as Python dictionaries."""
    records = []

    with file_path.open("r", encoding="utf-8") as file:
        for line in file:
            records.append(json.loads(line))

    return records


def main():
    model = SentenceTransformer(MODEL_ID)
    output_folder = PROJECT_FOLDER / "embeddings"
    output_folder.mkdir(exist_ok=True)

    for dataset_name, file_path in DATASETS.items():
        print(f"Reading {file_path.name}...")
        records = load_records(file_path)

        ids = [record["id"] for record in records]
        texts = [record["text"] for record in records]

        print(f"Embedding {len(texts):,} records...")
        vectors = model.encode_document(
            texts,
            batch_size=BATCH_SIZE,
            show_progress_bar=True,
            convert_to_numpy=True,
        )

        output_file = output_folder / f"{dataset_name}_embeddings.npz"
        np.savez_compressed(output_file, ids=np.array(ids), embeddings=vectors)
        print(f"Saved vectors to {output_file}")


if __name__ == "__main__":
    main()
