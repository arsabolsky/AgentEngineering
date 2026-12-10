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
├── pyproject.toml
├── uv.lock
├── .vscode/
│   └── launch.json
├── src/
│   └── _2d_embeddings/
│       ├── __init__.py
│       └── __main__.py
└── README.md
```

In VS Code, open this folder and choose **Run 2d embeddings** from Run and
Debug to run the EmbeddingGemma example.

The normalized corpora for chunking and embedding are in `corpora/`. Both
JSONL files share the `id`, `source`, `text`, and `metadata` fields. See
[`corpora/README.md`](corpora/README.md) for record counts, sources, and
attribution details.
