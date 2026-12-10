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
│   ├── demo_examples.jsonl
│   └── README.md
├── pyproject.toml
├── uv.lock
├── .vscode/
│   └── launch.json
├── src/
│   └── _2d_embeddings/
│       ├── __init__.py
│       ├── __main__.py
│       ├── embed_corpora.py
│       └── search_corpora.py
└── README.md
```

In VS Code, open this folder and choose **Run 2d embeddings** from Run and
Debug to run the EmbeddingGemma example.

The small 13-record demo dataset is in `corpora/demo_examples.jsonl`. The full
General Conference and Standard Works datasets, along with their generated
vectors, are in `../2e - RAG/` so this project can stay focused on small
experiments.

## Embed the corpora

The full corpora have already been embedded. If you need to regenerate them,
run:

```sh
uv run 2d-embeddings-corpora
```

It reads the source JSONL files from `../2e - RAG/corpora/` and saves the
compressed `.npz` files in `../2e - RAG/embeddings/`. It splits long text into
300-word chunks with a 30-word overlap. Checkpoints let the job resume if it is
interrupted. In VS Code, choose **Embed local corpora** from Run and Debug.

## Experiment and search

Run the experiment tool:

```sh
uv run 2d-search-corpora
```

Choose from four activities:

1. Search the 13-record demo dataset.
2. Search the full General Conference talks, Standard Works, or both; the data
   and vectors are stored in 2e.
3. Compare two texts, such as a phrase and paraphrase or related and unrelated
   sentences.
4. Compare a query against one passage split into 50-word, 300-word, and
   whole-passage chunks.

Use **Search local corpora** in VS Code Run and Debug to start the tool. Wait
for the embedding job to finish before using it, so the two model runs do not
compete for Mac memory.
