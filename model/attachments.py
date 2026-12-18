from pathlib import Path
from typing import Iterable, Iterator
from uuid import UUID

from attrs import frozen, field

import model.protocols as proto
from model.attachment import Attachment
from observer import Event, OnEventSubscriber


@frozen
class Attachments(proto.Attachments):
    @classmethod
    def make(
        cls,
        note_id: UUID,
        attachments: Iterable[proto.Attachment]
    ) -> "Attachments":
        return cls(note_id, {
            attachment.id: attachment for attachment in attachments
            if attachment.note_id == note_id
        })

    _note_id: UUID
    _attachments: dict[UUID, proto.Attachment] = field(factory=dict)

    _attachment_was_added: Event[proto.Attachment, None] = field(factory=Event)
    _attachment_was_deleted: Event[UUID, None] = field(factory=Event)

    @property
    def note_id(self) -> UUID:
        return self._note_id

    @property
    def attachment_was_added(self) -> OnEventSubscriber[proto.Attachment, None]:
        return self._attachment_was_added.subscriber

    @property
    def attachment_was_deleted(self) -> OnEventSubscriber[UUID, None]:
        return self._attachment_was_deleted.subscriber

    @property
    def total_size(self) -> int:
        return sum(attachment.size for attachment in self)

    def __iter__(self) -> Iterator[proto.Attachment]:
        return iter(self._attachments.values())

    def __len__(self) -> int:
        return len(self._attachments)

    def add(self, path: Path) -> proto.Attachment:
        if not path.is_file():
            raise FileNotFoundError(path)

        attachment: Attachment = Attachment.make(self._note_id, path)

        self._attachments[attachment.id] = attachment
        self._attachment_was_added.invoke(attachment)

        return attachment

    def get(self, attachment_id: UUID) -> proto.Attachment:
        return self._attachments[attachment_id]

    def delete(self, attachment_id: UUID) -> None:
        del self._attachments[attachment_id]

        self._attachment_was_deleted.invoke(attachment_id)
