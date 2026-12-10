import unittest

import numpy as np

from _2e_rag.rag import format_results, search_rag


class FormatResultsTests(unittest.TestCase):
    def test_formats_passages_with_source_numbers(self):
        results = {
            "ids": [["talk-chunk-1"]],
            "documents": [["A short talk passage."]],
            "metadatas": [[
                {"dataset": "general_conference", "source_id": "talk-1"}
            ]],
            "distances": [[0.12]],
        }
        source_metadata = {
            ("general_conference", "talk-1"): {
                "title": "A Helpful Talk",
                "speaker": "Sister Example",
                "conference": "October 2026 General Conference",
                "url": "https://example.org/talk",
            }
        }

        formatted = format_results(results, source_metadata)

        self.assertIn('[1] "A Helpful Talk" — Sister Example', formatted)
        self.assertIn("October 2026 General Conference", formatted)
        self.assertIn("> A short talk passage.", formatted)
        self.assertIn("https://example.org/talk", formatted)

    def test_explains_when_search_has_no_results(self):
        results = {"ids": [[]], "documents": [[]], "metadatas": [[]], "distances": [[]]}

        self.assertEqual(format_results(results, {}), "No matching passages found.")

    def test_formats_scripture_reference(self):
        results = {
            "ids": [["verse-chunk-1"]],
            "documents": [["In the beginning God created the heaven and the earth."]],
            "metadatas": [[{"dataset": "standard_works", "source_id": "verse-1"}]],
            "distances": [[0.1]],
        }
        source_metadata = {
            ("standard_works", "verse-1"): {
                "reference": "Genesis 1:1",
                "work": "Bible",
                "edition": "King James Version (1769)",
            }
        }

        formatted = format_results(results, source_metadata)

        self.assertIn("[1] Genesis 1:1 (Bible, King James Version (1769))", formatted)
        self.assertIn("> In the beginning God created", formatted)


class SearchRagTests(unittest.TestCase):
    def test_sends_the_full_embedding_vector_to_chroma(self):
        class FakeModel:
            def encode_query(self, query, convert_to_numpy):
                return np.array([0.1, 0.2, 0.3])

        class FakeCollection:
            def query(self, **arguments):
                return arguments

        results = search_rag("a question", FakeModel(), FakeCollection())

        self.assertEqual(results["query_embeddings"], [[0.1, 0.2, 0.3]])


if __name__ == "__main__":
    unittest.main()
