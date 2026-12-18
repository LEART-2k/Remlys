import sqlite3

from pathlib import Path

from attrs import frozen


@frozen
class Database:
    @classmethod
    def make(cls, path: Path) -> "Database":
        path.parent.mkdir(parents=True, exist_ok=True)

        connection: sqlite3.Connection = sqlite3.connect(path)
        connection.row_factory = sqlite3.Row

        connection.execute("PRAGMA foreign_keys = ON")

        return cls(connection)

    _connection: sqlite3.Connection

    @property
    def connection(self) -> sqlite3.Connection:
        return self._connection

    def close(self) -> None:
        self._connection.close()
