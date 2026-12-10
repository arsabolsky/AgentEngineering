# 2d Embeddings

A Python project using Sentence Transformers and Google's EmbeddingGemma 2 model.

Canvas names the lecture **2d - Embeddings** and has a 2d homework-hours entry;
there is no separate 2d Homework Instructions assignment listed at present.

## Setup

Install the project dependencies and run the example:

```sh
uv sync
uv run 2d-embeddings
```

The first run downloads `google/embeddinggemma-2` from Hugging Face. The model
card lists it under the Apache 2.0 license.

## Examples

The basic standalone example uses Sentence Transformers directly:

```sh
uv run python embeddinggemma_basic.py
```

In VS Code, open **Run and Debug** and select **Debug basic EmbeddingGemma 2**.

## Project layout

```text
.
├── pyproject.toml
├── uv.lock
├── embeddinggemma_basic.py
├── embeddinggemma_unsloth_test.py
├── .vscode/
│   └── launch.json
├── src/
│   └── _2d_embeddings/
│       ├── __init__.py
│       └── __main__.py
└── README.md
```

In VS Code, open this folder and choose **Run 2d embeddings** from Run and
Debug to run the package version. The basic standalone script has its own
debug configuration too.

## Optional Unsloth mode

Unsloth supports EmbeddingGemma through `FastSentenceTransformer`, with its
optimized training path intended for compatible GPU environments. The regular
Sentence Transformers mode is the default and works as the local Python path.
On a supported GPU environment where Unsloth is installed, run the package with:

```sh
uv run 2d-embeddings --unsloth
```

To debug the standalone Unsloth check in VS Code, choose
**Debug Unsloth EmbeddingGemma 2 test**. Or run it from the terminal:

```sh
uv run python embeddinggemma_unsloth_test.py
```

The Unsloth guide currently documents EmbeddingGemma 300M rather than
EmbeddingGemma 2, so this launch is experimental and may not work with the
current Unsloth version. It also requires Unsloth installed in this environment.

Unsloth's Python core does not currently list Apple Silicon as a supported
training platform. See the [Unsloth embedding guide](https://unsloth.ai/docs/basics/embedding-finetuning)
and [requirements](https://unsloth.ai/docs/get-started/fine-tuning-for-beginners/unsloth-requirements).
