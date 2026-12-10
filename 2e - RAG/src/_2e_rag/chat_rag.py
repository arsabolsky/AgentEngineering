"""Chat with OpenAI using passages found in Chroma as context."""

import os

from dotenv import load_dotenv
from openai import OpenAI

from _2e_rag.rag import (
    format_results,
    get_collection,
    load_embedding_model,
    load_source_metadata,
    search_rag,
)

# hello world
def hello_world():
    print("Hello, world!")

def main():
    load_dotenv()
    model_name = os.getenv("OPENAI_MODEL", "gpt-6-luna")
    if not os.getenv("OPENAI_API_KEY"):
        raise SystemExit(
            "Set OPENAI_API_KEY in your shell or in a .env file in 2e - RAG."
        )

    client = OpenAI()
    collection = get_collection()
    model = load_embedding_model()
    source_metadata = load_source_metadata()
    history = [
        {
            "role": "system",
            "content": (
                "Answer using the retrieved passages when they are relevant. "
                "Cite passages with bracketed numbers, like [1]. For each new "
                "question, only cite the numbered passages in that message. If "
                "those passages do not answer the question, say so clearly."
            ),
        }
    ]

    print(f"RAG chat using {model_name}. Type 'quit' to stop.")
    while True:
        try:
            question = input("\nYou: ").strip()
        except EOFError:
            break

        if question.lower() in {"quit", "exit"}:
            break
        if not question:
            continue

        results = search_rag(question, model, collection)
        passages = format_results(results, source_metadata)
        history.append(
            {
                "role": "user",
                "content": f"Question: {question}\n\nRetrieved passages:\n{passages}",
            }
        )

        response = client.responses.create(model=model_name, input=history)
        answer = response.output_text
        print(f"\nAssistant: {answer}")
        print("\nRetrieved passages:")
        print(passages)
        history.append({"role": "assistant", "content": answer})


if __name__ == "__main__":
    main()
