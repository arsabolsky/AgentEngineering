"""A small Unsloth inference check for EmbeddingGemma."""

MODEL_ID = "google/embeddinggemma-2"


def main():
    # Install Unsloth in a supported GPU environment before running this script.
    try:
        from unsloth import FastSentenceTransformer
    except ImportError as error:
        raise SystemExit(
            "Unsloth is optional. Install it in a supported GPU environment first."
        ) from error

    try:
        model = FastSentenceTransformer.from_pretrained(
            MODEL_ID,
            for_inference=True,
        )
    except NotImplementedError as error:
        raise SystemExit(
            "FastSentenceTransformer is not available on this Unsloth backend. "
            "On Apple Silicon, use the basic Sentence Transformers example."
        ) from error

    query = "How do I take care of a houseplant?"
    documents = [
        "Houseplants need the right amount of light and water.",
        "A bicycle works best when its tires are inflated.",
        "Check the soil before watering a plant.",
    ]

    query_embedding = model.encode_query(query)
    document_embeddings = model.encode_document(documents)
    scores = model.similarity(query_embedding, document_embeddings)[0]

    print(f"Query: {query}\n")
    for score, document in sorted(
        zip(scores.tolist(), documents), reverse=True
    ):
        print(f"{score:.3f}  {document}")


if __name__ == "__main__":
    main()
