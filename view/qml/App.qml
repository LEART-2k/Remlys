import "styles"
import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic

Window {
    width: 1400
    height: 900

    minimumWidth: 760
    minimumHeight: 540

    visible: true
    title: "Remlys"
    palette.window: Prefs.surface
    palette.windowText: Prefs.ink
    palette.base: Prefs.card
    palette.text: Prefs.ink
    palette.button: Prefs.panel
    palette.buttonText: Prefs.ink
    palette.highlight: Prefs.soft
    palette.highlightedText: Prefs.ink
    palette.placeholderText: Prefs.muted
    palette.mid: Prefs.line
    palette.light: Prefs.hover

    Screen01 {
        anchors.fill: parent
    }

    Connections {
        target: typeof notesViewModel === "undefined" ? null : notesViewModel
        function onAlert(heading, message) {
            notice.messages = notice.messages.concat([heading + "\n" + message])
            notice.show()
        }
    }

    Window {
        id: notice
        objectName: "alertWindow"
        property var messages: []
        flags: Qt.Dialog | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint | Qt.WindowTitleHint | Qt.WindowCloseButtonHint
        title: "Remlys"
        color: Prefs.surface
        width: 390
        height: 190
        onClosing: messages = []
        Text {
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 20 }
            text: notice.messages[0] || ""
            color: Prefs.ink
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 4
            elide: Text.ElideRight
            font.pixelSize: 18
        }
        Button {
            anchors { bottom: parent.bottom; right: parent.right; margins: 14 }
            text: notice.messages.length > 1 ? "Дальше (" + notice.messages.length + ")" : "Закрыть"
            onClicked: {
                notice.messages = notice.messages.slice(1)
                if (!notice.messages.length) notice.close()
            }
        }
    }
}
