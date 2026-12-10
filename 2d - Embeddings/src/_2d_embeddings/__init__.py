"""EmbeddingGemma retrieval example for the embeddings homework."""

from sentence_transformers import SentenceTransformer


MODEL_ID = "google/embeddinggemma-2"


def load_model():
    return SentenceTransformer(MODEL_ID)


def main() -> None:
    model = load_model()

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
