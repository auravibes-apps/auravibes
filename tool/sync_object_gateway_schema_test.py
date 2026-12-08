import tempfile
import unittest
from pathlib import Path

import sync_object_gateway_schema as schema


class SyncObjectGatewaySchemaTest(unittest.TestCase):
    def test_adds_original_ddl_to_latest_definition_once(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            original = root / "20261029124845281-object-gateway"
            latest = root / "newest"
            original.mkdir()
            latest.mkdir()
            (root / "migration_registry.txt").write_text(
                "# versions\n20261029124845281-object-gateway\nnewest\n"
            )
            (original / "migration.sql").write_text(
                "BEGIN;\nCREATE SCHEMA IF NOT EXISTS object_gateway;\n"
                "CREATE TABLE object_gateway.keys (id int);\n\n"
                "--\n-- MIGRATION VERSION FOR auravibes\n"
            )
            definition = latest / "definition.sql"
            (latest / "migration.sql").write_text("CREATE TABLE public.example (id int);")
            definition.write_text("BEGIN;\nCOMMIT;\n")
            self.assertTrue(schema.sync(root))
            expected = definition.read_text()
            self.assertIn("CREATE TABLE object_gateway.keys", expected)
            self.assertNotIn("MIGRATION VERSION", expected)
            self.assertFalse(schema.sync(root))
            self.assertEqual(definition.read_text(), expected)

            (latest / "migration.sql").write_text(
                'ALTER TABLE "OBJECT_GATEWAY".keys ADD COLUMN label text;'
            )
            with self.assertRaisesRegex(ValueError, "new gateway migration"):
                schema.sync(root)
            self.assertEqual(definition.read_text(), expected)


if __name__ == "__main__":
    unittest.main()
