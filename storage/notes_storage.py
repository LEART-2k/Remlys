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
        self._prepare_table()

    def save(self, note: proto.Note) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                INSERT INTO notes (
                    id,
                    title,
                    text,
                    created_at,
                    updated_at,
                    html,
                    color,
                    pinned
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                str(note.id),
                note.title,
                note.text,
                note.created_at.isoformat(),
                note.updated_at.isoformat(),
                note.html,
                note.color,
                int(note.pinned)
            ))

    def update(self, note: proto.Note) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                UPDATE notes
                SET title = ?,
                    text = ?,
                    updated_at = ?,
                    html = ?,
                    color = ?,
                    pinned = ?
                WHERE id = ?
            """, (
                note.title,
                note.text,
                note.updated_at.isoformat(),
                note.html,
                note.color,
                int(note.pinned),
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
            SELECT id, title, text, created_at, updated_at, html, color, pinned
            FROM notes
            ORDER BY pinned DESC, updated_at DESC
        """)

        for row in cursor:
            yield Note(
                UUID(row["id"]),
                row["title"],
                row["text"],
                datetime.fromisoformat(row["created_at"]),
                datetime.fromisoformat(row["updated_at"]),
                row["html"],
                row["color"],
                bool(row["pinned"])
            )

    def _prepare_table(self) -> None:
        with self._database.connection as connection:
            connection.execute("BEGIN")

            connection.execute("""
                CREATE TABLE IF NOT EXISTS notes (
                    id TEXT PRIMARY KEY NOT NULL,
                    title TEXT NOT NULL,
                    text TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL,
                    html TEXT NOT NULL DEFAULT '',
                    color TEXT NOT NULL DEFAULT '#b5a6f0',
                    pinned INTEGER NOT NULL DEFAULT 0
                )
            """)

            self._add_missing_columns(connection)

    def _add_missing_columns(self, connection: sqlite3.Connection) -> None:
        columns: set[str] = {
            row["name"] for row in connection.execute("PRAGMA table_info(notes)")
        }

        if "html" not in columns:
            connection.execute("""
                ALTER TABLE notes
                ADD COLUMN html TEXT NOT NULL DEFAULT ''
            """)

        if "color" not in columns:
            connection.execute("""
                ALTER TABLE notes
                ADD COLUMN color TEXT NOT NULL DEFAULT '#b5a6f0'
            """)

        if "pinned" not in columns:
            connection.execute("""
                ALTER TABLE notes
                ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0
            """)
