"""Create EmbeddingGemma vectors for the local JSONL corpora."""

import json
import os
import shutil
from pathlib import Path

import numpy as np
import torch
from sentence_transformers import SentenceTransformer


PROJECT_FOLDER = Path(__file__).resolve().parents[2]
RAG_FOLDER = PROJECT_FOLDER.parent / "2e - RAG"
MODEL_ID = "google/embeddinggemma-2"
# Override these with EMBEDDING_DEVICE and EMBEDDING_BATCH_SIZE when needed.
DEVICE = os.environ.get("EMBEDDING_DEVICE", "cpu")
BATCH_SIZE = int(os.environ.get("EMBEDDING_BATCH_SIZE", "4"))
CPU_THREADS = 2
CHUNKS_PER_CHECKPOINT = 256
CHUNK_SIZE_WORDS = 300
CHUNK_OVERLAP_WORDS = 30

DATASETS = {
    "general_conference": RAG_FOLDER / "corpora/general-conference/talks.jsonl",
    "standard_works": RAG_FOLDER / "corpora/standard-works/verses.jsonl",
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


def load_model():
    """Load EmbeddingGemma on the selected device."""
    torch.set_num_threads(CPU_THREADS)
    print(f"Loading {MODEL_ID} on {DEVICE} with batch size {BATCH_SIZE}...")
    return SentenceTransformer(MODEL_ID, device=DEVICE)


def save_checkpoint(file_path, ids, source_ids, texts, vectors):
    """Write one completed group so a later run can resume from it."""
    temporary_path = file_path.with_name(file_path.stem + ".tmp.npz")
    np.savez_compressed(
        temporary_path,
        ids=np.array(ids),
        source_ids=np.array(source_ids),
        texts=np.array(texts),
        embeddings=vectors,
    )
    temporary_path.replace(file_path)


def embed_dataset(dataset_name, chunk_ids, source_ids, chunk_texts, model, output_folder):
    """Embed one dataset and keep completed checkpoint files until it finishes."""
    output_file = output_folder / f"{dataset_name}_embeddings.npz"
    if output_file.exists():
        print(f"Embeddings already exist at {output_file}; skipping.")
        return

    checkpoint_folder = output_folder / "checkpoints" / dataset_name
    checkpoint_folder.mkdir(parents=True, exist_ok=True)

    checkpoint_count = (len(chunk_texts) + CHUNKS_PER_CHECKPOINT - 1) // CHUNKS_PER_CHECKPOINT
    for part_number, start in enumerate(
        range(0, len(chunk_texts), CHUNKS_PER_CHECKPOINT)
    ):
        checkpoint_file = checkpoint_folder / f"part_{part_number:04d}.npz"
        if checkpoint_file.exists():
            print(f"Checkpoint {part_number + 1}/{checkpoint_count} already saved; skipping.")
            continue

        end = min(start + CHUNKS_PER_CHECKPOINT, len(chunk_texts))
        print(f"Embedding checkpoint {part_number + 1}/{checkpoint_count}...")
        vectors = model.encode_document(
            chunk_texts[start:end],
            batch_size=BATCH_SIZE,
            show_progress_bar=True,
            convert_to_numpy=True,
        )
        save_checkpoint(
            checkpoint_file,
            chunk_ids[start:end],
            source_ids[start:end],
            chunk_texts[start:end],
            vectors,
        )

    print(f"Combining saved checkpoints for {dataset_name}...")
    saved_ids = []
    saved_source_ids = []
    saved_texts = []
    saved_vectors = []

    for checkpoint_file in sorted(checkpoint_folder.glob("part_*.npz")):
        with np.load(checkpoint_file, allow_pickle=False) as saved:
            saved_ids.append(saved["ids"])
            saved_source_ids.append(saved["source_ids"])
            saved_texts.append(saved["texts"])
            saved_vectors.append(saved["embeddings"])

    temporary_output = output_file.with_name(output_file.stem + ".tmp.npz")
    np.savez_compressed(
        temporary_output,
        ids=np.concatenate(saved_ids),
        source_ids=np.concatenate(saved_source_ids),
        texts=np.concatenate(saved_texts),
        embeddings=np.concatenate(saved_vectors),
    )
    temporary_output.replace(output_file)

    with np.load(output_file, allow_pickle=False) as saved:
        saved_count = len(saved["ids"])
        if saved_count != len(chunk_texts):
            raise ValueError(
                f"Expected {len(chunk_texts):,} vectors but saved {saved_count:,}. "
                "Checkpoint files were kept so you can inspect or resume the run."
            )
        print(f"Saved {saved_count:,} vectors to {output_file}")

    shutil.rmtree(checkpoint_folder)


def main():
    model = load_model()
    output_folder = RAG_FOLDER / "embeddings"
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
        embed_dataset(
            dataset_name,
            chunk_ids,
            source_ids,
            chunk_texts,
            model,
            output_folder,
        )


if __name__ == "__main__":
    main()
