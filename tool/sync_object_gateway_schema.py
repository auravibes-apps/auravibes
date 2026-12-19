#!/usr/bin/env python3
"""Preserve the custom gateway schema in Serverpod's fresh-database SQL."""

from pathlib import Path

_ORIGINAL_VERSION = "20261029124845281-object-gateway"


def sync(migrations: Path) -> bool:
    registry = migrations / "migration_registry.txt"
    versions = [line.strip() for line in registry.read_text().splitlines()
                if line.strip() and not line.startswith("#")]
    original_index = versions.index(_ORIGINAL_VERSION)
    for version in versions[original_index + 1:]:
        migration = migrations / version / "migration.sql"
        if "object_gateway" in migration.read_text().lower():
            raise ValueError(
                f"{migration} references object_gateway; update the fresh-database "
                "schema synchronizer for the new gateway migration"
            )
    definition = migrations / versions[-1] / "definition.sql"
    current = definition.read_text()
    if "CREATE SCHEMA IF NOT EXISTS object_gateway;" in current:
        return False
    original = (migrations / _ORIGINAL_VERSION / "migration.sql").read_text()
    ddl = original[original.index("CREATE SCHEMA IF NOT EXISTS object_gateway;"):
                   original.index("--\n-- MIGRATION VERSION FOR auravibes")].strip()
    definition.write_text(current.rstrip() + "\n\n" + ddl + "\n")
    return True


if __name__ == "__main__":
    sync(Path(__file__).resolve().parent.parent / "apps/auravibes_server/migrations")
