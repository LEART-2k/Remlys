import "styles"
import QtQuick
import QtQuick.Window
import QtQuick.Dialogs

Window {
    width: 1400
    height: 900

    minimumWidth: 760
    minimumHeight: 540

    visible: true
    title: Prefs.releaseLabel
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

    MessageDialog { id: errorBox; title: "Remlys" }
    Connections {
        target: typeof notesViewModel === "undefined" ? null : notesViewModel
        function onAlert(heading, message) {
            errorBox.title = heading
            errorBox.text = message
            errorBox.open()
        }
    }
    Screen01 {
        anchors.fill: parent
    }
}
