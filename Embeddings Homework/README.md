# Embeddings Homework

A Python project using Sentence Transformers and Google's EmbeddingGemma model.

## Setup

Install the project dependencies and run the example:

```sh
uv sync
uv run embeddings-homework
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
│   └── embeddings_homework/
│       ├── __init__.py
│       └── __main__.py
└── README.md
```

In VS Code, open this folder and choose **Run embeddings homework** from
Run and Debug.

## Optional Unsloth mode

Unsloth supports EmbeddingGemma through `FastSentenceTransformer`, with its
optimized training path intended for compatible GPU environments. The regular
Sentence Transformers mode is the default and works as the local Python path.
On a supported GPU environment where Unsloth is installed, run:

```sh
uv run embeddings-homework --unsloth
```

Unsloth's Python core does not currently list Apple Silicon as a supported
training platform. See the [Unsloth embedding guide](https://unsloth.ai/docs/basics/embedding-finetuning)
and [requirements](https://unsloth.ai/docs/get-started/fine-tuning-for-beginners/unsloth-requirements).
