import QtQuick
import QtQuick.Controls.Basic

Rectangle {
    id: noteEditor
    objectName: "noteEditor"

    width: 680
    height: 520
    radius: 16
    color: "#FFFFFF"

    border.width: 1
    border.color: "#EAEAEA"

    FontLoader {
        id: interFont
        source: "fonts/Inter.ttf"
    }

    // Заголовок окна
    Text {
        id: editorTitle
        objectName: "editorTitle"

        x: 28
        y: 26

        text: "Новая заметка"
        font.family: interFont.name
        font.pixelSize: 20
        font.weight: Font.DemiBold
        font.letterSpacing: -0.5
        color: "#202020"
    }

    // Кнопка закрытия
    Button {
        id: closeButton
        objectName: "closeButton"

        width: 34
        height: 34

        anchors.right: parent.right
        anchors.rightMargin: 22
        y: 20

        hoverEnabled: true

        contentItem: Text {
            text: "×"
            font.family: interFont.name
            font.pixelSize: 24
            color: "#666666"

            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            radius: 8

            color: closeButton.down ? "#E5E5E5" : closeButton.hovered ? "#F2F2F2" : "transparent"
        }
    }

    // Верхняя разделительная линия
    Rectangle {
        x: 28
        y: 76

        width: parent.width - 56
        height: 1
        color: "#EEEEEE"
    }

    // Поле названия заметки
    TextField {
        id: noteTitleInput
        objectName: "noteTitleInput"

        x: 28
        y: 96

        width: parent.width - 56
        height: 50

        placeholderText: "Название заметки"
        placeholderTextColor: "#AAAAAA"

        font.family: interFont.name
        font.pixelSize: 24
        font.weight: Font.DemiBold
        font.letterSpacing: -0.5

        color: "#202020"
        selectionColor: "#DCE7FA"
        selectedTextColor: "#202020"

        padding: 0

        background: Rectangle {
            color: "transparent"
        }
    }

    // Область ввода текста
    ScrollView {
        id: editorScroll

        x: 28
        y: 160

        width: parent.width - 56
        height: parent.height - 270

        clip: true

        TextArea {
            id: noteContentInput
            objectName: "noteContentInput"

            placeholderText: "Начните писать..."
            placeholderTextColor: "#999999"

            font.family: interFont.name
            font.pixelSize: 16
            font.weight: Font.Normal

            color: "#303030"
            selectionColor: "#DCE7FA"
            selectedTextColor: "#202020"

            wrapMode: TextEdit.Wrap
            padding: 0

            background: Rectangle {
                color: "transparent"
            }
        }
    }

    // Нижняя разделительная линия
    Rectangle {
        x: 28

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 88

        width: parent.width - 56
        height: 1
        color: "#EEEEEE"
    }

    // Кнопка отмены
    Button {
        id: cancelButton
        objectName: "cancelButton"

        width: 106
        height: 42

        anchors.right: saveButton.left
        anchors.rightMargin: 10

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24

        text: "Отмена"

        font.family: interFont.name
        font.pixelSize: 14
        font.weight: Font.Medium

        palette.buttonText: "#303030"

        hoverEnabled: true

        background: Rectangle {
            radius: 9

            border.width: 1
            border.color: "#E5E5E5"

            color: cancelButton.down ? "#EAEAEA" : cancelButton.hovered ? "#F5F5F5" : "#FFFFFF"
        }
    }

    // Кнопка сохранения
    Button {
        id: saveButton
        objectName: "saveButton"

        width: 132
        height: 42

        anchors.right: parent.right
        anchors.rightMargin: 28

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24

        text: "Сохранить"

        font.family: interFont.name
        font.pixelSize: 14
        font.weight: Font.Medium

        palette.buttonText: "#FFFFFF"

        hoverEnabled: true

        background: Rectangle {
            radius: 9

            color: saveButton.down ? "#101010" : saveButton.hovered ? "#383838" : "#202020"
        }
    }
}
