import sys

from contextlib import closing
from pathlib import Path

from PySide6.QtGui import QGuiApplication

from application import Application
from view.qml_view import QmlView
from viewmodel.notes_view_model import NotesViewModel


def main() -> int:
    root: Path = Path(__file__).resolve().parent

    qt_application: QGuiApplication = QGuiApplication(sys.argv)

    qt_application.setApplicationName("Remlys")
    qt_application.setApplicationVersion("0.1.0")

    with closing(Application.make(root / "data" / "remlys.db")) as application:
        view: QmlView = QmlView()

        notes_view_model: NotesViewModel = NotesViewModel(application.notes)

        view.set_context_property("notesViewModel", notes_view_model)

        view.load(root / "view" / "qml" / "App.qml")

        return qt_application.exec()


if __name__ == "__main__":
    sys.exit(main())


# print("hello world")
# print("hello world")
# print("burmalda")
