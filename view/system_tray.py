from pathlib import Path
from typing import Callable

from PySide6.QtCore import QEvent, QObject, Qt
from PySide6.QtGui import QColor, QIcon, QPainter, QPixmap, QWindow
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon


def make_icon(assets: Path) -> QIcon:
    icon: QIcon = QIcon(str(assets / "remlys.ico"))

    if not icon.pixmap(32, 32).isNull():
        return icon

    image: QPixmap = QPixmap(
        str(assets / "editorIcons" / "notes.png")
    )

    canvas: QPixmap = QPixmap(64, 64)
    canvas.fill(Qt.GlobalColor.transparent)

    with QPainter(canvas) as painter:
        painter.setRenderHint(QPainter.RenderHint.Antialiasing)
        painter.setRenderHint(QPainter.RenderHint.SmoothPixmapTransform)
        painter.setPen(Qt.PenStyle.NoPen)
        painter.setBrush(QColor("#c6b5ff"))
        painter.drawRoundedRect(1, 1, 62, 62, 15, 15)
        painter.drawPixmap(9, 9, 46, 46, image)

    return QIcon(canvas)


class SystemTray(QSystemTrayIcon):
    def __init__(
        self,
        window: QWindow,
        flush_draft: Callable[[], bool]
    ) -> None:
        super().__init__(window.icon(), window)

        self._window: QWindow = window
        self._flush_draft: Callable[[], bool] = flush_draft
        self._menu: QMenu = QMenu()

        self._menu.addAction("Открыть Remlys", self._open)
        self._menu.addSeparator()
        self._menu.addAction("Выйти", self._quit)

        self.setContextMenu(self._menu)
        self.setToolTip("Remlys")
        self.activated.connect(self._activate)

    def start(self) -> None:
        if not self.isSystemTrayAvailable() or self.icon().isNull():
            return

        self.show()

        QApplication.setQuitOnLastWindowClosed(False)

        self._window.installEventFilter(self)

    def eventFilter(self, watched: QObject, event: QEvent) -> bool:
        if watched is self._window and event.type() == QEvent.Type.Close:
            if QApplication.instance().isSavingSession():
                return False

            if not self.isSystemTrayAvailable() or not self.isVisible():
                QApplication.setQuitOnLastWindowClosed(True)
                return False

            event.ignore()

            if self._flush_draft():
                self._window.hide()

            return True

        return super().eventFilter(watched, event)

    def _activate(self, reason: QSystemTrayIcon.ActivationReason) -> None:
        if reason in (
            QSystemTrayIcon.ActivationReason.Trigger,
            QSystemTrayIcon.ActivationReason.DoubleClick
        ):
            self._open()

    def _open(self) -> None:
        if self._window.windowState() == Qt.WindowState.WindowMinimized:
            self._window.showNormal()
        else:
            self._window.show()

        self._window.raise_()
        self._window.requestActivate()

    def _quit(self) -> None:
        if not self._flush_draft():
            self._open()
            return

        self._window.removeEventFilter(self)
        self.hide()

        QApplication.quit()
