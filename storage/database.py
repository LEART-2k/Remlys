import sqlite3

from pathlib import Path
from contextlib import contextmanager
from typing import Iterator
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
    @contextmanager
    def transaction(self) -> Iterator[sqlite3.Connection]:
        if self._connection.in_transaction:
            yield self._connection
            return

        with self._connection as connection:
            connection.execute("BEGIN")
            yield connection

    def close(self) -> None:
        self._connection.close()
