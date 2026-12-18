from datetime import datetime
from pathlib import Path
from uuid import UUID, uuid4
from attrs import frozen, field
import model.protocols as proto

@frozen
class Attachment(proto.Attachment):
    @classmethod
    def make(cls, note_id: UUID, path: Path) -> "Attachment":
        return cls(
            uuid4(),
            note_id,
            path.name,
            path.read_bytes(),
            datetime.now()
        )

    _id: UUID
    _note_id: UUID
    _name: str
    _data: bytes = field(repr=False)
    _created_at: datetime

    @property
    def id(self) -> UUID:
        return self._id

    @property
    def note_id(self) -> UUID:
        return self._note_id

    @property
    def name(self) -> str:
        return self._name

    @property
    def data(self) -> bytes:
        return self._data

    @property
    def created_at(self) -> datetime:
        return self._created_at

    @property
    def size(self) -> int:
        return len(self._data)

    @property
    def extension(self) -> str:
        return Path(self._name).suffix.lower()
