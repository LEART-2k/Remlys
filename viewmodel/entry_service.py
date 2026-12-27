import os

from datetime import datetime, time
from html import escape
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Any
from uuid import UUID

from PySide6.QtCore import QUrl

from application import Application
from model.schedule import DATE_FORMAT, OFFSETS


Entry = dict[str, Any]
DETAILS = (
    "kind", "important", "hiddenRecent", "done", "date", "begin", "finish",
    "allDay", "repeatIndex", "location", "alarmIndex", "recentAt", "parentUid",
    "drawing", "positions", "sizes", "loosePhotos", "deletedAt", "snoozedUntil"
)
TIMING = ("kind", "date", "begin", "allDay", "repeatIndex", "alarmIndex")


def now_ms() -> int:
    return int(datetime.now().timestamp() * 1000)


def remap(data: Entry, keys: dict[str, str]) -> None:
    for field in ("positions", "sizes"):
        values = data.get(field) or {}
        data[field] = {
            keys.get(key, key): value for key, value in values.items()
            if key in keys or key == "sketch"
        }


def validate(row: Entry) -> None:
    if not row["title"].strip():
        raise ValueError("Введите заголовок")
    if row["kind"] not in (0, 1, 2):
        raise ValueError("Неизвестный тип записи")
    if row["kind"]:
        datetime.strptime(row["date"], DATE_FORMAT)
        if not row["allDay"]:
            start = time.fromisoformat(row["begin"])
            if row["kind"] == 1 and time.fromisoformat(row["finish"]) <= start:
                raise ValueError("Конец события должен быть позже начала")
        if row["repeatIndex"] not in range(6) or row["alarmIndex"] not in range(len(OFFSETS)):
            raise ValueError("Проверь параметры повторения и уведомления")


class EntryService:
    def __init__(self, application: Application) -> None:
        self._application = application
        self._storage = application.organizer
        self._temp = TemporaryDirectory(prefix="Remlys-", ignore_cleanup_errors=True)
        self._opened: dict[str, dict[str, UUID]] = {}
        self._entries: dict[str, Entry] = {}

    def close(self) -> None:
        self._temp.cleanup()

    def reload(self) -> None:
        details = self._storage.details()
        counts = self._storage.attachment_counts()
        rows: dict[str, Entry] = {}
        for note in self._application.notes:
            uid = str(note.id)
            updated = note.updated_at
            row = {
                "uid": uid, "title": note.title, "plain": note.text, "html": note.html,
                "tint": note.color, "pinned": note.pinned, "kind": 0,
                "important": False, "hiddenRecent": False, "done": False,
                "recentAt": int(updated.timestamp() * 1000), "fileCount": counts.get(uid, 0),
                **details.get(uid, {})
            }
            if row["kind"]:
                label = "Весь день" if row["allDay"] else row["begin"]
                if row["kind"] == 1 and not row["allDay"]:
                    label += " – " + row["finish"]
                row["stamp"] = row["date"] + "  " + label
            else:
                row["stamp"] = updated.strftime(DATE_FORMAT)
            rows[uid] = row
        self._entries = rows

    @property
    def records(self) -> list[Entry]:
        # Не отправляем большие рисунки и HTML во все списки.
        return [
            {key: value for key, value in row.items()
             if key not in ("html", "drawing", "sizes", "positions", "loosePhotos")}
            | {"hasDrawing": bool(row.get("drawing")),
               "hasPhotos": bool(row.get("loosePhotos")) or "<img " in row["html"]}
            for row in self._entries.values()
        ]

    def _materialize(self, uid: str) -> tuple[Entry, dict[str, UUID]]:
        row = self._entries[uid].copy()
        urls: dict[str, UUID] = {}
        for attachment in self._application.attachments_for(UUID(uid)):
            name = Path(attachment.name).name
            if name in ("", ".", "..") or ":" in name or os.path.isreserved(name):
                name = "attachment"
            path = Path(self._temp.name) / str(attachment.id) / name
            path.parent.mkdir(exist_ok=True)
            if not path.exists():
                path.write_bytes(attachment.data)
            urls[QUrl.fromLocalFile(str(path)).toString()] = attachment.id

        row["files"] = list(urls)
        remap(row, {str(key): url for url, key in urls.items()})
        if not row["html"]:
            row["html"] = escape(row["plain"]).replace("\n", "<br>")
        return row, urls

    def export_rows(self, ids: list[str]) -> list[Entry]:
        rows: list[Entry] = []
        for uid in ids:
            if uid not in self._entries or self._entries[uid].get("deletedAt"):
                raise ValueError("Запись недоступна. Обнови список.")
            row, _ = self._materialize(uid)
            rows.append(row)
        return rows

    def open_entry(self, uid: str) -> Entry:
        row, urls = self._materialize(uid)
        self._opened = {uid: urls}
        change = {"recentAt": now_ms(), "hiddenRecent": False}
        self.patch(uid, change)
        row.update(change)
        return row

    def _sync_files(self, uid: str, entry: Entry) -> None:
        known = self._opened.get(uid, {})
        urls = list(dict.fromkeys(entry["files"]))
        mapping = {url: str(known[url]) for url in urls if url in known}
        if set(urls) != set(known):
            attachments = self._application.attachments_for(UUID(uid))
            for url in known.keys() - set(urls):
                attachments.delete(known[url])
            for url in urls:
                if url not in known:
                    source = QUrl(url)
                    if not source.isLocalFile() or source.host():
                        raise ValueError("Выбери файл на этом компьютере")
                    attachment = attachments.add(Path(source.toLocalFile()))
                    mapping[url] = str(attachment.id)
        remap(entry, mapping)

    def _write(self, uid: str, row: Entry) -> None:
        previous = self._entries.get(uid, {})
        changed = any(previous.get(key) != row.get(key) for key in TIMING)
        payload = {key: row[key] for key in DETAILS if key in row}
        if changed or row.get("done"):
            payload.pop("snoozedUntil", None)
        elif previous.get("snoozedUntil") and "snoozedUntil" not in row:
            payload["snoozedUntil"] = previous["snoozedUntil"]
        self._storage.write(uid, payload, changed)

    def _move_reminders(self, uid: str, row: Entry) -> None:
        previous = self._entries.get(uid)
        if not previous or previous["kind"] != 1:
            return

        def start(item: Entry) -> datetime:
            day = datetime.strptime(item["date"], DATE_FORMAT)
            clock = time.min if item["allDay"] else time.fromisoformat(item["begin"])
            return datetime.combine(day, clock)

        for child, reminder in self._entries.items():
            if reminder.get("parentUid") != uid:
                continue
            if row["kind"] != 1:
                self._write(child, reminder | {"parentUid": ""})
            elif not reminder["done"]:
                shifted = start(reminder) + (start(row) - start(previous))
                self._write(child, reminder | {
                    "date": shifted.strftime(DATE_FORMAT),
                    "begin": shifted.strftime("%H:%M")
                })

    def save(self, entry: Entry) -> str:
        validate(entry)
        uid = entry["uid"]
        if uid and uid not in self._opened:
            raise ValueError("Открой запись заново")
        entry["hiddenRecent"] = False
        entry["done"] = entry["kind"] == 2 and bool(entry.get("done"))
        if entry["kind"] != 2:
            entry["parentUid"] = ""
        values = (entry["title"], entry["plain"], entry["html"], entry["tint"], entry["pinned"])
        with self._application.edit_notes():
            if uid:
                self._application.notes.update(UUID(uid), *values)
            else:
                uid = str(self._application.notes.create(*values).id)
            self._move_reminders(uid, entry)
            self._sync_files(uid, entry)
            self._write(uid, entry)
        self._opened.pop(uid, None)
        return uid

    def patch(self, uid: str, fields: Entry) -> None:
        row = self._entries[uid] | fields
        validate(row)
        with self._application.edit_notes():
            if "title" in fields:
                self._application.notes.change_title(UUID(uid), fields["title"])
            if "pinned" in fields:
                self._application.notes.change_pinned(UUID(uid), fields["pinned"])
            if "date" in fields or "begin" in fields:
                self._move_reminders(uid, row)
            self._write(uid, row)

    def duplicate(self, uid: str) -> None:
        row = self._entries[uid].copy()
        with self._application.edit_notes():
            copy = self._application.notes.create(
                row["title"] + " (копия)", row["plain"], row["html"], row["tint"]
            )
            row.update(recentAt=now_ms(), done=False, hiddenRecent=False, important=False)
            remap(row, self._storage.copy_files(uid, str(copy.id)))
            self._write(str(copy.id), row)

    def remove(self, uid: str) -> None:
        with self._application.edit_notes():
            for child, entry in self._entries.items():
                if entry.get("parentUid") == uid:
                    self._write(child, entry | {"parentUid": ""})
            self._application.notes.delete(UUID(uid))
        self._opened.pop(uid, None)
