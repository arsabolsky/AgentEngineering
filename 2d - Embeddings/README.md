# 2d Embeddings

A Python project using Sentence Transformers and Google's EmbeddingGemma model.

Canvas names the lecture **2d - Embeddings** and has a 2d homework-hours entry;
there is no separate 2d Homework Instructions assignment listed at present.

## Setup

Install the project dependencies and run the example:

```sh
uv sync
uv run 2d-embeddings
```

The first run downloads `google/embeddinggemma-300m`. Hugging Face may require
you to sign in and accept the model terms first:

```sh
uv run hf auth login
```

## Project layout

```text
.
├── pyproject.toml
├── uv.lock
├── src/
│   └── _2d_embeddings/
│       ├── __init__.py
│       └── __main__.py
└── README.md
```

In VS Code, open this folder and choose **Run 2d embeddings** from
Run and Debug.

## Optional Unsloth mode

Unsloth supports EmbeddingGemma through `FastSentenceTransformer`, with its
optimized training path intended for compatible GPU environments. The regular
Sentence Transformers mode is the default and works as the local Python path.
On a supported GPU environment where Unsloth is installed, run:

```sh
uv run 2d-embeddings --unsloth
```

Unsloth's Python core does not currently list Apple Silicon as a supported
training platform. See the [Unsloth embedding guide](https://unsloth.ai/docs/basics/embedding-finetuning)
and [requirements](https://unsloth.ai/docs/get-started/fine-tuning-for-beginners/unsloth-requirements).
