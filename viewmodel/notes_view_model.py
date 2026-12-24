import logging
import os

from datetime import datetime, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Any, Callable
from uuid import UUID, uuid4

from PySide6.QtCore import QObject, Property, QTimer, QUrl, Signal, Slot

from application import Application
from model.schedule import DATE_FORMAT, next_alarm, next_day
from viewmodel.auto_save import AutoSave
from viewmodel.draft_service import DraftService
from viewmodel.entry_service import Entry, EntryService, remap


class NotesViewModel(QObject):
    records_changed = Signal()
    alert = Signal(str, str)

    def __init__(self, application: Application) -> None:
        super().__init__()
        self._entries = EntryService(application)
        self._storage = application.organizer
        self._drafts = DraftService(application.drafts)
        self._draft_storage = application.drafts
        self._draft_temp = TemporaryDirectory(
            prefix="RemlysDrafts-", ignore_cleanup_errors=True
        )
        self._auto_save = AutoSave(self._drafts)
        self._auto_save.failed.connect(
            lambda error: self.alert.emit("Ошибка автосохранения", error)
        )
        self._records: list[Entry] = []
        self._alarms: dict[str, datetime] = {}
        self._reload()
        self._timer = QTimer(self)
        self._timer.timeout.connect(self.check_alarms)
        self._timer.start(1000)

    def close(self) -> None:
        self._timer.stop()
        self._auto_save.flush()
        self._entries.close()
        self._draft_temp.cleanup()

    @Property("QVariantList", notify=records_changed)
    def records(self) -> list[Entry]:
        return self._records

    def _reload(self) -> None:
        self._entries.reload()
        self._records = self._entries.records
        minute = datetime.now().replace(second=0, microsecond=0)
        self._today = minute.date()
        self._alarms = {}
        for record in self._records:
            if record.get("repeatIndex") and not record["done"]:
                first = datetime.strptime(record["date"], DATE_FORMAT).date()
                day = next_day(first, self._today, record["repeatIndex"])
                if day is not None:
                    record["nextDate"] = day.strftime(DATE_FORMAT)
            moment = next_alarm(record, minute)
            if moment is not None:
                self._alarms[record["uid"]] = moment
        self.records_changed.emit()

    @Slot(str, result="QVariantList")
    def repeats_on(self, day: str) -> list[str]:
        target = datetime.strptime(day, DATE_FORMAT).date()
        matches: list[str] = []
        for record in self._records:
            if not record.get("repeatIndex") or record.get("done"):
                continue
            first = datetime.strptime(record["date"], DATE_FORMAT).date()
            if next_day(first, target, record["repeatIndex"]) == target:
                matches.append(record["uid"])
        return matches

    @Slot()
    def check_alarms(self) -> None:
        now = datetime.now()
        if self._today != now.date():
            self._reload()
        if not any(moment <= now for moment in self._alarms.values()):
            return
        for record in self._records:
            uid = record["uid"]
            moment = self._alarms.get(uid)
            if moment is None or moment > now:
                continue
            try:
                if self._storage.claim_alarm(uid, moment):
                    label = "Событие" if record["kind"] == 1 else "Напоминание"
                    start = "весь день" if record["allDay"] else record["begin"]
                    self.alert.emit(label, record["title"] + " · " + start)
            except Exception:
                logging.exception("Ошибка уведомления")
                self.alert.emit("Ошибка", "Не удалось записать статус уведомления")
            following = next_alarm(record, now + timedelta(seconds=1))
            if following is None:
                del self._alarms[uid]
            else:
                self._alarms[uid] = following

    def _change(self, action: Callable[[], Any]) -> Entry:
        try:
            result = action()
            self._reload()
            return {"value": result}
        except FileNotFoundError:
            return {"error": "Не найдено вложение. Удали его из записи или выбери файл снова."}
        except Exception as error:
            logging.exception("Ошибка работы с записью")
            return {"error": str(error) or "Не удалось изменить запись"}

    @Slot(str, result="QVariantMap")
    def open_entry(self, uid: str) -> Entry:
        return self._change(lambda: self._entries.open_entry(uid))

    @Slot("QVariantMap", result="QVariantMap")
    def save(self, entry: Entry) -> Entry:
        return self._change(lambda: self._save_entry(entry))

    @Slot(str, "QVariantMap", result="QVariantMap")
    def patch(self, uid: str, fields: Entry) -> Entry:
        return self._change(lambda: self._entries.patch(uid, fields))

    @Slot(str, result="QVariantMap")
    def duplicate(self, uid: str) -> Entry:
        return self._change(lambda: self._entries.duplicate(uid))

    @Slot(str, result="QVariantMap")
    def remove(self, uid: str) -> Entry:
        return self._change(lambda: self._entries.remove(uid))

    @Slot(result="QVariantMap")
    def preferences(self) -> Entry:
        return self._storage.preferences()

    @Slot(str, "QVariant")
    def set_preference(self, name: str, value: Any) -> None:
        try:
            self._storage.set_preference(name, value)
        except Exception:
            logging.exception("Ошибка записи настройки")
            self.alert.emit("Настройки", "Не удалось сохранить настройку " + name)

    @Slot(str, result="QVariantMap")
    def begin_draft(self, uid: str) -> Entry:
        if not self._auto_save.flush():
            return {"error": "Не удалось сохранить текущий черновик"}

        try:
            draft = next((
                item for item in self._drafts.load()
                if uid == "*" or str(item.entry_id or "") == uid
            ), None)

            self._auto_save.begin(draft)

            if draft is None:
                return {}

            return {
                "entry": self._restore_files(draft.entry, draft.id),
                "time": draft.updated_at.strftime("%d.%m.%Y %H:%M")
            }

        except Exception as error:
            return {"error": str(error)}

    @Slot("QVariantMap")
    def schedule_draft(self, entry: Entry) -> None:
        self._auto_save.schedule(entry)

    @Slot(result=bool)
    def flush_draft(self) -> bool:
        return self._auto_save.flush()

    @Slot(result=bool)
    def discard_draft(self) -> bool:
        try:
            self._auto_save.discard()
            return True

        except Exception as error:
            self.alert.emit("Черновик", str(error))
            return False

    def _restore_files(self, entry: Entry, draft_id: UUID) -> Entry:
        urls: list[str] = entry.get("files", [])
        mapping: dict[str, str] = {url: url for url in urls}

        for url, data in self._draft_storage.files(draft_id):
            if url not in urls:
                continue

            source: Path = Path.from_uri(url)
            if source.is_relative_to(self._draft_temp.name) and source.is_file():
                continue

            name: str = source.name
            if name in ("", ".", "..") or os.path.isreserved(name):
                raise ValueError("Недопустимое имя вложения")

            folder: Path = Path(self._draft_temp.name) / str(uuid4())
            folder.mkdir()
            path: Path = folder / name
            path.write_bytes(data)
            mapping[url] = QUrl.fromLocalFile(str(path)).toString()

        entry["files"] = [mapping[url] for url in urls]
        remap(entry, mapping)

        return entry

    def _save_entry(self, entry: Entry) -> str:
        if entry.get("files"):
            for draft in self._drafts.load():
                if str(draft.entry_id or "") == entry["uid"]:
                    self._restore_files(entry, draft.id)
                    break

        return self._entries.save(entry)
