from copy import deepcopy
from datetime import datetime
from typing import Any
from uuid import UUID, uuid4

from attrs import frozen
import model.protocols as proto


@frozen
class Draft(proto.Draft):
    @classmethod
    def make(cls, entry: dict[str, Any]) -> "Draft":
        return cls(
            uuid4(),
            deepcopy(entry),
            datetime.now()
        )

    _id: UUID
    _entry: dict[str, Any]
    _updated_at: datetime

    @property
    def id(self) -> UUID:
        return self._id

    @property
    def entry_id(self) -> UUID | None:
        uid: str = self._entry.get("uid", "")

        return UUID(uid) if uid else None

    @property
    def entry(self) -> dict[str, Any]:
        return deepcopy(self._entry)

    @property
    def updated_at(self) -> datetime:
        return self._updated_at

    def update(self, entry: dict[str, Any]) -> "Draft":
        return Draft(
            self._id,
            deepcopy(entry),
            datetime.now()
        )
