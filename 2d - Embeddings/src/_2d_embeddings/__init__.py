"""EmbeddingGemma retrieval example for the embeddings homework."""

import argparse

from sentence_transformers import SentenceTransformer


MODEL_ID = "google/embeddinggemma-300m"


def load_model(use_unsloth: bool = False):
    if use_unsloth:
        try:
            from unsloth import FastSentenceTransformer
        except ImportError as exc:
            raise SystemExit(
                "Unsloth is optional. Install it in a supported GPU environment "
                "before using --unsloth."
            ) from exc

        return FastSentenceTransformer.from_pretrained(MODEL_ID, for_inference=True)

    return SentenceTransformer(MODEL_ID)


def main() -> None:
    parser = argparse.ArgumentParser(description="EmbeddingGemma retrieval example")
    parser.add_argument(
        "--unsloth",
        action="store_true",
        help="Use Unsloth FastSentenceTransformer on a supported GPU environment",
    )
    args = parser.parse_args()

    model = load_model(use_unsloth=args.unsloth)

    query = "How can I keep houseplants healthy?"
    documents = [
        "Most houseplants do best with suitable light, well-draining soil, and careful watering.",
        "A bicycle needs properly inflated tires and a lubricated chain.",
        "Water a plant when its soil and species-specific needs indicate it is time.",
    ]

    query_embedding = model.encode_query(query)
    document_embeddings = model.encode_document(documents)
    scores = model.similarity(query_embedding, document_embeddings)[0]

    ranked_documents = sorted(
        zip(scores.tolist(), documents),
        key=lambda item: item[0],
        reverse=True,
    )

    print(f"Query: {query}\n")
    for score, document in ranked_documents:
        print(f"{score:.3f}  {document}")
