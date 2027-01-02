import unittest

import check_hardcoded_sizes as guard


class CountTest(unittest.TestCase):
    def test_counts_literals(self):
        for source in (
            "SizedBox(width: 12)",
            "TextStyle(fontSize: 13.5)",
            "padding: const EdgeInsets.all(8),",
            "padding: .symmetric(horizontal: 12),",
            "Radius.circular(6)",
            "static const _avatarSize = 28.0;",
        ):
            with self.subTest(source=source):
                self.assertEqual(guard.count(source), 1)

    def test_ignores_tokens_zero_and_comments(self):
        for source in (
            "SizedBox(width: spacing.md)",
            "EdgeInsets.zero",
            "SizedBox(height: 0)",
            "// width: 12",
            "const retryCount = 3;",
        ):
            with self.subTest(source=source):
                self.assertEqual(guard.count(source), 0)

    def test_only_increases_fail(self):
        self.assertEqual(
            guard.regressions({"a": 2, "b": 1, "new": 1}, {"a": 3, "b": 1}),
            {"new": (0, 1)},
        )


if __name__ == "__main__":
    unittest.main()
