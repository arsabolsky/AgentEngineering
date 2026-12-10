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

        formatted = format_results(results)

        self.assertIn("[1] general_conference | source: talk-1", formatted)
        self.assertIn("A short talk passage.", formatted)

    def test_explains_when_search_has_no_results(self):
        results = {"ids": [[]], "documents": [[]], "metadatas": [[]], "distances": [[]]}

        self.assertEqual(format_results(results), "No matching passages found.")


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
