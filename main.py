import model.protocols as proto
from model.notes import Notes


def on_note_created(note: proto.Note) -> None:
    print(f"Создана заметка: {note.title}")


def on_note_changed(note: proto.Note) -> None:
    print(f"Изменена заметка: {note.title} — {note.text}")


def on_note_deleted(note: proto.Note) -> None:
    print(f"Удалена заметка: {note.title}")


def main() -> None:
    notes: proto.Notes = Notes()

    notes.note_was_created.subscribe(on_note_created)
    notes.note_was_changed.subscribe(on_note_changed)
    notes.note_was_deleted.subscribe(on_note_deleted)

    note: proto.Note = notes.create("WORKING", "Created ui")

    notes.change_title(note.id, "task")
    notes.change_text(note.id, "add MORE MORE functionalities!")

    notes.delete(note.id)


if __name__ == "__main__":
    main()

# print("hello world")
# print("hello world")
# print("burmalda")
