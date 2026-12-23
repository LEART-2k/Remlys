from abc import ABC, abstractmethod
from datetime import datetime
from uuid import UUID
from typing import Any, Iterator
from observer import OnEventSubscriber
from pathlib import Path


class Note(ABC):
    @property
    @abstractmethod
    def id(self) -> UUID:
        ...

    @property
    @abstractmethod
    def title(self) -> str:
        ...

    @property
    @abstractmethod
    def text(self) -> str:
        ...

    @property
    @abstractmethod
    def created_at(self) -> datetime:
        ...

    @property
    @abstractmethod
    def updated_at(self) -> datetime:
        ...

    @property
    @abstractmethod
    def html(self) -> str:
        ...

    @property
    @abstractmethod
    def color(self) -> str:
        ...

    @property
    @abstractmethod
    def pinned(self) -> bool:
        ...

    @abstractmethod
    def with_title(self, title: str) -> "Note":
        ...

    @abstractmethod
    def with_text(self, text: str) -> "Note":
        ...

    @abstractmethod
    def with_content(self, text: str, html: str) -> "Note":
        ...

    @abstractmethod
    def with_color(self, color: str) -> "Note":
        ...

    @abstractmethod
    def with_pinned(self, pinned: bool) -> "Note":
        ...


class Notes(ABC):
    @property
    @abstractmethod
    def note_was_created(self) -> OnEventSubscriber[Note, None]:
        ...

    @property
    @abstractmethod
    def note_was_changed(self) -> OnEventSubscriber[Note, None]:
        ...

    @property
    @abstractmethod
    def note_was_deleted(self) -> OnEventSubscriber[Note, None]:
        ...

    @abstractmethod
    def __iter__(self) -> Iterator[Note]:
        ...

    @abstractmethod
    def __len__(self) -> int:
        ...

    @abstractmethod
    def create(
        self,
        title: str,
        text: str,
        html: str = "",
        color: str = "#b5a6f0",
        pinned: bool = False
    ) -> Note:
        ...

    @abstractmethod
    def get(self, note_id: UUID) -> Note:
        ...

    @abstractmethod
    def change_title(self, note_id: UUID, title: str) -> None:
        ...

    @abstractmethod
    def change_text(self, note_id: UUID, text: str) -> None:
        ...

    @abstractmethod
    def change_content(self, note_id: UUID, text: str, html: str) -> None:
        ...

    @abstractmethod
    def change_color(self, note_id: UUID, color: str) -> None:
        ...

    @abstractmethod
    def change_pinned(self, note_id: UUID, pinned: bool) -> None:
        ...

    @abstractmethod
    def update(
        self,
        note_id: UUID,
        title: str,
        text: str,
        html: str,
        color: str,
        pinned: bool
    ) -> None:
        ...

    @abstractmethod
    def delete(self, note_id: UUID) -> None:
        ...

    @abstractmethod
    def search(self, query: str) -> Iterator[Note]:
        ...


class Attachment(ABC):
    @property
    @abstractmethod
    def id(self) -> UUID:
        ...

    @property
    @abstractmethod
    def note_id(self) -> UUID:
        ...

    @property
    @abstractmethod
    def name(self) -> str:
        ...

    @property
    @abstractmethod
    def data(self) -> bytes:
        ...

    @property
    @abstractmethod
    def created_at(self) -> datetime:
        ...

    @property
    @abstractmethod
    def size(self) -> int:
        ...

    @property
    @abstractmethod
    def extension(self) -> str:
        ...


class Attachments(ABC):
    @property
    @abstractmethod
    def note_id(self) -> UUID:
        ...

    @property
    @abstractmethod
    def attachment_was_added(self) -> OnEventSubscriber[Attachment, None]:
        ...

    @property
    @abstractmethod
    def attachment_was_deleted(self) -> OnEventSubscriber[UUID, None]:
        ...

    @property
    @abstractmethod
    def total_size(self) -> int:
        ...

    @abstractmethod
    def __iter__(self) -> Iterator[Attachment]:
        ...

    @abstractmethod
    def __len__(self) -> int:
        ...

    @abstractmethod
    def add(self, path: Path) -> Attachment:
        ...

    @abstractmethod
    def get(self, attachment_id: UUID) -> Attachment:
        ...

    @abstractmethod
    def delete(self, attachment_id: UUID) -> None:
        ...


class Draft(ABC):
    @property
    @abstractmethod
    def id(self) -> UUID:
        ...

    @property
    @abstractmethod
    def entry_id(self) -> UUID | None:
        ...

    @property
    @abstractmethod
    def entry(self) -> dict[str, Any]:
        ...

    @property
    @abstractmethod
    def updated_at(self) -> datetime:
        ...

    @abstractmethod
    def update(self, entry: dict[str, Any]) -> "Draft":
        ...
