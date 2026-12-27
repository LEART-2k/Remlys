import base64
import logging
import os

from datetime import datetime, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Any, Callable
from uuid import UUID, uuid4

from PySide6.QtCore import QIODevice, QSaveFile, QObject, Property, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QImageReader
from PySide6.QtWidgets import QSystemTrayIcon

from application import Application
from viewmodel.notifications import WindowsNotices, allowed, alarm_time, describe
from model.schedule import DATE_FORMAT, next_day
from viewmodel.auto_save import AutoSave
from viewmodel.draft_service import DraftService
from viewmodel.entry_service import Entry, EntryService, remap


class NotesViewModel(QObject):
    records_changed = Signal()
    alert = Signal(str, str)
    reminder = Signal(str, str, str)
    nativeFailed = Signal(str, str, str, bool)
    dismissRequested = Signal(str)

    def __init__(self, application: Application) -> None:
        super().__init__()
        self._app = application
        self._windows = WindowsNotices(self)
        self._tray: QSystemTrayIcon | None = None
        self._windows.failed.connect(self._fallback)
        self._deleted: list[Entry] = []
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
        # Если программа вернулась в минуту системного показа, не повторять его.
        queued = self._storage.preferences().get("notice.handoff", [])
        now = datetime.now().timestamp()
        for uid, stamp in queued:
            if 0 <= now - stamp < 60:
                self._storage.claim_alarm(uid, datetime.fromtimestamp(stamp))
        if queued:
            self._storage.set_preference("notice.handoff", [])
        self._reload()
        self._timer = QTimer(self)
        self._timer.timeout.connect(self.check_alarms)
        self._timer.start(1000)

    def close(self) -> None:
        self._timer.stop()
        self._auto_save.flush()
        queued = self._windows.finish(self._records, self._storage.preferences())
        if queued:
            self._storage.set_preference("notice.handoff", queued)
        self._entries.close()
        self._draft_temp.cleanup()

    @Property("QVariantList", notify=records_changed)
    def records(self) -> list[Entry]:
        return self._records

    def _reload(self) -> None:
        self._entries.reload()
        rows = self._entries.records
        self._records = [item for item in rows if not item.get("deletedAt")]
        self._deleted = sorted(
            (item for item in rows if item.get("deletedAt")),
            key=lambda row: row["deletedAt"], reverse=True
        )
        minute = datetime.now().replace(second=0, microsecond=0)
        self._today = minute.date()
        self._alarms = {}
        for record in self._records:
            if record.get("repeatIndex") and not record["done"]:
                first = datetime.strptime(record["date"], DATE_FORMAT).date()
                day = next_day(first, self._today, record["repeatIndex"])
                if day is not None:
                    record["nextDate"] = day.strftime(DATE_FORMAT)
            moment = alarm_time(record, minute)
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
                    if allowed(self._storage.preferences(), now):
                        self.reminder.emit(uid, *describe(record, moment))
            except Exception:
                logging.exception("Ошибка уведомления")
                self.alert.emit("Ошибка", "Не удалось записать статус уведомления")
            following = alarm_time(record, now + timedelta(seconds=1))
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

    @Slot(QUrl, QUrl, result="QVariantMap")
    def save_attachment(self, source: QUrl, target: QUrl) -> Entry:
        if not source.isLocalFile() or not target.isLocalFile():
            return {"error": "Выбери файл на компьютере"}
        output = QSaveFile(target.toLocalFile())
        try:
            with Path(source.toLocalFile()).open("rb") as stream:
                if not output.open(QIODevice.OpenModeFlag.WriteOnly):
                    raise OSError(output.errorString())
                while chunk := stream.read(1024 * 1024):
                    if output.write(chunk) != len(chunk):
                        raise OSError(output.errorString())
            if not output.commit():
                raise OSError(output.errorString())
            return {"value": True}
        except OSError as error:
            if output.isOpen():
                output.cancelWriting()
            return {"error": f"Не удалось сохранить вложение. {error}"}

    @Slot("QVariantList", result="QVariantMap")
    def export_rows(self, ids: list[str]) -> Entry:
        try:
            return {"value": self._entries.export_rows(ids)}
        except Exception as error:
            logging.exception("Ошибка подготовки экспорта")
            return {"error": str(error) or "Не удалось прочитать записи"}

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
        if not any(row["uid"] == uid for row in self._deleted):
            return {"error": "Сначала перемести запись в удалённые"}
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
                if (uid == "*" or str(item.entry_id or "") == uid)
                and not any(str(item.entry_id) == row["uid"] for row in self._deleted)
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

    @Property("QVariantList", notify=records_changed)
    def deleted(self) -> list[Entry]:
        return self._deleted

    @Slot(str, result="QVariantMap")
    def trash(self, uid: str) -> Entry:
        result = self.patch(uid, {"deletedAt": int(datetime.now().timestamp() * 1000)})
        if "error" not in result:
            self.dismissRequested.emit(uid)
        return result

    @Slot(str, result="QVariantMap")
    def restore(self, uid: str) -> Entry:
        return self.patch(uid, {"deletedAt": None, "hiddenRecent": False,
                                "recentAt": int(datetime.now().timestamp() * 1000)})

    @Slot(int, result="QVariantMap")
    def purge_expired(self, days: int) -> Entry:
        if not 1 <= days <= 30:
            return {"error": "Проверь срок хранения"}

        def purge() -> None:
            cutoff = (datetime.now().timestamp() - days * 86400) * 1000
            with self._app.edit_notes():
                for item in self._deleted:
                    if item["deletedAt"] <= cutoff:
                        self._entries.remove(item["uid"])
                        self._entries.reload()

        return self._change(purge)

    @Slot(str, result="QVariantMap")
    def photo(self, url: str) -> Entry:
        try:
            source = QUrl(url)
            if not source.isLocalFile() or source.host():
                raise ValueError("Выбери изображение на этом компьютере")
            path = Path(source.toLocalFile())
            kind = bytes(QImageReader.imageFormat(str(path))).decode("ascii").lower()
            if kind not in {"png", "jpg", "jpeg", "gif", "webp", "bmp", "avif", "tiff", "heic"}:
                raise ValueError("Не удалось прочитать изображение")
            kind = "jpeg" if kind == "jpg" else kind
            data = base64.b64encode(path.read_bytes()).decode("ascii")
            return {"value": f"data:image/{kind};base64,{data}"}
        except (OSError, ValueError) as error:
            return {"error": str(error)}

    @Slot(str, str, int)
    def notice_action(self, uid: str, action: str, minutes: int) -> None:
        row = next((r for r in self._records if r["uid"] == uid), None)
        if not row or action not in ("done", "snooze"):
            return
        fields: Entry = {}
        if action == "done":
            fields = {"done": True}
        elif minutes in (5, 10, 30, 60):
            due = datetime.now().replace(second=0, microsecond=0) + timedelta(minutes=minutes)
            if row["kind"] == 2 and not row["repeatIndex"]:
                fields = {"date": due.strftime(DATE_FORMAT), "begin": due.strftime("%H:%M")}
            else:
                fields = {"snoozedUntil": due.isoformat()}
        if fields:
            result = self.patch(uid, fields)
            if "error" in result:
                self.alert.emit("Напоминание", result["error"])

    @Slot(str, str, str, bool)
    def native_notice(self, uid: str, heading: str, body: str, silent: bool) -> None:
        self._windows.send(uid, heading, body, silent, self._storage.preferences())

    def bind_tray(self, tray: QSystemTrayIcon) -> None:
        self._tray = tray

    @Slot(str, str, str, bool)
    def _fallback(self, uid: str, heading: str, body: str, show: bool) -> None:
        if show and self._tray and self._tray.isVisible() and self._tray.supportsMessages():
            if self._storage.preferences().get("notice.sound", True):
                self._tray.showMessage(heading, body, QSystemTrayIcon.MessageIcon.Information, 6000)
                show = False
        self.nativeFailed.emit(uid, heading, body, show)
