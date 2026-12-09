"""Starter interactive chat loop for the 1c Chat project.

Run with:
    uv run python -m _1c_chat.template prompts/template_persona.md
"""

import argparse
import sys
from pathlib import Path
from time import time

from dotenv import load_dotenv
from openai import OpenAI as Client

from .usage import print_usage


def chat(model: str, reasoning: str, prompt: str) -> None:
    """Chat with a model using a prompt as the system message."""
    client = Client()
    usages = []
    history = [{"role": "system", "content": prompt}]

    try:
        while True:
            try:
                user_message = input("USER: ")
            except EOFError:
                break

            if not user_message.strip():
                break

            history.append({"role": "user", "content": user_message})
            request = {"model": model, "input": history}
            if reasoning != "none":
                request["reasoning"] = {"effort": reasoning}

            started_at = time()
            response = client.responses.create(**request)
            print(f"ASSISTANT: {response.output_text}")
            usages.append((model, response.usage))
            history.extend(response.output)
            print(f"{time() - started_at:.2f} seconds elapsed", file=sys.stderr)
    finally:
        print_usage(usages)


def main() -> None:
    load_dotenv()

    parser = argparse.ArgumentParser(description="Interactive model chat")
    parser.add_argument("prompt_file", type=Path, help="Path to a system prompt file")
    parser.add_argument("--model", default="gpt-5.6-luna")
    parser.add_argument(
        "--reasoning",
        choices=("none", "low", "medium", "high"),
        default="none",
    )
    args = parser.parse_args()

    prompt = args.prompt_file.read_text(encoding="utf-8")
    chat(args.model, args.reasoning, prompt)


if __name__ == "__main__":
    main()
