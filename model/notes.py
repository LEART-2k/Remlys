from typing import Iterable, Iterator
from uuid import UUID

from attrs import frozen, field, evolve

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
        return iter(sorted(
            self._notes.values(),
            key=lambda note: (note.pinned, note.updated_at),
            reverse=True
        ))

    def __len__(self) -> int:
        return len(self._notes)

    def create(
        self,
        title: str,
        text: str,
        html: str = "",
        color: str = "#b5a6f0",
        pinned: bool = False
    ) -> proto.Note:
        note: Note = evolve(
            Note.make(title, text),
            html=html,
            color=color,
            pinned=pinned
        )

        self._notes[note.id] = note
        self._note_was_created.invoke(note)

        return note

    def get(self, note_id: UUID) -> proto.Note:
        return self._notes[note_id]

    def change_title(self, note_id: UUID, title: str) -> None:
        self._replace(self.get(note_id).with_title(title))

    def change_text(self, note_id: UUID, text: str) -> None:
        self._replace(self.get(note_id).with_text(text))

    def change_content(self, note_id: UUID, text: str, html: str) -> None:
        self._replace(self.get(note_id).with_content(text, html))

    def change_color(self, note_id: UUID, color: str) -> None:
        self._replace(self.get(note_id).with_color(color))

    def change_pinned(self, note_id: UUID, pinned: bool) -> None:
        self._replace(self.get(note_id).with_pinned(pinned))

    def update(
        self,
        note_id: UUID,
        title: str,
        text: str,
        html: str,
        color: str,
        pinned: bool
    ) -> None:
        note: proto.Note = self.get(note_id)

        note = note.with_title(title)
        note = note.with_content(text, html)
        note = note.with_color(color)
        note = note.with_pinned(pinned)

        self._replace(note)

    def delete(self, note_id: UUID) -> None:
        note: proto.Note = self._notes.pop(note_id)

        try:
            self._note_was_deleted.invoke(note)

        except Exception:
            self._notes[note_id] = note
            raise

    def search(self, query: str) -> Iterator[proto.Note]:
        query = query.strip().casefold()

        for note in self:
            if query in note.title.casefold() or query in note.text.casefold():
                yield note

    def restore(self, notes: Iterable[proto.Note]) -> None:
        self._notes.clear()
        self._notes.update((note.id, note) for note in notes)

    def _replace(self, note: proto.Note) -> None:
        self._notes[note.id] = note

        self._note_was_changed.invoke(note)
