"""A file agent with a human-in-the-loop approval step.

Read-only tools run on their own. Anything that changes files or runs a
command stops and asks the human first. Every decision is logged.

Run with:
    uv run approval-agent
"""

import json
import shlex
import subprocess
import sys
from datetime import datetime
from pathlib import Path
from time import time

from dotenv import load_dotenv
from openai import OpenAI as Client

from .usage import print_usage

MODEL = "gpt-6.1-sol"
WORKSPACE = Path("workspace").resolve()
APPROVAL_LOG = Path("approvals.jsonl")

INSTRUCTIONS = f"""You are a file assistant working inside one folder: {WORKSPACE}.
Use the tools to help the user. Paths are relative to that folder.

Some tools need the user's approval. If the user denies an action, do not try
to get around it with a different tool. Say what you would have done, use the
user's reason if they gave one, and ask how they want to continue.
Be honest that you are an AI tool, not a person."""


def tool(name, description, properties):
    return {
        "type": "function",
        "name": name,
        "description": description,
        "parameters": {
            "type": "object",
            "properties": properties,
            "required": list(properties),
            "additionalProperties": False,
        },
        "strict": True,
    }


PATH = {"path": {"type": "string", "description": "Path relative to the workspace"}}

TOOLS = [
    tool("list_files", "List the files in the workspace.", {}),
    tool("read_file", "Read a text file.", PATH),
    tool(
        "write_file",
        "Create or overwrite a text file.",
        PATH | {"content": {"type": "string"}},
    ),
    tool("delete_file", "Delete a file.", PATH),
    tool(
        "run_command",
        "Run a shell command inside the workspace.",
        {"command": {"type": "string"}},
    ),
]

# The decisions I'm willing to let the agent make alone vs. the ones I keep.
AUTO_APPROVED = {"list_files", "read_file"}  # read-only: nothing changes
NEEDS_APPROVAL = {
    "write_file": "changes a file",
    "delete_file": "permanently removes a file",
    "run_command": "runs a program on my computer",
}


def safe_path(path):
    """Keep the agent inside the workspace folder."""
    full = (WORKSPACE / path).resolve()
    if not full.is_relative_to(WORKSPACE):
        raise ValueError(f"{path} is outside the workspace")
    return full


def run_tool(name, args):
    try:
        if name == "list_files":
            files = [str(p.relative_to(WORKSPACE)) for p in WORKSPACE.rglob("*") if p.is_file()]
            return "\n".join(sorted(files)) or "(empty)"
        if name == "read_file":
            return safe_path(args["path"]).read_text(encoding="utf-8")
        if name == "write_file":
            path = safe_path(args["path"])
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(args["content"], encoding="utf-8")
            return f"Wrote {len(args['content'])} characters to {args['path']}"
        if name == "delete_file":
            safe_path(args["path"]).unlink()
            return f"Deleted {args['path']}"
        if name == "run_command":
            result = subprocess.run(
                shlex.split(args["command"]),
                cwd=WORKSPACE,
                capture_output=True,
                text=True,
                timeout=20,
            )
            return (result.stdout + result.stderr).strip() or f"(exit code {result.returncode})"
    except Exception as error:  # report errors back to the model instead of crashing
        return f"Error: {error}"
    return f"Unknown tool {name}"


def ask_human(name, args):
    """Pause the agent and let the human decide."""
    print(f"\n⚠️  The agent wants to use {name} ({NEEDS_APPROVAL[name]}):")
    for key, value in args.items():
        shown = value if len(str(value)) < 400 else str(value)[:400] + "..."
        print(f"   {key}: {shown}")
    answer = input("Approve? [y/N] ").strip().lower()
    approved = answer in ("y", "yes")
    reason = "" if approved else input("Reason (optional): ").strip()

    with APPROVAL_LOG.open("a", encoding="utf-8") as log:
        log.write(json.dumps({
            "time": datetime.now().isoformat(timespec="seconds"),
            "tool": name,
            "args": args,
            "approved": approved,
            "reason": reason,
        }) + "\n")
    return approved, reason


def handle_call(call):
    args = json.loads(call.arguments)
    if call.name in AUTO_APPROVED:
        print(f"   [auto] {call.name} {args or ''}")
        return run_tool(call.name, args)

    approved, reason = ask_human(call.name, args)
    if not approved:
        print("   ❌ Denied")
        return "The user DENIED this action." + (f" Reason: {reason}" if reason else "")
    print("   ✅ Approved")
    return run_tool(call.name, args)


def chat():
    client = Client()
    usages = []
    history = []
    WORKSPACE.mkdir(exist_ok=True)
    print(f"Workspace: {WORKSPACE}\nEmpty message to quit.")

    try:
        while True:
            try:
                user_message = input("\nUSER: ")
            except EOFError:
                break
            if not user_message.strip():
                break
            history.append({"role": "user", "content": user_message})
            started_at = time()

            # Agent loop: keep going until the model stops calling tools.
            while True:
                response = client.responses.create(
                    model=MODEL,
                    instructions=INSTRUCTIONS,
                    input=history,
                    tools=TOOLS,
                )
                usages.append((MODEL, response.usage))
                history.extend(response.output)

                calls = [item for item in response.output if item.type == "function_call"]
                if not calls:
                    break
                for call in calls:
                    history.append({
                        "type": "function_call_output",
                        "call_id": call.call_id,
                        "output": handle_call(call),
                    })

            print(f"ASSISTANT: {response.output_text}")
            print(f"{time() - started_at:.2f} seconds elapsed", file=sys.stderr)
    finally:
        print_usage(usages)


def main():
    load_dotenv()
    chat()


if __name__ == "__main__":
    main()
