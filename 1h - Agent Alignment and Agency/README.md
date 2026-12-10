# 1h Agent Alignment and Agency

A file agent with a human approval step. Reading and listing files happen on
their own; writing, deleting and running commands stop and ask first. Every
approval decision is saved to `approvals.jsonl`. The agent can only touch the
`workspace/` folder.

Put an `OPENAI_API_KEY` in a `.env` file in this folder, then run:

```sh
uv run approval-agent
```
