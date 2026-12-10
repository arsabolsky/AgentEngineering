# Embedding Corpora

This folder contains the normalized source datasets for the EmbeddingGemma and
RAG work. Each JSONL line is one independent record with the shared shape
`id`, `source`, `text`, and `metadata`.

## Datasets

| File | Records | Unit |
|---|---:|---|
| `general-conference/talks.jsonl` | 4,311 | One conference talk per record |
| `standard-works/verses.jsonl` | 73,181 | One verse per record and edition |

Both source exports were Unicode NFC-normalized. Keep the metadata with each
text when chunking so chunks can retain the original references, speaker or
edition, and source URL.

## Sources and reuse

- General Conference text was collected from [The Church of Jesus Christ of
  Latter-day Saints General Conference site](https://www.churchofjesuschrist.org/study/general-conference).
  The scraper code is from [GeneralConferenceScraper](https://github.com/lukejoneslj/GeneralConferenceScraper)
  and is Apache 2.0 licensed; that code license does not license the talk text.
  The text remains subject to the source site's copyright and terms. This
  corpus is provided here for this course project; check the source terms
  before redistributing it.
- Standard Works verses are from [Standard Works Corpus](https://github.com/mikaelweiss/standard-works-corpus),
  release `data-2026-10-29-154147`, under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  Preserve the attribution in [`standard-works/CREDITS.md`](standard-works/CREDITS.md)
  and the license in [`standard-works/LICENSE-DATA.txt`](standard-works/LICENSE-DATA.txt)
  when sharing that dataset.

## Preparing embeddings

Read one file at a time as JSON Lines and encode the `text` field. Use `id` to
keep a stable link back to the source and carry `metadata` into the embedding
store. For conference talks, chunk long `text` values before embedding and
copy the talk metadata into each chunk. Standard Works records are verse-sized
already; group adjacent verses only if the retrieval task benefits from longer
passages.
