from pathlib import Path

from attrs import frozen, field
from PySide6.QtCore import QObject, QUrl
from PySide6.QtQml import QQmlApplicationEngine


@frozen
class QmlView:
    _engine: QQmlApplicationEngine = field(factory=QQmlApplicationEngine)

    def set_context_property(self, name: str, value: QObject) -> None:
        self._engine.rootContext().setContextProperty(name, value)

    def load(self, path: Path) -> None:
        if not path.is_file():
            raise FileNotFoundError(path)

        self._engine.load(QUrl.fromLocalFile(str(path.resolve())))

        if not self._engine.rootObjects():
            raise RuntimeError(f"Не удалось загрузить интерфейс: {path}")
