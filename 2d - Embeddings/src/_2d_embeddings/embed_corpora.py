"""Create EmbeddingGemma vectors for the local JSONL corpora."""

import json
from pathlib import Path

import numpy as np
from sentence_transformers import SentenceTransformer


PROJECT_FOLDER = Path(__file__).resolve().parents[2]
MODEL_ID = "google/embeddinggemma-2"
# Smaller batches use less shared memory on Apple Silicon.
BATCH_SIZE = 8
CHUNK_SIZE_WORDS = 300
CHUNK_OVERLAP_WORDS = 30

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


def split_into_chunks(text):
    """Split long text into small word groups with a little overlap."""
    words = text.split()
    chunks = []
    step = CHUNK_SIZE_WORDS - CHUNK_OVERLAP_WORDS

    for start in range(0, len(words), step):
        chunk_words = words[start : start + CHUNK_SIZE_WORDS]
        chunks.append(" ".join(chunk_words))

    return chunks or [text]


def main():
    model = SentenceTransformer(MODEL_ID)
    output_folder = PROJECT_FOLDER / "embeddings"
    output_folder.mkdir(exist_ok=True)

    for dataset_name, file_path in DATASETS.items():
        print(f"Reading {file_path.name}...")
        records = load_records(file_path)

        chunk_ids = []
        source_ids = []
        chunk_texts = []

        for record in records:
            chunks = split_into_chunks(record["text"])
            for chunk_number, chunk_text in enumerate(chunks, start=1):
                chunk_ids.append(f"{record['id']}:chunk-{chunk_number}")
                source_ids.append(record["id"])
                chunk_texts.append(chunk_text)

        print(f"Embedding {len(chunk_texts):,} text chunks...")
        vectors = model.encode_document(
            chunk_texts,
            batch_size=BATCH_SIZE,
            show_progress_bar=True,
            convert_to_numpy=True,
        )

        output_file = output_folder / f"{dataset_name}_embeddings.npz"
        np.savez_compressed(
            output_file,
            ids=np.array(chunk_ids),
            source_ids=np.array(source_ids),
            texts=np.array(chunk_texts),
            embeddings=vectors,
        )
        print(f"Saved vectors to {output_file}")


if __name__ == "__main__":
    main()
