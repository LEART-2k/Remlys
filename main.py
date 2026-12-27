import sys

from contextlib import closing
from pathlib import Path

from PySide6.QtGui import QWindow
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication

from view.export.pdf_export import PdfExport
from application import Application
from view.qml_view import QmlView
from view.system_tray import SystemTray, make_icon
from viewmodel.notes_view_model import NotesViewModel
from viewmodel.notifications import NoticeScreens


def main() -> int:
    root: Path = Path(__file__).resolve().parent
    qml: Path = root / "view" / "qml"

    app: QApplication = QApplication(sys.argv)

    app.setApplicationName("Remlys")
    app.setApplicationVersion("1.0-beta")
    app.setWindowIcon(make_icon(qml / "assets"))

    with closing(Application.make(root / "data" / "remlys.db")) as application:
        with closing(NotesViewModel(application)) as model:
            engine: QQmlApplicationEngine = QQmlApplicationEngine()

            view: QmlView = QmlView(engine)

            view.set_context_property("notesViewModel", model)
            exporter = PdfExport(app)
            view.set_context_property("pdfExport", exporter)
            screens = NoticeScreens(app)
            view.set_context_property("noticeScreens", screens)
            view.load(qml / "App.qml")

            window: QWindow = engine.rootObjects()[0]

            tray: SystemTray = SystemTray(window, model.flush_draft)
            model.bind_tray(tray)
            tray.start()

            app.aboutToQuit.connect(tray.hide)

            return app.exec()


if __name__ == "__main__":
    sys.exit(main())
