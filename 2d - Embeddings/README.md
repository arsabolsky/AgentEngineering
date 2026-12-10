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

## Examples

The basic example uses Sentence Transformers directly:

```sh
PYTHONPATH=src uv run 2d-embeddings-basic
```

In VS Code, open **Run and Debug** and select **Debug basic EmbeddingGemma 2**.

## Project layout

```text
.
├── pyproject.toml
├── uv.lock
├── .vscode/
│   └── launch.json
├── src/
│   └── _2d_embeddings/
│       ├── __init__.py
│       ├── __main__.py
│       ├── embeddinggemma_basic.py
│       └── embeddinggemma_unsloth_test.py
└── README.md
```

In VS Code, open this folder and choose **Run 2d embeddings** from Run and
Debug to run the package version. The basic example also has a separate
debug configuration.

## Optional Unsloth mode

Unsloth supports EmbeddingGemma through `FastSentenceTransformer`, with its
optimized training path intended for compatible GPU environments. The regular
Sentence Transformers mode is the default and works as the local Python path.
On a supported GPU environment where Unsloth is installed, run the package with:

```sh
uv run 2d-embeddings --unsloth
```

To run the Unsloth check with uv, use:

```sh
PYTHONPATH=src uv run 2d-embeddings-unsloth-test
```

To install Unsloth into this project's virtual environment on a supported GPU
system, use the platform-specific Unsloth installation instructions. Then run
the command above or choose **Debug Unsloth EmbeddingGemma 2 test** in VS Code.

The Unsloth guide currently documents EmbeddingGemma 300M rather than
EmbeddingGemma 2, so this launch is experimental. The Unsloth CLI/Studio and
this Python example use separate environments: this example needs the Python
`unsloth` package in the project's uv environment. The current Apple Silicon
MLX backend does not support `FastSentenceTransformer`; use the basic example
on a Mac. See the [Unsloth embedding guide](https://unsloth.ai/docs/basics/embedding-finetuning)
and [requirements](https://unsloth.ai/docs/get-started/fine-tuning-for-beginners/unsloth-requirements).
