# 1b Prompt Engineering

This project uses a `src/` layout for its Python package and compares model responses using the OpenAI Responses API.

```text
.
├── pyproject.toml
├── uv.lock
├── src/
│   └── _1b_prompt_engineering/
│       ├── __init__.py
│       ├── __main__.py
│       └── usage.py
└── README.md
```

Run the program with:

```sh
uv run 1b-prompt-engineering
```

To send the newest BYU Speeches transcript to a model, run:

```sh
uv run byu-speech
```

The program asks for a prompt filename from the prompts folder. If the newest
speech does not have a transcript yet, it prints the BYU Speeches link instead.
