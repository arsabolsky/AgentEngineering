"""Helpers for displaying token usage and estimated API cost."""

import sys

from litellm import cost_per_token, model_cost
from openai.types.responses import ResponseUsage


def _aggregate_usage(usages: list[tuple[str, ResponseUsage]]) -> dict[str, dict[str, int]]:
    totals: dict[str, dict[str, int]] = {}
    for model, usage in usages:
        total = totals.setdefault(
            model,
            {"input": 0, "cached": 0, "output": 0, "reasoning": 0},
        )
        total["input"] += usage.input_tokens
        total["output"] += usage.output_tokens

        input_details = getattr(usage, "input_tokens_details", None)
        output_details = getattr(usage, "output_tokens_details", None)
        if input_details:
            total["cached"] += getattr(input_details, "cached_tokens", 0) or 0
        if output_details:
            total["reasoning"] += getattr(output_details, "reasoning_tokens", 0) or 0
    return totals


def estimate_cost_usd(model: str, usage: ResponseUsage) -> float | None:
    """Estimate the cost from one response's token usage."""
    cached_tokens = getattr(usage.input_tokens_details, "cached_tokens", 0) or 0
    return _calculate_cost_usd(
        model,
        usage.input_tokens,
        usage.output_tokens,
        cached_tokens,
    )


def _calculate_cost_usd(
    model: str, input_tokens: int, output_tokens: int, cached_tokens: int = 0
) -> float | None:
    model_info = model_cost.get(model)
    if not model_info or "input_cost_per_token" not in model_info:
        return None

    try:
        input_cost, output_cost = cost_per_token(
            model=model,
            prompt_tokens=input_tokens,
            completion_tokens=output_tokens,
            cache_read_input_tokens=cached_tokens,
            custom_llm_provider="openai",
        )
        return input_cost + output_cost
    except (KeyError, ValueError):
        return None


def print_usage(usages: list[tuple[str, ResponseUsage]], file=sys.stderr) -> None:
    """Print token counts and estimated costs for one or more responses."""
    print(" Usage ".center(30, "-"), file=file)
    totals = _aggregate_usage(usages)
    known_costs = []
    for model, total in totals.items():
        print(model.center(30, "~"), file=file)
        for key, value in total.items():
            if value:
                print(f"{key.title()} (tokens): {value}", file=file)
        cost = _calculate_cost_usd(
            model, total["input"], total["output"], total["cached"]
        )
        if cost is None:
            print("Cost estimate unavailable for this model.", file=file)
        else:
            known_costs.append(cost)
            print(f"Estimated cost (USD): ${cost:.6f}", file=file)

    if known_costs:
        print("~" * 30, file=file)
        print(f"Known estimated cost total (USD): ${sum(known_costs):.6f}", file=file)
