import sqlite3

from uuid import UUID
from PySide6.QtCore import QObject, Property, Signal, Slot
import model.protocols as proto


class NotesViewModel(QObject):
    notes_changed = Signal()

    def __init__(self, notes: proto.Notes) -> None:
        super().__init__()

        self._notes: proto.Notes = notes

        self._subscribe()

    @Property("QVariantList", notify=notes_changed)
    def notes(self) -> list[dict[str, object]]:
        return [self._to_dict(note) for note in self._notes]

    @Slot("QVariantMap", result=str)
    def save_note(self, entry: dict[str, object]) -> str:
        uid: str = str(entry["uid"])
        title: str = str(entry["title"])
        text: str = str(entry["plain"])
        html: str = str(entry["html"])
        color: str = str(entry["tint"])
        pinned: bool = bool(entry["pinned"])

        try:
            if uid:
                self._notes.update(UUID(uid), title, text, html, color, pinned)
            else:
                self._notes.create(title, text, html, color, pinned)

        except (ValueError, KeyError, sqlite3.Error) as error:
            return f"Ошибка сохранения: {error}"

        return ""

    def _subscribe(self) -> None:
        self._notes.note_was_created.subscribe(self._on_notes_changed)
        self._notes.note_was_changed.subscribe(self._on_notes_changed)
        self._notes.note_was_deleted.subscribe(self._on_notes_changed)

    def _on_notes_changed(self, note: proto.Note) -> None:
        self.notes_changed.emit()

    def _to_dict(self, note: proto.Note) -> dict[str, object]:
        return {
            "uid": str(note.id),
            "kind": 0,
            "title": note.title,
            "plain": note.text,
            "html": note.html,
            "tint": note.color,
            "pinned": note.pinned,
            "stamp": note.updated_at.strftime("%d.%m.%Y"),
            "files": []
        }
