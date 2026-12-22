from calendar import monthrange
from datetime import date, datetime, time, timedelta
from typing import Any


DATE_FORMAT = "%d.%m.%Y"
OFFSETS = (0, 0, 5, 15, 30, 60, 1440)


def next_day(first: date, day: date, repeat: int) -> date | None:
    """Ближайшая дата с учётом выбранного в редакторе повтора."""
    day = max(first, day)

    if repeat == 0:
        return first if first == day else None

    if repeat == 1:
        return day

    if repeat == 2:
        if day.weekday() < 5:
            return day
        return day + timedelta(days=7 - day.weekday())

    if repeat == 3:
        return day + timedelta(days=(first.weekday() - day.weekday()) % 7)

    if repeat == 4:
        monday: int = (0 - day.weekday()) % 7
        wednesday: int = (2 - day.weekday()) % 7
        return day + timedelta(days=min(monday, wednesday))

    if repeat != 5:
        raise ValueError("Неизвестный вариант повтора")

    # В коротком месяце используем его последний день, сохраняя исходное число.
    last = monthrange(day.year, day.month)[1]
    result = day.replace(day=min(first.day, last))
    if result < day:
        month = day.replace(day=last) + timedelta(days=1)
        return month.replace(day=min(first.day, monthrange(month.year, month.month)[1]))
    return result


def next_alarm(record: dict[str, Any], since: datetime) -> datetime | None:
    kind = record["kind"]
    if not kind or record.get("done") or (kind == 1 and not record["alarmIndex"]):
        return None

    offset = timedelta(minutes=OFFSETS[record["alarmIndex"]] if kind == 1 else 0)
    first = datetime.strptime(record["date"], DATE_FORMAT).date()
    clock = time.min if record["allDay"] else time.fromisoformat(record["begin"])
    reference = since + offset
    day = reference.date()
    if clock < reference.time():
        day += timedelta(days=1)
    target = next_day(first, day, record["repeatIndex"])
    return datetime.combine(target, clock) - offset if target else None
