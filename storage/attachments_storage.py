import sqlite3

from datetime import datetime
from typing import Iterator
from uuid import UUID
from attrs import frozen
import model.protocols as proto
from model.attachment import Attachment
from storage.database import Database


@frozen
class AttachmentsStorage:
    _database: Database

    def __attrs_post_init__(self) -> None:
        self._prepare_table()

    def save(self, attachment: proto.Attachment) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                INSERT INTO attachments (
                    id,
                    note_id,
                    name,
                    data,
                    created_at
                )
                VALUES (?, ?, ?, ?, ?)
            """, (
                str(attachment.id),
                str(attachment.note_id),
                attachment.name,
                attachment.data,
                attachment.created_at.isoformat()
            ))

    def load(self, note_id: UUID) -> Iterator[proto.Attachment]:
        cursor: sqlite3.Cursor = self._database.connection.execute("""
            SELECT id, note_id, name, data, created_at
            FROM attachments
            WHERE note_id = ?
            ORDER BY created_at ASC
        """, (str(note_id),))

        for row in cursor:
            yield Attachment(
                UUID(row["id"]),
                UUID(row["note_id"]),
                row["name"],
                row["data"],
                datetime.fromisoformat(row["created_at"])
            )

    def delete(self, attachment_id: UUID) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                DELETE FROM attachments
                WHERE id = ?
            """, (str(attachment_id),))

    def names(self, note_id: UUID) -> dict[UUID, str]:
        cursor: sqlite3.Cursor = self._database.connection.execute("""
            SELECT id, name
            FROM attachments
            WHERE note_id = ?
            ORDER BY created_at
        """, (str(note_id),))

        return {
            UUID(row["id"]): row["name"] for row in cursor
        }

    def count(self, note_id: UUID) -> int:
        cursor: sqlite3.Cursor = self._database.connection.execute("""
            SELECT COUNT(*) AS amount
            FROM attachments
            WHERE note_id = ?
        """, (str(note_id),))

        row: sqlite3.Row = cursor.fetchone()

        return row["amount"]

    def _prepare_table(self) -> None:
        with self._database.connection as connection:
            connection.execute("""
                CREATE TABLE IF NOT EXISTS attachments (
                    id TEXT PRIMARY KEY NOT NULL,
                    note_id TEXT NOT NULL,
                    name TEXT NOT NULL,
                    data BLOB NOT NULL,
                    created_at TEXT NOT NULL,

                    FOREIGN KEY (note_id)
                    REFERENCES notes(id)
                    ON DELETE CASCADE
                )
            """)

            connection.execute("""
                CREATE INDEX IF NOT EXISTS idx_attachments_note_id
                ON attachments(note_id)
            """)
