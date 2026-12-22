import json

from datetime import datetime
from typing import Any
from uuid import uuid4

from attrs import frozen

from storage.database import Database


@frozen
class OrganizerStorage:
    _database: Database

    def __attrs_post_init__(self) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                CREATE TABLE IF NOT EXISTS entry_details (
                    note_id TEXT PRIMARY KEY REFERENCES notes(id) ON DELETE CASCADE,
                    payload TEXT NOT NULL,
                    last_alarm TEXT
                )
            """)
            connection.execute("""
                CREATE TABLE IF NOT EXISTS preferences (
                    name TEXT PRIMARY KEY,
                    value TEXT NOT NULL
                )
            """)

    def details(self) -> dict[str, dict[str, Any]]:
        rows = self._database.connection.execute("SELECT note_id, payload FROM entry_details")
        return {row["note_id"]: json.loads(row["payload"]) for row in rows}

    def write(self, uid: str, data: dict[str, Any], reset_alarm: bool = False) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                INSERT INTO entry_details (note_id, payload) VALUES (?, ?)
                ON CONFLICT(note_id) DO UPDATE SET
                    payload = excluded.payload,
                    last_alarm = CASE WHEN ? THEN NULL ELSE last_alarm END
            """, (uid, json.dumps(data, ensure_ascii=False, allow_nan=False), reset_alarm))

    def claim_alarm(self, uid: str, moment: datetime) -> bool:
        with self._database.transaction() as connection:
            cursor = connection.execute("""
                UPDATE entry_details SET last_alarm = ?
                WHERE note_id = ? AND (last_alarm IS NULL OR last_alarm < ?)
            """, (moment.isoformat(), uid, moment.isoformat()))
            return cursor.rowcount == 1

    def attachment_counts(self) -> dict[str, int]:
        rows = self._database.connection.execute(
            "SELECT note_id, COUNT(*) FROM attachments GROUP BY note_id"
        )
        return dict(rows)

    def copy_files(self, source: str, target: str) -> dict[str, str]:
        with self._database.transaction() as connection:
            rows = connection.execute(
                "SELECT id FROM attachments WHERE note_id = ?", (source,)
            )
            mapping = {row["id"]: str(uuid4()) for row in rows}
            for previous, current in mapping.items():
                connection.execute("""
                    INSERT INTO attachments (id, note_id, name, data, created_at)
                    SELECT ?, ?, name, data, created_at FROM attachments WHERE id = ?
                """, (current, target, previous))
            return mapping

    def preferences(self) -> dict[str, Any]:
        rows = self._database.connection.execute("SELECT name, value FROM preferences")
        return {name: json.loads(value) for name, value in rows}

    def set_preference(self, name: str, value: Any) -> None:
        with self._database.transaction() as connection:
            connection.execute("""
                INSERT INTO preferences VALUES (?, ?)
                ON CONFLICT(name) DO UPDATE SET value = excluded.value
            """, (name, json.dumps(value, ensure_ascii=False)))
