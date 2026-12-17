from typing import Iterable, Iterator
from uuid import UUID

from attrs import frozen, field

import model.protocols as proto
from model.note import Note
from observer import Event, OnEventSubscriber


@frozen
class Notes(proto.Notes):
    @classmethod
    def make(cls, notes: Iterable[proto.Note]) -> "Notes":
        return cls({note.id: note for note in notes})

    _notes: dict[UUID, proto.Note] = field(factory=dict)
    _note_was_created: Event[proto.Note, None] = field(factory=Event)
    _note_was_changed: Event[proto.Note, None] = field(factory=Event)
    _note_was_deleted: Event[proto.Note, None] = field(factory=Event)

    @property
    def note_was_created(self) -> OnEventSubscriber[proto.Note, None]:
        return self._note_was_created.subscriber

    @property
    def note_was_changed(self) -> OnEventSubscriber[proto.Note, None]:
        return self._note_was_changed.subscriber

    @property
    def note_was_deleted(self) -> OnEventSubscriber[proto.Note, None]:
        return self._note_was_deleted.subscriber

    def __iter__(self) -> Iterator[proto.Note]:
        return iter(self._notes.values())

    def __len__(self) -> int:
        return len(self._notes)

    def create(self, title: str, text: str) -> proto.Note:
        note: Note = Note.make(title, text)
        self._notes[note.id] = note
        self._note_was_created.invoke(note)
        return note

    def get(self, note_id: UUID) -> proto.Note:
        return self._notes[note_id]

    def change_title(self, note_id: UUID, title: str) -> None:
        note: proto.Note = self.get(note_id).with_title(title)
        self._notes[note_id] = note
        self._note_was_changed.invoke(note)

    def change_text(self, note_id: UUID, text: str) -> None:
        note: proto.Note = self.get(note_id).with_text(text)
        self._notes[note_id] = note
        self._note_was_changed.invoke(note)

    def delete(self, note_id: UUID) -> None:
        note: proto.Note = self._notes.pop(note_id)
        self._note_was_deleted.invoke(note)

    def search(self, query: str) -> Iterator[proto.Note]:
        query = query.strip().casefold()

        for note in self:
            if query in note.title.casefold() or query in note.text.casefold():
                yield note
