from abc import ABC, abstractmethod
from datetime import datetime
from uuid import UUID
from typing import Iterator
from observer import OnEventSubscriber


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

    @abstractmethod
    def with_title(self, title: str) -> "Note":
        ...

    @abstractmethod
    def with_text(self, text: str) -> "Note":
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
    def create(self, title: str, text: str) -> Note:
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
    def delete(self, note_id: UUID) -> None:
        ...

    @abstractmethod
    def search(self, query: str) -> Iterator[Note]:
        ...