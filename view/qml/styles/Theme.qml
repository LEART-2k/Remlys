import QtQuick

QtObject {
    readonly property url bodyFont: Qt.resolvedUrl("../assets/fonts/Inter.ttf")
    readonly property url headingFont: Qt.resolvedUrl("../assets/fonts/Jost_700Bold.ttf")
    readonly property int navigationRadius: 10
    readonly property color surface: Prefs.surface
    readonly property color ink: Prefs.ink
    readonly property color titleInk: Prefs.ink
    readonly property color sidebar: Prefs.panel
    readonly property color divider: Prefs.line
    readonly property color focusRing: Prefs.focus
    readonly property color outline: Prefs.line
    readonly property color hoverOutline: Prefs.focus
    readonly property color button: Prefs.card
    readonly property color hover: Prefs.hover
    readonly property color selected: Prefs.soft
    readonly property color pressed: Prefs.hover
    readonly property color note: "#f1edff"
    readonly property color event: "#e4faec"
    readonly property color reminder: "#fff2df"
    readonly property string body: Prefs.body
    readonly property string title: Prefs.title
    readonly property color muted: Prefs.muted
    readonly property color panel: Prefs.panel
    readonly property int titleSize: Prefs.px(32)
    readonly property int smallSize: Prefs.px(13)
    readonly property int inputSize: Prefs.px(14)
}
