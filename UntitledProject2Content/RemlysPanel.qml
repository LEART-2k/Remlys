import QtQuick
import QtQuick.Controls.Basic

Rectangle {
    id: rail
    objectName: "sidebar"
    FontLoader {
        id: brandFont
        source: "remlysFonts/Jost_700Bold.ttf"
    }

    signal createRequested()
    property bool compact: false
    width: compact ? 68 : 240
    z: 4
    Behavior on width {
        NumberAnimation { duration: 200; easing.type: Easing.InOutCubic }
    }
    color: "#f7f7f8"
    property string fontName
    property int currentIndex: 4
    readonly property string title: [notesButton.text, scheduleButton.text, remindersButton.text, settingsButton.text, "Главная"][currentIndex]
    property bool expanded: false
    property real offset: expanded ? 48 : 0
    Behavior on offset {
        NumberAnimation {
            duration: 340
            easing.type: Easing.InOutCubic
        }
    }
    Rectangle {
        anchors.right: parent.right
        height: parent.height
        width: 1
        color: "#e4e4e6"
    }
    Text {
        id: appTitle
        objectName: "appTitle"
        x: 24
        y: 21
        visible: !rail.compact && rail.width > 202
        text: "Remlys"
        font.family: brandFont.status === FontLoader.Ready ? brandFont.name : rail.fontName
        font.pixelSize: 28
        font.weight: Font.Bold
        font.letterSpacing: -0.5
        color: "#202024"
    }
    Button {
        id: sidebarToggle
        objectName: "sidebarToggle"
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 22
        width: 40
        height: 40
        hoverEnabled: true
        icon.source: "remlysHome/panel.svg"
        icon.color: "#46464b"
        icon.width: 20
        icon.height: 20
        Accessible.name: rail.compact ? "Развернуть панель" : "Свернуть панель"
        onClicked: {
            showDelay.stop()
            rail.expanded = false
            rail.compact = !rail.compact
        }
        background: Rectangle {
            radius: 10
            color: sidebarToggle.hovered || sidebarToggle.visualFocus ? "#e6e6e9" : "transparent"
        }
    }
    readonly property Item hoverTarget: !compact ? null : sidebarToggle.hovered ? sidebarToggle : notesButton.hovered ? notesButton : newNoteButton.hovered ? newNoteButton : scheduleButton.hovered ? scheduleButton : remindersButton.hovered ? remindersButton : settingsButton.hovered ? settingsButton : null
    Rectangle {
        visible: rail.hoverTarget !== null
        x: rail.width + 8
        y: rail.hoverTarget ? rail.hoverTarget.y + (rail.hoverTarget.height - height) / 2 : 0
        z: 8
        color: "#27272b"
        height: 30
        radius: 15
        width: tip.implicitWidth + 24
        Text {
            id: tip
            anchors.centerIn: parent
            text: !rail.hoverTarget ? "" : rail.hoverTarget === sidebarToggle ? "Развернуть панель" : rail.hoverTarget.text
            font.family: rail.fontName
            font.pixelSize: 13
            color: "white"
        }
    }
    // Общая зона удерживает подпункт открытым при движении мыши.
    Item {
        z: 5
        x: 12
        y: 88
        width: rail.width - 24
        height: 44 + rail.offset
        HoverHandler {
            id: hoverGroup
            enabled: true
            onHoveredChanged: {
                if (hovered) {
                    hideDelay.stop();
                    if (!rail.expanded)
                        showDelay.restart();
                } else {
                    showDelay.stop();
                    hideDelay.restart();
                }
            }
        }
    }
    Timer {
        id: showDelay
        interval: 110
        onTriggered: rail.expanded = true
    }
    Timer {
        id: hideDelay
        interval: 310
        onTriggered: if (!hoverGroup.hovered && !newNoteButton.visualFocus && !notesButton.visualFocus)
            rail.expanded = false
    }
    ItemDelegate {
        id: notesButton
        objectName: "notesButton"
        x: 12
        y: 88
        width: rail.width - 24
        height: 44
        text: "Заметки"
        onClicked: rail.currentIndex = 0
        onVisualFocusChanged: if (visualFocus)
            rail.expanded = true
        else
            hideDelay.restart()
        font.family: rail.fontName
        font.pixelSize: 14
        font.weight: Font.Medium
        icon.source: "images/notes.svg"
        icon.width: 19
        icon.height: 19
        icon.color: "#414145"
        palette.text: "#28282c"
        leftPadding: rail.compact ? 0 : 13
        rightPadding: rail.compact ? 0 : 8
        display: rail.compact || rail.width < 210 ? AbstractButton.IconOnly : AbstractButton.TextBesideIcon
        clip: true
        spacing: 12
        hoverEnabled: true
        background: Rectangle {
            radius: 10
            color: notesButton.down ? "#d9d9dd" : rail.currentIndex === 0 ? "#e7e7ea" : notesButton.hovered ? "#eeeeef" : "transparent"
            border.width: notesButton.visualFocus ? 1 : 0
            border.color: "#87878b"
        }
    }
    // Верх кнопки выходит из-под нижней границы «Заметок».
    Item {
        id: reveal
        objectName: "creationReveal"
        x: 12
        y: notesButton.y + notesButton.height
        width: rail.width - 24
        height: rail.offset
        clip: true
        ItemDelegate {
            id: newNoteButton
            objectName: "newNoteButton"
            x: 0
            y: parent.height - height
            width: parent.width
            height: 44
            text: "Что задумали?"
            onClicked: rail.createRequested()
            visible: rail.offset > 0
            enabled: rail.offset >= 47
            onVisualFocusChanged: if (!visualFocus)
                hideDelay.restart()
            font.family: rail.fontName
            font.pixelSize: 14
            font.weight: Font.Medium
            icon.source: "images/plus.svg"
            icon.width: 19
            icon.height: 19
            icon.color: "white"
            palette.text: "white"
            leftPadding: rail.compact ? 0 : 13
            rightPadding: rail.compact ? 0 : 8
            display: rail.compact || rail.width < 210 ? AbstractButton.IconOnly : AbstractButton.TextBesideIcon
            clip: true
            spacing: 12
            hoverEnabled: true
            background: Rectangle {
                radius: 10
                color: newNoteButton.down ? "#101012" : newNoteButton.hovered ? "#37373b" : "#232326"
                border.width: newNoteButton.visualFocus ? 1 : 0
                border.color: "#87878b"
            }
        }
    }
    ItemDelegate {
        id: scheduleButton
        objectName: "scheduleButton"
        x: 12
        y: 136 + rail.offset
        width: rail.width - 24
        height: 44
        text: "Расписание"
        onClicked: rail.currentIndex = 1
        font.family: rail.fontName
        font.pixelSize: 14
        font.weight: Font.Medium
        icon.source: "images/calendar.svg"
        icon.width: 19
        icon.height: 19
        icon.color: "#414145"
        palette.text: "#28282c"
        leftPadding: rail.compact ? 0 : 13
        rightPadding: rail.compact ? 0 : 8
        display: rail.compact || rail.width < 210 ? AbstractButton.IconOnly : AbstractButton.TextBesideIcon
        clip: true
        spacing: 12
        hoverEnabled: true
        background: Rectangle {
            radius: 10
            color: scheduleButton.down ? "#d9d9dd" : rail.currentIndex === 1 ? "#e7e7ea" : scheduleButton.hovered ? "#eeeeef" : "transparent"
            border.width: scheduleButton.visualFocus ? 1 : 0
            border.color: "#87878b"
        }
    }
    ItemDelegate {
        id: remindersButton
        objectName: "remindersButton"
        x: 12
        y: 184 + rail.offset
        width: rail.width - 24
        height: 44
        text: "Напоминания"
        onClicked: rail.currentIndex = 2
        font.family: rail.fontName
        font.pixelSize: 14
        font.weight: Font.Medium
        icon.source: "images/bell.svg"
        icon.width: 19
        icon.height: 19
        icon.color: "#414145"
        palette.text: "#28282c"
        leftPadding: rail.compact ? 0 : 13
        rightPadding: rail.compact ? 0 : 8
        display: rail.compact || rail.width < 210 ? AbstractButton.IconOnly : AbstractButton.TextBesideIcon
        clip: true
        spacing: 12
        hoverEnabled: true
        background: Rectangle {
            radius: 10
            color: remindersButton.down ? "#d9d9dd" : rail.currentIndex === 2 ? "#e7e7ea" : remindersButton.hovered ? "#eeeeef" : "transparent"
            border.width: remindersButton.visualFocus ? 1 : 0
            border.color: "#87878b"
        }
    }
    ItemDelegate {
        id: settingsButton
        objectName: "settingsButton"
        x: 12
        y: parent.height - 60
        width: rail.width - 24
        height: 44
        text: "Настройки"
        onClicked: rail.currentIndex = 3
        font.family: rail.fontName
        font.pixelSize: 14
        font.weight: Font.Medium
        icon.source: "images/settings.svg"
        icon.width: 19
        icon.height: 19
        icon.color: "#414145"
        palette.text: "#28282c"
        leftPadding: rail.compact ? 0 : 13
        rightPadding: rail.compact ? 0 : 8
        display: rail.compact || rail.width < 210 ? AbstractButton.IconOnly : AbstractButton.TextBesideIcon
        clip: true
        spacing: 12
        hoverEnabled: true
        background: Rectangle {
            radius: 10
            color: settingsButton.down ? "#d9d9dd" : rail.currentIndex === 3 ? "#e7e7ea" : settingsButton.hovered ? "#eeeeef" : "transparent"
            border.width: settingsButton.visualFocus ? 1 : 0
            border.color: "#87878b"
        }
    }
}
