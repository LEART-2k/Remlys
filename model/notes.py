from typing import Iterator
from uuid import UUID

from attrs import frozen, field

import model.protocols as proto
from model.note import Note


@frozen
class Notes(proto.Notes):
    _notes: dict[UUID, proto.Note] = field(factory=dict)

    def __iter__(self) -> Iterator[proto.Note]:
        return iter(self._notes.values())

    def __len__(self) -> int:
        return len(self._notes)

    def create(self, title: str, text: str) -> proto.Note:
        note: Note = Note.make(title, text)
        self._notes[note.id] = note
        return note

    def get(self, note_id: UUID) -> proto.Note:
        return self._notes[note_id]

    def change_title(self, note_id: UUID, title: str) -> None:
        note: proto.Note = self.get(note_id)
        self._notes[note_id] = note.with_title(title)

    def change_text(self, note_id: UUID, text: str) -> None:
        note: proto.Note = self.get(note_id)
        self._notes[note_id] = note.with_text(text)

    def delete(self, note_id: UUID) -> None:
        del self._notes[note_id]

    def search(self, query: str) -> Iterator[proto.Note]:
        query = query.strip().casefold()

        for note in self:
            if query in note.title.casefold() or query in note.text.casefold():
                yield note
