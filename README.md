# Agent-Engineering

My CS 301R Agent Engineering course materials and Python workspaces.

## Folder structure

```text
Agent-Engineering/
├── 1a - Completion/                         # Submitted in Canvas; class ZIP retained
├── 1b - Prompt Engineering/                 # Submitted in Canvas; class ZIP retained
├── 1c - Chat/                               # Submitted in Canvas; class ZIP retained
├── 1d - Discipleship & AI/                  # Class ZIP
├── 1e - Reasoning/                           # Class ZIP
├── 1f - Tool Calling/                        # Python scaffold + class ZIP
├── 1g - Agents/                              # Python scaffold + class ZIP
├── 2a - Codex and Vibecoding/                # Python scaffold + class ZIP
├── 2b - Harness Engineering/                 # Python scaffold + class ZIP
├── 2c - LLM-As-Judge/                        # Python scaffold + class ZIP
├── 2d - Embeddings/                          # EmbeddingGemma Python project + class ZIP
├── 2e - RAG/                                 # Python scaffold + class ZIP
├── 3a - Jailbreaking/                        # Submitted in Canvas; class ZIP retained
├── 3b - Agent Isolation/                     # Submitted in Canvas; no lecture ZIP attached
├── 3c - MCP and Alternatives (Code-as-tool)/ # Python scaffold + class ZIP
├── 3e - Local Hosting/                       # Python scaffold + class ZIP
├── 4a - Images/                              # Python scaffold + class ZIP
├── 4b - Audio/                               # Python scaffold + class ZIP
└── TEMP/                                     # Local experiments
```

Folders marked as submitted retain the relevant course ZIP instead of a second
copy of the submitted work. Some coursework is submitted through Canvas or
completed and demonstrated elsewhere, so a ZIP-only or empty folder does not
mean the work is missing. Check Canvas for submission status. The 3b lecture
page has no class-material ZIP attached.

The numbered folder names follow the lecture names in Canvas. Most folders
with a Python scaffold use `uv`; open the folder in VS Code to use its
Run-and-Debug configuration.

`.DS_Store` files are ignored repository-wide.

## Local corpora for embeddings

Two separate repository clones provide local source data for later chunking
and embedding:

- `General Conference Scraper/` has the scraped talk files and a normalized
  JSONL export at `data/general_conference_talks.jsonl`.
- `Standard Works Corpus/` has the normalized verse export at
  `data/standard_works_verses.jsonl`.

Both JSONL exports use the same top-level `id`, `source`, `text`, and `metadata`
fields. Their source and license details are documented in each folder's
README; the Standard Works dataset requires CC BY 4.0 attribution.
