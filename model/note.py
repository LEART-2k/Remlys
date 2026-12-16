from datetime import datetime
from uuid import UUID, uuid4

from attrs import frozen
import model.protocols as proto


@frozen
class Note(proto.Note):
    @classmethod
    def make(cls, title: str, text: str) -> "Note":
        now: datetime = datetime.now()

        return cls(uuid4(), title, text, now, now)

    _id: UUID
    _title: str
    _text: str
    _created_at: datetime
    _updated_at: datetime

    @property
    def id(self) -> UUID:
        return self._id

    @property
    def title(self) -> str:
        return self._title

    @property
    def text(self) -> str:
        return self._text

    @property
    def created_at(self) -> datetime:
        return self._created_at

    @property
    def updated_at(self) -> datetime:
        return self._updated_at

    def with_title(self, title: str) -> "Note":
        return type(self)(
            self.id,
            title,
            self.text,
            self.created_at,
            datetime.now()
        )

    def with_text(self, text: str) -> "Note":
        return type(self)(
            self.id,
            self.title,
            text,
            self.created_at,
            datetime.now()
        )
