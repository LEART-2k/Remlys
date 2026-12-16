import model.protocols as proto
from model.notes import Notes


def main() -> None:
    notes: proto.Notes = Notes()

    first_note: proto.Note = notes.create(
        "Учёба", "Подготовиться к жизни"
    )

    second_note: proto.Note = notes.create(
        "Remlys", "Разработать интерфейс!! (ТЯЖКООО)"
    )

    notes.change_title(first_note.id, "Школа")
    notes.change_text(first_note.id, "Сделать геометрию")

    for note in notes:
        print(note.title, note.text)

    print(len(notes))

    for note in notes.search("геометрия"):
        print(note.title)

    notes.delete(second_note.id)

    print(len(notes))


if __name__ == "__main__":
    main()


# print("hello world")
# print("hello world")
# print("burmalda")
