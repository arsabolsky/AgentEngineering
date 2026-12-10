"""Search the saved EmbeddingGemma vectors from the terminal."""

import json
from pathlib import Path

import numpy as np
from sentence_transformers import SentenceTransformer


PROJECT_FOLDER = Path(__file__).resolve().parents[2]
MODEL_ID = "google/embeddinggemma-2"
RESULT_COUNT = 5

DATASETS = {
    "general_conference": {
        "name": "General Conference",
        "vectors": PROJECT_FOLDER / "embeddings/general_conference_embeddings.npz",
        "records": PROJECT_FOLDER / "corpora/general-conference/talks.jsonl",
    },
    "standard_works": {
        "name": "Standard Works",
        "vectors": PROJECT_FOLDER / "embeddings/standard_works_embeddings.npz",
        "records": PROJECT_FOLDER / "corpora/standard-works/verses.jsonl",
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


def search(query, model, datasets):
    """Print the five chunks with the highest cosine similarity."""
    query_vector = model.encode_query(query, convert_to_numpy=True)[0]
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


def main():
    print("Choose what to search:")
    print("1. General Conference")
    print("2. Standard Works")
    print("3. Both")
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
        print("Embedding files are not ready yet. Run the Embed local corpora job first.")
        return

    datasets = [load_dataset(key) for key in dataset_keys]
    model = SentenceTransformer(MODEL_ID)

    while True:
        query = input("\nSearch (or type q to quit): ").strip()
        if query.lower() == "q":
            break
        if query:
            search(query, model, datasets)


if __name__ == "__main__":
    main()
