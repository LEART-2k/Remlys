from pathlib import Path

import model.protocols as proto
from model.notes import Notes
from storage.database import Database
from storage.notes_storage import NotesStorage


def main() -> None:
    database: Database = Database.make(Path("data") / "remlys.db")

    try:
        storage: NotesStorage = NotesStorage(database)
        notes: proto.Notes = Notes()

        notes.note_was_created.subscribe(storage.save)

        note: proto.Note = notes.create(
            "Remlys",
            "Save file"
        )

        print(f"file saved: {note.title}")
        print(f"ID: {note.id}")

    finally:
        database.close()


if __name__ == "__main__":
    main()


# print("hello world")
# print("hello world")
# print("burmalda")
