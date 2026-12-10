# 2e - RAG

Python project for the **2e - RAG** lecture in CS 301R Agent Engineering.
The lecture examples are in the [Canvas class materials](unit2-harness-lecture2e-rag-class_material.zip).

## Run the project

```sh
uv sync
uv run 2e-rag
```

## Import the 2d embeddings into Chroma

The completed `.npz` files from `2d - Embeddings` are in this project's ignored
`embeddings/` folder. Start the Chroma Docker container and import the vectors:

```sh
docker compose up -d
uv sync
uv run 2e-rag-import-chroma
```

Chroma runs in the background in Docker and stores its data in a Docker-managed
volume. This project uses Chroma's lightweight HTTP client. The importer reads
the `.npz` files from `embeddings/` and upserts records in batches of 500. To
stop the container, run `docker compose stop`.

## Try searching the RAG

Run the search script to ask questions and see the closest saved passages:

```sh
uv run 2e-rag-query
```

Run the chat script to ask OpenAI questions with those passages as context:

```sh
uv run 2e-rag-chat
```

Set `OPENAI_API_KEY` in your shell or add it to a local `.env` file in this
folder. The chat uses `gpt-6-luna` by default; set `OPENAI_MODEL` to try a
different model. Both scripts use `google/embeddinggemma-2` to turn your
question into a search vector, so the first run may download that model.
Results show the retrieved quote with a readable citation: talk title, speaker,
conference, and link, or a scripture reference and edition. Chat answers use
the same numbered sources for citations.
