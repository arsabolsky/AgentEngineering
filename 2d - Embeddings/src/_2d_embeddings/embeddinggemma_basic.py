"""A small EmbeddingGemma example using Sentence Transformers."""

from sentence_transformers import SentenceTransformer


MODEL_ID = "google/embeddinggemma-2"


def main():
    # This model is downloaded the first time the script runs.
    model = SentenceTransformer(MODEL_ID)

    query = "How do I take care of a houseplant?"
    documents = [
        "Houseplants need the right amount of light and water.",
        "A bicycle works best when its tires are inflated.",
        "Check the soil before watering a plant.",
    ]

    # Turn the query and each document into lists of numbers (embeddings).
    query_embedding = model.encode_query(query)
    document_embeddings = model.encode_document(documents)

    # Compare the query with each document. A higher score means a closer match.
    scores = model.similarity(query_embedding, document_embeddings)[0]

    print(f"Query: {query}\n")
    for score, document in sorted(
        zip(scores.tolist(), documents), reverse=True
    ):
        print(f"{score:.3f}  {document}")


if __name__ == "__main__":
    main()
