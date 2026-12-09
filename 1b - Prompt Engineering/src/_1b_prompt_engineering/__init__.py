from time import time

from openai import OpenAI as Client
from dotenv import load_dotenv
from .usage import estimate_cost_usd, print_usage
from rich.console import Console
from rich.table import Table

load_dotenv()

REASONING_EFFORT = "low"

OUTPUT_SCHEMA = {
    "type": "object",
    "properties": {
        "response": {"type": "string"},
    },
    "required": ["response"],
    "additionalProperties": False,
}

MODELS = [
    ("gpt-6.1-sol", True),
    ("gpt-6-sol", True),
    ("gpt-6-luna", True),
    ("gpt-5.6-sol", True),
    ("gpt-5.6-terra", True),
    ("gpt-5.6-luna", True),
    ("gpt-5.5", True),
    ("gpt-5.4", True),
    # ("gpt-5.4-mini-2026-03-17", True),
    ("gpt-5.4-mini", True),
    ("gpt-5.4-nano", True),
    # ("gpt-5.2-2025-12-11", True),
    ("gpt-5.1", True),
    # ("gpt-5.1-2025-11-13", True),
    ("gpt-5", True),
    # ("gpt-5-2025-08-07", True),
    ("gpt-5-mini", True),
    # ("gpt-5-mini-2025-08-07", True),
    ("gpt-5-nano", True),
    ("o3", True),
    # ("o3-2025-04-16", True),
    ("gpt-4.1", False),
    ("gpt-4.1-mini", False),
    ("gpt-4o", False),
    ("gpt-4o-mini", False),
    # ("gpt-4o-2024-11-20", False),
    # ("gpt-4o-2024-08-06", False),
    ("chat-latest", False),
]


def run_model_test(client, model, system_prompt, prompt, supports_reasoning):
    request = {
        "model": model,
        "instructions": system_prompt,
        "input": prompt,
        "text": {
            "format": {
                "type": "json_schema",
                "name": "prompt_response",
                "strict": True,
                "schema": OUTPUT_SCHEMA,
            }
        },
    }

    if supports_reasoning:
        request["reasoning"] = {"effort": REASONING_EFFORT}

    return client.responses.create(**request)


def main() -> None:
    prompt_file = input("Prompt file name: ").strip()
    prompt_path = "src/_1b_prompt_engineering/prompts/" + prompt_file
    with open(prompt_path, encoding="utf-8") as file:
        system_prompt = file.read()
    prompt = input("Additional prompt (optional): ").strip()
    client = Client()
    start = time()
    results = []

    # MULTIPLE MODELS
    for model, supports_reasoning in MODELS:
        response = run_model_test(
            client, model, system_prompt, prompt, supports_reasoning
        )
        results.append((model, response))

    # SINGLE MODEL
    # response = run_model_test(client, "gpt-6.1-sol", system_prompt, prompt, True)
    # results.append(("gpt-6.1-sol", response))

    print(f"All responses took {round(time() - start, 2)} seconds.")
    print_usage([(model, response.usage) for model, response in results])

    table = Table(title="Model responses", show_lines=True)
    table.add_column("Model Name", style="cyan")
    table.add_column("Cost", justify="right")
    table.add_column("Response")

    # MULTIPLE MODELS
    for model, response in results:
        cost = estimate_cost_usd(model, response.usage)
        cost_text = f"${cost:.6f}" if cost is not None else "n/a"
        table.add_row(model, cost_text, response.output_text)

    # SINGLE MODEL
    # cost = estimate_cost_usd("gpt-6.1-sol", results[0][1].usage)
    # cost_text = f"${cost:.6f}" if cost is not None else "n/a"
    # table.add_row("gpt-6.1-sol", cost_text, results[0][1].output_text)
    

    Console().print(table)
