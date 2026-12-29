import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects

Rectangle {
    id: root
    objectName: "root"
    FontLoader {
        id: headingFont
        source: "remlysFonts/Jost_700Bold.ttf"
    }

    width: 1400
    height: 900
    color: "#FFFFFF"

    FontLoader {
        id: interFont
        source: "fonts/Inter.ttf"
    }

    // Содержимое под окном редактора
    Rectangle {
        id: mainPage
        enabled: !editorOverlay.visible
        anchors.fill: parent
        color: "#ffffff"
        RemlysPanel {
            id: sidebar
            height: parent.height
            fontName: interFont.name
        }
        Item {
            id: contentArea
            objectName: "contentArea"
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            RemlysHome {
                id: homePage
                navigation: sidebar
                anchors.fill: parent
                visible: sidebar.currentIndex === 4
                fontName: interFont.name
            }
            Text {
                id: pageTitle
                visible: sidebar.currentIndex !== 4
                objectName: "pageTitle"
                x: 40
                y: 34
                text: sidebar.title
                font.family: headingFont.status === FontLoader.Ready ? headingFont.name : interFont.name
                font.italic: false
                font.pixelSize: 32
                font.weight: Font.Bold
                color: "#202020"
            }
            Text {
                x: 40
                y: 110
                visible: sidebar.currentIndex === 3
                text: sidebar.currentIndex === 1 ? "В расписании пока нет событий" : sidebar.currentIndex === 2 ? "Нет предстоящих напоминаний" : "Настройки появятся здесь"
                font.family: interFont.name
                font.pixelSize: 16
                color: "#666666"
            }
            Item {
                id: notesPage
                anchors.fill: parent
                visible: sidebar.currentIndex === 0
                Rectangle {
                    id: searchContainer
                    x: 40
                    y: 106
                    width: parent.width - 80
                    height: 46
                    radius: 10
                    color: "#f7f7f7"
                    border.color: searchField.activeFocus ? "#bbbbbb" : "#eeeeee"
                    Image {
                        x: 16
                        y: 14
                        width: 18
                        height: 18
                        source: "images/search.svg"
                        opacity: 0.5
                    }
                    TextField {
                        id: searchField
                        objectName: "searchField"
                        x: 46
                        width: parent.width - 60
                        height: parent.height
                        padding: 0
                        placeholderText: "Поиск заметок..."
                        placeholderTextColor: "#737373"
                        color: "#202020"
                        font.family: interFont.name
                        font.pixelSize: 14
                        font.weight: Font.Normal
                        background: Item {}
                    }
                }

                Rectangle {
                    id: countBadge
                    x: 40
                    y: 175
                    width: countRow.width + 28
                    height: 32
                    radius: 16
                    color: "#eeeef1"
                    Row {
                        id: countRow
                        anchors.centerIn: parent
                        spacing: 9
                        Text {
                            id: notesListTitle
                            objectName: "notesListTitle"
                            text: "Все заметки"
                            font.family: interFont.name
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: "#46464e"
                        }
                        Text {
                            id: notesCount
                            objectName: "notesCount"
                            text: editorOverlay.noteCount
                            font.family: interFont.name
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: "#242429"
                        }
                    }
                }
            }
            EntryList {
                id: notesList
                objectName: "notesList"
                anchors.fill: parent
                anchors.topMargin: sidebar.currentIndex === 0 ? 216 : 98
                visible: sidebar.currentIndex < 3
                editor: editorOverlay
                section: sidebar.currentIndex
                query: section === 0 ? searchField.text : ""
                family: interFont.name
            }
        }
    }
    MultiEffect {
        anchors.fill: mainPage
        source: mainPage
        visible: editorOverlay.visible
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 12
        blur: editorOverlay.opacity * 0.32
    }
    RemlysEditor {
        id: editorOverlay
        anchors.fill: parent
        home: homePage
        nav: sidebar
        search: searchField
        family: interFont.name
        heading: headingFont.name
    }
}
