from copy import deepcopy
from typing import Any

from PySide6.QtCore import QObject, QTimer, Signal

import model.protocols as proto
from viewmodel.draft_service import DraftService


class AutoSave(QObject):
    failed = Signal(str)

    def __init__(self, service: DraftService) -> None:
        super().__init__()

        self._service = service
        self._draft: proto.Draft | None = None
        self._pending: dict[str, Any] | None = None

        self._timer = QTimer(self)
        self._timer.setSingleShot(True)
        self._timer.setInterval(2000)
        self._timer.timeout.connect(self.flush)

    def begin(self, draft: proto.Draft | None = None) -> bool:
        if not self.flush():
            return False

        self._draft = draft

        return True

    def schedule(self, entry: dict[str, Any]) -> None:
        self._pending = deepcopy(entry)

        self._timer.start()

    def flush(self) -> bool:
        self._timer.stop()

        if self._pending is None:
            return True

        try:
            self._draft = self._service.save(
                self._pending,
                self._draft
            )

        except Exception as error:
            self.failed.emit(str(error))

            return False

        self._pending = None

        return True

    def discard(self) -> None:
        self._timer.stop()

        if self._draft is not None:
            self._service.delete(self._draft.id)

        self._draft = None
        self._pending = None
