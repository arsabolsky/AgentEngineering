"""Example: one-shot completion, then a streaming multi-turn chat.

    uv run main.py "Explain recursion in one sentence"
    uv run main.py --chat
"""

import argparse

from llm import EXTRA, MODE, MODEL, client


def one_shot(prompt: str) -> None:
    response = client.responses.create(model=MODEL, input=prompt, **EXTRA)
    print(response.output_text)
    if response.usage:
        print(f"\n[{MODE}:{MODEL}] in={response.usage.input_tokens} out={response.usage.output_tokens}")


def chat() -> None:
    history = [{"role": "system", "content": "You are a concise, friendly assistant."}]
    print(f"Chatting with {MODEL} ({MODE}). Ctrl-D or 'quit' to exit.")
    while True:
        try:
            user = input("\nyou> ").strip()
        except EOFError:
            break
        if user in {"quit", "exit"}:
            break
        history.append({"role": "user", "content": user})

        print("bot> ", end="", flush=True)
        reply = ""
        stream = client.responses.create(model=MODEL, input=history, stream=True, **EXTRA)
        for event in stream:
            if event.type == "response.output_text.delta":
                print(event.delta, end="", flush=True)
                reply += event.delta
        print()
        history.append({"role": "assistant", "content": reply})


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("prompt", nargs="?", default="Give me one fun fact about airplanes.")
    parser.add_argument("--chat", action="store_true")
    args = parser.parse_args()
    chat() if args.chat else one_shot(args.prompt)
