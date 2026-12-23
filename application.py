from pathlib import Path
from uuid import UUID

from attrs import frozen
from contextlib import contextmanager
from typing import Iterator
import model.protocols as proto
from model.attachments import Attachments
from model.notes import Notes
from storage.attachments_storage import AttachmentsStorage
from storage.database import Database
from storage.notes_storage import NotesStorage
from storage.organizer_storage import OrganizerStorage
from storage.drafts_storage import DraftsStorage


@frozen
class Application:
    @classmethod
    def make(cls, database_path: Path) -> "Application":
        database: Database = Database.make(database_path)

        try:
            notes_storage: NotesStorage = NotesStorage(database)
            attachments_storage: AttachmentsStorage = AttachmentsStorage(database)

            notes: Notes = Notes.make(notes_storage.load())

            organizer: OrganizerStorage = OrganizerStorage(database)

            drafts: DraftsStorage = DraftsStorage(database)

            return cls(
                database,
                notes,
                notes_storage,
                attachments_storage,
                organizer,
                drafts
            )

        except BaseException:
            database.close()
            raise

    _database: Database
    _notes: Notes
    _notes_storage: NotesStorage
    _attachments_storage: AttachmentsStorage
    _organizer: OrganizerStorage
    _drafts: DraftsStorage

    @property
    def organizer(self) -> OrganizerStorage:
        return self._organizer

    @property
    def drafts(self) -> DraftsStorage:
        return self._drafts

    def __attrs_post_init__(self) -> None:
        self._subscribe()

    @property
    def notes(self) -> proto.Notes:
        return self._notes

    def attachments_for(self, note_id: UUID) -> proto.Attachments:
        self._notes.get(note_id)

        attachments: Attachments = Attachments.make(
            note_id,
            self._attachments_storage.load(note_id)
        )

        attachments.attachment_was_added.subscribe(self._attachments_storage.save)
        attachments.attachment_was_deleted.subscribe(self._attachments_storage.delete)

        return attachments

    @contextmanager
    def edit_notes(self) -> Iterator[None]:
        snapshot: list[proto.Note] = list(self._notes)

        try:
            with self._database.transaction():
                yield

        except Exception:
            self._notes.restore(snapshot)
            raise

    def file_names(self, note_id: UUID) -> dict[UUID, str]:
        return self._attachments_storage.names(note_id)

    def close(self) -> None:
        self._database.close()

    def _subscribe(self) -> None:
        self._notes.note_was_created.subscribe(self._notes_storage.save)
        self._notes.note_was_changed.subscribe(self._notes_storage.update)
        self._notes.note_was_deleted.subscribe(self._notes_storage.delete)
