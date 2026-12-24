import json

from datetime import datetime
from pathlib import Path
from typing import Iterator
from uuid import UUID

from attrs import frozen

import model.protocols as proto
from model.draft import Draft
from storage.database import Database


@frozen
class DraftsStorage:
    _database: Database

    def __attrs_post_init__(self) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                CREATE TABLE IF NOT EXISTS drafts (
                    id TEXT PRIMARY KEY NOT NULL,
                    entry_id TEXT REFERENCES notes(id) ON DELETE CASCADE,
                    payload TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )
            """)
            connection.execute("""
                CREATE TABLE IF NOT EXISTS draft_files (
                    draft_id TEXT NOT NULL REFERENCES drafts(id) ON DELETE CASCADE,
                    url TEXT NOT NULL,
                    data BLOB NOT NULL,
                    PRIMARY KEY (draft_id, url)
                )
            """)

    def save(self, draft: proto.Draft) -> None:
        entry_id: UUID | None = draft.entry_id

        entry = draft.entry
        # Вложения исходной записи уже сохранены в attachments.
        urls: set[str] = set(entry.get("files", [])) - set(entry.get("sourceFiles", []))

        payload: str = json.dumps(
            entry,
            ensure_ascii=False,
            allow_nan=False
        )

        with self._database.transaction() as connection:
            connection.execute("""
                INSERT INTO drafts (id, entry_id, payload, updated_at)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(id) DO UPDATE SET
                    entry_id = excluded.entry_id,
                    payload = excluded.payload,
                    updated_at = excluded.updated_at
            """, (
                str(draft.id),
                str(entry_id) if entry_id is not None else None,
                payload,
                draft.updated_at.isoformat()
            ))

            self._sync_files(draft.id, urls)

    def _sync_files(self, draft_id: UUID, urls: set[str]) -> None:
        key: str = str(draft_id)
        connection = self._database.connection
        rows = connection.execute(
            "SELECT url FROM draft_files WHERE draft_id = ?", (key,)
        )
        saved: set[str] = {row["url"] for row in rows}

        for url in urls - saved:
            path: Path = Path.from_uri(url)
            if len(path.drive) != 2 or not path.is_file():
                raise FileNotFoundError(f"Вложение недоступно: {path.name}")

            connection.execute(
                "INSERT INTO draft_files (draft_id, url, data) VALUES (?, ?, ?)",
                (key, url, path.read_bytes())
            )

        for url in saved - urls:
            connection.execute(
                "DELETE FROM draft_files WHERE draft_id = ? AND url = ?",
                (key, url)
            )

    def files(self, draft_id: UUID) -> Iterator[tuple[str, bytes]]:
        rows = self._database.connection.execute(
            "SELECT url, data FROM draft_files WHERE draft_id = ?",
            (str(draft_id),)
        )

        for row in rows:
            yield row["url"], row["data"]

    def load(self) -> Iterator[proto.Draft]:
        rows = self._database.connection.execute("""
            SELECT id, payload, updated_at
            FROM drafts
            ORDER BY updated_at DESC
        """)

        for row in rows:
            yield Draft(
                UUID(row["id"]),
                json.loads(row["payload"]),
                datetime.fromisoformat(row["updated_at"])
            )

    def delete(self, draft_id: UUID) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                DELETE FROM drafts
                WHERE id = ?
            """, (str(draft_id),))
