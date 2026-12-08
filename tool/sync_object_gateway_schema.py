#!/usr/bin/env python3
"""Preserve the custom gateway schema in Serverpod's fresh-database SQL."""

from pathlib import Path


def sync(migrations: Path) -> bool:
    registry = migrations / "migration_registry.txt"
    versions = [line.strip() for line in registry.read_text().splitlines()
                if line.strip() and not line.startswith("#")]
    definition = migrations / versions[-1] / "definition.sql"
    current = definition.read_text()
    if "CREATE SCHEMA IF NOT EXISTS object_gateway;" in current:
        return False
    original = (migrations / "20261029124845281-object-gateway" / "migration.sql").read_text()
    ddl = original[original.index("CREATE SCHEMA IF NOT EXISTS object_gateway;"):
                   original.index("--\n-- MIGRATION VERSION FOR auravibes")].strip()
    definition.write_text(current.rstrip() + "\n\n" + ddl + "\n")
    return True


if __name__ == "__main__":
    sync(Path(__file__).resolve().parent.parent / "apps/auravibes_server/migrations")
