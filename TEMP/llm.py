"""Shared client factory: same OpenAI SDK code works online (OpenAI) or offline (Ollama).

Set LLM_MODE in .env or the shell:
    LLM_MODE=local   -> Ollama at http://localhost:11434/v1 (no internet needed)
    LLM_MODE=openai  -> api.openai.com (needs OPENAI_API_KEY + internet)
"""

import os

from dotenv import load_dotenv
from openai import OpenAI

load_dotenv()

MODE = os.getenv("LLM_MODE", "local")

if MODE == "local":
    client = OpenAI(
        base_url=os.getenv("OLLAMA_BASE_URL", "http://localhost:11434/v1"),
        api_key="ollama",  # required by the SDK, ignored by Ollama
    )
    MODEL = os.getenv("LOCAL_MODEL", "qwen3.5:9b")
    # Qwen/Gemma "think" for thousands of tokens by default -> minutes per reply on a laptop.
    # Default to "none"; set LOCAL_REASONING=low|medium|high to experiment with reasoning.
    EXTRA = {"reasoning": {"effort": os.getenv("LOCAL_REASONING", "none")}}
else:
    client = OpenAI()  # reads OPENAI_API_KEY
    MODEL = os.getenv("OPENAI_MODEL", "gpt-5.6-luna")
    EXTRA = {}

# Use as: client.responses.create(model=MODEL, input=..., **EXTRA)
