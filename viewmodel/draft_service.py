from typing import Any
from uuid import UUID

from attrs import frozen

import model.protocols as proto
from model.draft import Draft
from storage.drafts_storage import DraftsStorage


@frozen
class DraftService:
    _storage: DraftsStorage

    def load(self) -> list[proto.Draft]:
        return list(self._storage.load())

    def save(
        self,
        entry: dict[str, Any],
        previous: proto.Draft | None = None
    ) -> proto.Draft:
        if previous is None:
            draft = Draft.make(entry)

        else:
            if entry.get("uid", "") != previous.entry.get("uid", ""):
                raise ValueError("Черновик принадлежит другой записи")

            draft = previous.update(entry)

        self._storage.save(draft)

        return draft

    def delete(self, draft_id: UUID) -> None:
        self._storage.delete(draft_id)
