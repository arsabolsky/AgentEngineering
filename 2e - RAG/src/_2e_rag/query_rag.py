"""Ask questions and see the closest passages in Chroma."""

from _2e_rag.rag import (
    format_results,
    get_collection,
    load_embedding_model,
    load_source_metadata,
    search_rag,
)


def main():
    collection = get_collection()
    model = load_embedding_model()
    source_metadata = load_source_metadata()

    print("Search the talks and scriptures. Type 'quit' to stop.")
    while True:
        try:
            question = input("\nQuestion: ").strip()
        except EOFError:
            break

        if question.lower() in {"quit", "exit"}:
            break
        if not question:
            continue

        results = search_rag(question, model, collection)
        print("\nClosest passages:")
        print(format_results(results, source_metadata))


if __name__ == "__main__":
    main()
