import os
import sys
from contextlib import ExitStack, closing
from pathlib import Path
from tempfile import TemporaryDirectory

from PySide6.QtCore import QLockFile, QObject, QStandardPaths, QTimer, QUrl
from PySide6.QtGui import QWindow
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication, QMessageBox

from application import Application
from view.export.pdf_export import PdfExport
from view.qml_view import QmlView
from view.system_tray import SystemTray, make_icon
from viewmodel.notes_view_model import NotesViewModel
from viewmodel.notifications import NoticeScreens


def _database_path(root: Path) -> Path:
    if getattr(sys, "frozen", False):
        folder = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.AppLocalDataLocation)
        if not folder:
            raise OSError("Не удалось определить папку данных Remlys")
        return Path(folder) / "remlys.db"
    return root / "data" / "remlys.db"


def _check_startup(window: QWindow, exporter: PdfExport, folder: Path) -> int:
    for name in ("editorOverlay", "exportSheet", "notificationSettings", "welcomeTour"):
        if window.findChild(QObject, name) is None:
            return 2
    for fmt in ("pdf", "docx", "html", "txt"):
        result = exporter.prepare({"title": "Проверка", "plain": "Remlys"}, {"format": fmt})
        path = folder / f"test.{fmt}"
        if result.get("error") or exporter.save(QUrl.fromLocalFile(str(path))):
            return 3
        if not path.stat().st_size:
            return 4
    return 0


def main() -> int:
    root = Path(__file__).resolve().parent
    qml = root / "view" / "qml"
    testing = "--self-test" in sys.argv
    if testing:
        os.environ["QT_QPA_PLATFORM"] = "offscreen"
        os.environ["QT_QUICK_BACKEND"] = "software"

    app = QApplication(sys.argv)
    app.setApplicationName("Remlys")
    app.setApplicationVersion("1.0-beta")
    app.setWindowIcon(make_icon(qml / "assets"))

    with ExitStack() as stack:
        if testing:
            database = Path(stack.enter_context(TemporaryDirectory())) / "remlys.db"
        else:
            database = _database_path(root)
            database.parent.mkdir(parents=True, exist_ok=True)
            lock = QLockFile(str(database) + ".lock")
            lock.setStaleLockTime(0)
            if not lock.tryLock(0):
                QMessageBox.warning(None, "Remlys", "База занята или недоступна. Проверь значок Remlys в трее и права на папку данных.")
                return 1
            stack.callback(lock.unlock)

        application = stack.enter_context(closing(Application.make(database)))
        model = stack.enter_context(closing(NotesViewModel(application)))
        engine = QQmlApplicationEngine()
        view = QmlView(engine)
        exporter = PdfExport(app)
        screens = NoticeScreens(app)
        view.set_context_property("notesViewModel", model)
        view.set_context_property("pdfExport", exporter)
        view.set_context_property("noticeScreens", screens)
        view.load(qml / "App.qml")
        window: QWindow = engine.rootObjects()[0]
        if testing:
            QTimer.singleShot(500, lambda: app.exit(_check_startup(window, exporter, database.parent)))
        else:
            tray = SystemTray(window, model.flush_draft)
            model.bind_tray(tray)
            tray.start()
            app.aboutToQuit.connect(tray.hide)
        return app.exec()


if __name__ == "__main__":
    sys.exit(main())
