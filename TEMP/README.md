# airplane-lab

OpenAI-SDK experiments that run fully offline via Ollama, and switch to real OpenAI with one env var.

```bash
uv run main.py "Explain recursion in one sentence"   # one-shot
uv run main.py --chat                                 # streaming multi-turn chat
```

## Modes (`.env`)
| var | default | notes |
|---|---|---|
| `LLM_MODE` | `local` | `local` = Ollama, `openai` = api.openai.com |
| `LOCAL_MODEL` | `qwen3.5:9b` | also: `qwen3.5:0.8b` (fast), `gemma4:e4b` |
| `LOCAL_REASONING` | `none` | `low/medium/high` turns on thinking (slow: minutes on a laptop) |

In your own scripts: `from llm import client, MODEL, EXTRA` then
`client.responses.create(model=MODEL, input=..., **EXTRA)`. Class code written for OpenAI works by swapping the `OpenAI()` line for this import.

## Before takeoff
- `ollama serve` is running (or the Ollama app is open) and `ollama list` shows your models.
- `uv run --offline main.py` works with Wi-Fi off.
- iCloud: right-click this folder → **Keep Downloaded** so `.venv` and files aren't evicted.
