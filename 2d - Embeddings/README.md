# 2d Embeddings

A Python project using Sentence Transformers and Google's EmbeddingGemma 2 model.

Canvas names the lecture **2d - Embeddings** and has a 2d homework-hours entry;
there is no separate 2d Homework Instructions assignment listed at present.

## Setup

Install the project dependencies and run the example:

```sh
uv sync
PYTHONPATH=src uv run 2d-embeddings
```

The first run downloads `google/embeddinggemma-2` from Hugging Face. The model
card lists it under the Apache 2.0 license.

## Project layout

```text
.
├── corpora/
│   ├── general-conference/talks.jsonl
│   ├── standard-works/verses.jsonl
│   └── README.md
├── embeddings/                 # Generated vectors; ignored by Git
├── pyproject.toml
├── uv.lock
├── .vscode/
│   └── launch.json
├── src/
│   └── _2d_embeddings/
│       ├── __init__.py
│       ├── __main__.py
│       └── embed_corpora.py
└── README.md
```

In VS Code, open this folder and choose **Run 2d embeddings** from Run and
Debug to run the EmbeddingGemma example.

The normalized corpora for chunking and embedding are in `corpora/`. Both
JSONL files share the `id`, `source`, `text`, and `metadata` fields. See
[`corpora/README.md`](corpora/README.md) for record counts, sources, and
attribution details.

## Embed the corpora

Run the script to embed both JSONL files:

```sh
uv run 2d-embeddings-corpora
```

It splits long text into chunks of 300 words with a 30-word overlap. It saves
one compressed `.npz` file per dataset in `embeddings/`. Each file contains a
chunk ID, its source record ID, the chunk text, and its vector. Use the source
record ID to find metadata in the original JSONL files. In VS Code, choose
**Embed local corpora** from Run and Debug.

## Search the corpora

After at least one dataset has finished embedding, run:

```sh
uv run 2d-search-corpora
```

Choose a corpus, type a question, and the tool prints the five closest chunks
with similarity scores and source references. Type `q` to quit. In VS Code,
choose **Search local corpora** from Run and Debug.
