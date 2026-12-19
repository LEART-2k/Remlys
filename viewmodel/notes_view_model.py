import sqlite3

from pathlib import Path
from uuid import UUID
from PySide6.QtCore import QObject, Property, Signal, Slot, QUrl
import model.protocols as proto
from application import Application


class NotesViewModel(QObject):
    notes_changed = Signal()

    def __init__(self, application: Application) -> None:
        super().__init__()

        self._application: Application = application
        self._notes: proto.Notes = application.notes

        self._subscribe()

    @Property("QVariantList", notify=notes_changed)
    def notes(self) -> list[dict[str, object]]:
        return [self._to_dict(note) for note in self._notes]

    @Slot(str, result="QVariantMap")
    def list_files(self, uid: str) -> dict[str, object]:
        try:
            names: dict[UUID, str] = self._application.file_names(UUID(uid))

            return {
                "files": [
                    {
                        "id": str(key),
                        "name": name,
                        "url": ""
                    }
                    for key, name in names.items()
                ]
            }

        except (ValueError, sqlite3.Error):
            return {"error": True}

    @Slot("QVariantMap", result=str)
    def save_note(self, entry: dict) -> str:
        try:
            uid: str = entry["uid"]

            values: tuple[str, str, str, str, bool] = (
                entry["title"],
                entry["plain"],
                entry["html"],
                entry["tint"],
                entry["pinned"]
            )

            with self._application.edit_notes():
                if uid:
                    note_id: UUID = UUID(uid)
                    self._notes.update(note_id, *values)
                else:
                    note_id = self._notes.create(*values).id

                self._save_files(
                    note_id,
                    entry["files"],
                    entry["removedIds"]
                )

        except (OSError, ValueError, KeyError, sqlite3.Error) as error:
            self.notes_changed.emit()

            return f"Ошибка сохранения: {error}"

        return ""

    @Slot(str, result=str)
    def delete_note(self, uid: str) -> str:
        try:
            self._notes.delete(UUID(uid))

        except (ValueError, KeyError):
            return "Заметка не найдена."

        except sqlite3.Error:
            return "Не удалось удалить заметку из базы данных."

        return ""

    def _save_files(
        self,
        note_id: UUID,
        files: list[dict[str, str]],
        removed: list[str]
    ) -> None:
        urls: list[str] = [
            file["url"] for file in files if file["url"]
        ]

        if not urls and not removed:
            return

        attachments: proto.Attachments = (
            self._application.attachments_for(note_id)
        )

        for uid in removed:
            attachments.delete(UUID(uid))

        for source in urls:
            url: QUrl = QUrl(source)

            if not url.isLocalFile():
                raise ValueError("Выбери локальный файл")

            attachments.add(Path(url.toLocalFile()))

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
