"""Маршрутизация уведомлений Remlys и работа с Windows Runtime."""
import ctypes
import heapq
import json
import logging
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta
from pathlib import Path
from typing import Any
from xml.sax.saxutils import escape

from PySide6.QtCore import QObject, Property, Signal
from PySide6.QtGui import QGuiApplication, QScreen

from model.schedule import next_alarm


APP_ID = "BBBWStudio.Remlys"
LIMIT = 256
Row = dict[str, Any]


class NoticeScreens(QObject):
    changed = Signal()

    def __init__(self, app: QGuiApplication) -> None:
        super().__init__(app)
        self._app = app
        app.screenAdded.connect(self._watch)
        app.screenRemoved.connect(lambda *_: self.changed.emit())
        for screen in app.screens():
            self._watch(screen)

    def _watch(self, screen: QScreen) -> None:
        screen.availableGeometryChanged.connect(lambda *_: self.changed.emit())
        screen.geometryChanged.connect(lambda *_: self.changed.emit())
        self.changed.emit()

    @Property("QVariantMap", notify=changed)
    def areas(self) -> Row:
        return {screen.name(): screen.availableGeometry() for screen in self._app.screens()}


def allowed(prefs: Row, at: datetime, live: bool = True) -> bool:
    if not prefs.get("notice.activeNotices", True):
        return False
    if prefs.get("notice.quiet"):
        start = prefs.get("notice.startTime", "22:00")
        end = prefs.get("notice.endTime", "08:00")
        clock = at.strftime("%H:%M")
        if (start <= clock < end if start < end else clock >= start or clock < end):
            return False
    if live and sys.platform == "win32" and prefs.get("notice.games", True):
        state = ctypes.c_int()
        if ctypes.windll.shell32.SHQueryUserNotificationState(ctypes.byref(state)) == 0:
            if state.value in (3, 4):
                return False
    return True


def alarm_time(row: Row, since: datetime) -> datetime | None:
    if row.get("done") or row.get("deletedAt"):
        return None
    if row.get("snoozedUntil"):
        at = datetime.fromisoformat(row["snoozedUntil"])
        if at >= since:
            return at
    return next_alarm(row, since)


def describe(row: Row, moment: datetime) -> tuple[str, str]:
    if row["kind"] == 2:
        return row["title"], "Напоминание · " + moment.strftime("%H:%M")
    when = "Весь день" if row["allDay"] else "Начало в " + row["begin"]
    if row.get("location"):
        when += " · " + row["location"]
    return row["title"], when


def _xml(heading: str, body: str, muted: bool) -> str:
    def clean(value: str) -> str:
        return escape("".join(c for c in value if c.isprintable())[:220])

    audio = '<audio silent="true"/>' if muted else ""
    return ('<toast><visual><binding template="ToastGeneric">'
            f'<text>{clean(heading)}</text><text>{clean(body)}</text>'
            f'</binding></visual>{audio}</toast>')


def upcoming(rows: list[Row], prefs: Row, now: datetime) -> list[Row]:
    """Ближайшие уведомления на время полного выхода, в хронологическом порядке."""
    if not prefs.get("notice.activeNotices", True) or prefs.get("notice.mode", 3) == 1:
        return []
    heap: list[tuple[datetime, int]] = []
    for index, row in enumerate(rows):
        if not row.get("kind"):
            continue
        moment = alarm_time(row, now)
        if moment:
            heapq.heappush(heap, (moment, index))
    result: list[Row] = []
    # У записи с повтором время дня постоянно. Пропущенная из-за тихих
    # часов серия не должна приводить к бесконечному поиску.
    while heap and len(result) < LIMIT:
        moment, index = heapq.heappop(heap)
        row = rows[index]
        permitted = allowed(prefs, moment, live=False)
        if permitted:
            title, text = describe(row, moment)
            result.append({"uid": row.get("uid", ""), "at": int(moment.timestamp()), "id": f"rm{len(result):04d}",
                           "xml": _xml(title, text, not prefs.get("notice.sound", True))})
        if row.get("repeatIndex") and (permitted or moment.isoformat() == row.get("snoozedUntil")):
            following = next_alarm(row, moment + timedelta(seconds=1))
            if following:
                heapq.heappush(heap, (following, index))
    return result


# Постоянный текст программы. Содержимое записей поступает только через stdin.
_WINDOWS = r"""
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$p = [Console]::In.ReadToEnd() | ConvertFrom-Json
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications,ContentType=WindowsRuntime] > $null
[Windows.UI.Notifications.ScheduledToastNotification, Windows.UI.Notifications,ContentType=WindowsRuntime] > $null
[Windows.UI.Notifications.ToastNotification, Windows.UI.Notifications,ContentType=WindowsRuntime] > $null
[Windows.Data.Xml.Dom.XmlDocument,Windows.Data.Xml.Dom.XmlDocument,ContentType=WindowsRuntime] > $null
$n=[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($p.app)
if ($p.operation -eq 'sync') {
    foreach ($old in @($n.GetScheduledToastNotifications())) {
        if ($old.Id -match '^rm[0-9]{4}$') { $n.RemoveFromSchedule($old) }
    }
}
foreach ($item in $p.items) {
    $doc=[Windows.Data.Xml.Dom.XmlDocument]::new()
    $doc.LoadXml([string]$item.xml)
    if ($item.at) {
        $when=[DateTimeOffset]::FromUnixTimeSeconds([long]$item.at)
        if ($when -gt [DateTimeOffset]::Now.AddSeconds(1)) {
            $s=[Windows.UI.Notifications.ScheduledToastNotification]::new($doc,$when)
            $s.Id=$item.id
            $n.AddToSchedule($s)
            continue
        }
    }
    $t=[Windows.UI.Notifications.ToastNotification]::new($doc)
    $t.SuppressPopup=[bool]$item.silent
    $n.Show($t)
}
Write-Output 'OK'
"""


def _send(operation: str, items: list[Row], app_id: str = APP_ID) -> None:
    host = Path(os.environ["SystemRoot"]) / "System32/WindowsPowerShell/v1.0/powershell.exe"
    payload = json.dumps({"app": app_id, "operation": operation, "items": items})
    result = subprocess.run(
        [str(host), "-NoLogo", "-NoProfile", "-NonInteractive", "-Command", _WINDOWS],
        input=payload, capture_output=True, timeout=30, encoding="utf-8", errors="replace",
        creationflags=subprocess.CREATE_NO_WINDOW,
    )
    if result.returncode or "OK" not in result.stdout:
        raise OSError(result.stderr[:450] or "Windows не приняла уведомление")


class WindowsNotices(QObject):
    failed = Signal(str, str, str, bool)

    def __init__(self, parent: QObject) -> None:
        super().__init__(parent)
        self._pool = ThreadPoolExecutor(max_workers=1, thread_name_prefix="Remlys")
        self._enabled = sys.platform == "win32" and QGuiApplication.platformName() == "windows"
        if self._enabled:
            self._pool.submit(self._initialize)

    def _initialize(self) -> None:
        import winreg
        try:
            # Имя отправителя в настройках уведомлений текущего пользователя.
            with winreg.CreateKey(winreg.HKEY_CURRENT_USER,
                                  "Software\\Classes\\AppUserModelId\\" + APP_ID) as key:
                winreg.SetValueEx(key, "DisplayName", 0, winreg.REG_SZ, "Remlys")
        except OSError:
            logging.exception("Не удалось зарегистрировать отправителя Remlys")
        try:
            _send("sync", [])
        except Exception:
            logging.exception("Не удалось очистить расписание Windows")

    def send(self, uid: str, title: str, text: str, silent: bool, prefs: Row) -> None:
        combined = prefs.get("notice.mode") == 2
        muted = silent or not prefs.get("notice.sound", True) or (
            combined and prefs.get("notice.singleSound", True)
        )

        def deliver() -> None:
            try:
                if not self._enabled:
                    raise OSError("Недоступен системный канал Windows")
                _send("show", [{"xml": _xml(title, text, muted), "silent": silent}])
            except Exception:
                logging.exception("Не удалось отправить уведомление Windows")
                self.failed.emit(uid, title, text, not combined and not silent)

        self._pool.submit(deliver)

    def finish(self, rows: list[Row], prefs: Row) -> list[list[Any]]:
        self._pool.shutdown(wait=True)
        if not self._enabled:
            return []
        try:
            items = upcoming(rows, prefs, datetime.now())
            if items:
                _send("sync", items)
            return [[item["uid"], item["at"]] for item in items]
        except Exception:
            logging.exception("Не удалось передать расписание Windows")
            return []
