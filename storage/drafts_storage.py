import json

from datetime import datetime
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

    def save(self, draft: proto.Draft) -> None:
        entry_id: UUID | None = draft.entry_id

        payload: str = json.dumps(
            draft.entry,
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
