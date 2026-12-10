"""Search the saved EmbeddingGemma vectors from the terminal."""

import json
from pathlib import Path

import numpy as np
from sentence_transformers import SentenceTransformer


PROJECT_FOLDER = Path(__file__).resolve().parents[2]
RAG_FOLDER = PROJECT_FOLDER.parent / "2e - RAG"
RAG_EMBEDDINGS_FOLDER = RAG_FOLDER / "embeddings"
MODEL_ID = "google/embeddinggemma-2"
RESULT_COUNT = 5
DEMO_FILE = PROJECT_FOLDER / "corpora/demo_examples.jsonl"

DATASETS = {
    "general_conference": {
        "name": "General Conference",
        "vectors": RAG_EMBEDDINGS_FOLDER / "general_conference_embeddings.npz",
        "records": RAG_FOLDER / "corpora/general-conference/talks.jsonl",
    },
    "standard_works": {
        "name": "Standard Works",
        "vectors": RAG_EMBEDDINGS_FOLDER / "standard_works_embeddings.npz",
        "records": RAG_FOLDER / "corpora/standard-works/verses.jsonl",
    },
}


def load_dataset(dataset_key):
    """Load vectors and source references for one dataset."""
    dataset = DATASETS[dataset_key]

    with np.load(dataset["vectors"], allow_pickle=False) as saved:
        vectors = saved["embeddings"]
        ids = saved["ids"]
        source_ids = saved["source_ids"]
        texts = saved["texts"]

    metadata_by_id = {}
    with dataset["records"].open("r", encoding="utf-8") as file:
        for line in file:
            record = json.loads(line)
            metadata_by_id[record["id"]] = record["metadata"]

    return {
        "name": dataset["name"],
        "vectors": vectors,
        "ids": ids,
        "source_ids": source_ids,
        "texts": texts,
        "metadata": metadata_by_id,
    }


def load_demo_dataset(model):
    """Embed the small example file for quick experiments."""
    records = []
    with DEMO_FILE.open("r", encoding="utf-8") as file:
        for line in file:
            records.append(json.loads(line))

    ids = np.array([record["id"] for record in records])
    texts = np.array([record["text"] for record in records])
    vectors = model.encode_document(texts.tolist(), convert_to_numpy=True)
    metadata = {record["id"]: record["metadata"] for record in records}

    return {
        "name": "Small demo dataset",
        "vectors": vectors,
        "ids": ids,
        "source_ids": ids,
        "texts": texts,
        "metadata": metadata,
    }


def search(query, model, datasets):
    """Print the five chunks with the highest cosine similarity."""
    query_vector = np.asarray(
        model.encode_query(query, convert_to_numpy=True)
    ).reshape(-1)
    query_size = np.linalg.norm(query_vector)
    matches = []

    for dataset in datasets:
        vectors = dataset["vectors"]
        sizes = np.linalg.norm(vectors, axis=1)
        scores = vectors @ query_vector / (sizes * query_size + 1e-10)

        for index, score in enumerate(scores):
            matches.append((score, dataset, index))

    matches.sort(key=lambda match: match[0], reverse=True)

    for place, (score, dataset, index) in enumerate(matches[:RESULT_COUNT], start=1):
        source_id = str(dataset["source_ids"][index])
        metadata = dataset["metadata"].get(source_id, {})
        reference = metadata.get("reference", "")

        if dataset["name"] == "General Conference":
            speaker = metadata.get("speaker", "")
            title = metadata.get("title", "")
            reference = f"{speaker} — {title}"

        print(f"\n{place}. {dataset['name']} | score {score:.3f}")
        if reference:
            print(reference)
        print(dataset["texts"][index])


def compare_texts(model):
    """Compare two phrases, sentences, or code snippets."""
    while True:
        first_text = input("\nFirst text (or q to quit): ").strip()
        if first_text.lower() == "q":
            break

        second_text = input("Second text: ").strip()
        if not second_text:
            continue

        vectors = model.encode(
            [first_text, second_text],
            convert_to_numpy=True,
            normalize_embeddings=True,
        )
        score = float(vectors[0] @ vectors[1])
        print(f"Similarity: {score:.3f}")


def split_text(text, words_per_chunk):
    """Split text into groups of words for a chunk-size experiment."""
    words = text.split()
    return [
        " ".join(words[start : start + words_per_chunk])
        for start in range(0, len(words), words_per_chunk)
    ]


def compare_chunk_sizes(model):
    """Compare a query against the same passage using different chunk sizes."""
    query = input("What are you looking for? ").strip()
    passage = input("Paste a passage on one line: ").strip()
    if not query or not passage:
        print("Enter both a query and a passage.")
        return

    query_vector = np.asarray(
        model.encode_query(query, convert_to_numpy=True)
    ).reshape(-1)
    word_count = len(passage.split())
    chunk_sizes = [size for size in (50, 300) if size < word_count]
    chunk_sizes.append(word_count)

    for chunk_size in chunk_sizes:
        chunks = split_text(passage, chunk_size)
        vectors = model.encode_document(chunks, convert_to_numpy=True)
        scores = vectors @ query_vector
        best_score = float(np.max(scores))

        if chunk_size >= word_count:
            label = "whole passage"
        else:
            label = f"{chunk_size} words"
        print(f"{label}: {len(chunks)} chunk(s), best score {best_score:.3f}")


def main():
    print("1. Search the small demo dataset")
    print("2. Search the full corpora")
    print("3. Compare two texts")
    print("4. Compare chunk sizes")
    mode = input("Choose 1, 2, 3, or 4: ").strip()

    if mode not in {"1", "2", "3", "4"}:
        print("Please choose 1, 2, 3, or 4 next time.")
        return

    datasets = []
    if mode == "2":
        print("Choose what to search: 1. General Conference  2. Standard Works  3. Both")
        choice = input("Enter 1, 2, or 3: ").strip()
        choices = {
            "1": ["general_conference"],
            "2": ["standard_works"],
            "3": ["general_conference", "standard_works"],
        }
        if choice not in choices:
            print("Please choose 1, 2, or 3 next time.")
            return

        dataset_keys = choices[choice]
        missing_files = [
            DATASETS[key]["vectors"]
            for key in dataset_keys
            if not DATASETS[key]["vectors"].exists()
        ]
        if missing_files:
            print("Embedding files are not ready yet. Finish the Embed local corpora job first.")
            return

        datasets = [load_dataset(key) for key in dataset_keys]

    model = SentenceTransformer(MODEL_ID)

    if mode == "1":
        datasets = [load_demo_dataset(model)]
    if mode in {"1", "2"}:
        while True:
            query = input("\nSearch (or type q to quit): ").strip()
            if query.lower() == "q":
                break
            if query:
                search(query, model, datasets)
    elif mode == "3":
        compare_texts(model)
    elif mode == "4":
        compare_chunk_sizes(model)


if __name__ == "__main__":
    main()
