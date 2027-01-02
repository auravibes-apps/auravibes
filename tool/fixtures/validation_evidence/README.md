# Python validation evidence fixture

`python_store.sqlite3` was produced by `tool/validation_evidence.py` at commit
`3017ddea5d4720e9d43453a9c7e6d9dbe2b7053e`, using a temporary Git repository and
an isolated `XDG_STATE_HOME`. The repository was initialized with SHA-1,
`core.autocrlf=false`, and a single `tracked.txt` containing `original\n`.
Its `fixture` commit used `Fixture <fixture@example.invalid>` for author and
committer, both dated `2026-01-01T00:00:00Z`:

```sh
python3 validation_evidence.py run --toolchain-version fixture --json -- python3 -c pass
```

The regression test recreates that snapshot and copies the database without
modification, checking the Python-generated HEAD and fingerprint as well as the
schema, record, and serialized command.
