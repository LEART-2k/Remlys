import sqlite3

from datetime import datetime
from typing import Iterator
from uuid import UUID

from attrs import frozen

import model.protocols as proto
from model.note import Note
from storage.database import Database


@frozen
class NotesStorage:
    _database: Database

    def __attrs_post_init__(self) -> None:
        self._create_table()

    def save(self, note: proto.Note) -> None:
        with self._database.connection as connection:
            connection.execute("""
                INSERT INTO notes (
                    id,
                    title,
                    text,
                    created_at,
                    updated_at
                )
                VALUES (?, ?, ?, ?, ?)
            """, (
                str(note.id),
                note.title,
                note.text,
                note.created_at.isoformat(),
                note.updated_at.isoformat()
            ))

    def update(self, note: proto.Note) -> None:
        with self._database.connection as connection:
            connection.execute("""
                UPDATE notes
                SET title = ?,
                    text = ?,
                    updated_at = ?
                WHERE id = ?
            """, (
                note.title,
                note.text,
                note.updated_at.isoformat(),
                str(note.id)
            ))

    def delete(self, note: proto.Note) -> None:
        with self._database.connection as connection:
            connection.execute("""
                DELETE FROM notes
                WHERE id = ?
            """, (str(note.id),))

    def load(self) -> Iterator[proto.Note]:
        cursor: sqlite3.Cursor = self._database.connection.execute("""
            SELECT id, title, text, created_at, updated_at
            FROM notes
            ORDER BY updated_at DESC
        """)

        for row in cursor:
            yield Note(
                UUID(row["id"]),
                row["title"],
                row["text"],
                datetime.fromisoformat(row["created_at"]),
                datetime.fromisoformat(row["updated_at"])
            )

    def _create_table(self) -> None:
        with self._database.connection as connection:
            connection.execute("""
                CREATE TABLE IF NOT EXISTS notes (
                    id TEXT PRIMARY KEY NOT NULL,
                    title TEXT NOT NULL,
                    text TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )
            """)
