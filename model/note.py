from datetime import datetime
from uuid import UUID, uuid4

from attrs import frozen, evolve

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

    _html: str = ""
    _color: str = "#b5a6f0"
    _pinned: bool = False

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

    @property
    def html(self) -> str:
        return self._html

    @property
    def color(self) -> str:
        return self._color

    @property
    def pinned(self) -> bool:
        return self._pinned

    def with_title(self, title: str) -> "Note":
        return evolve(self, title=title, updated_at=datetime.now())

    def with_text(self, text: str) -> "Note":
        return evolve(self, text=text, html="", updated_at=datetime.now())

    def with_content(self, text: str, html: str) -> "Note":
        return evolve(self, text=text, html=html, updated_at=datetime.now())

    def with_color(self, color: str) -> "Note":
        return evolve(self, color=color, updated_at=datetime.now())

    def with_pinned(self, pinned: bool) -> "Note":
        return evolve(self, pinned=pinned, updated_at=datetime.now())
