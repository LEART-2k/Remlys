import QtQuick
import "../styles"

Item {
    id: layerRoot
    property alias sourceItem: capture.sourceItem
    property bool followOpening: false
    Timer {id:motion;interval:320;running:layerRoot.followOpening && layerRoot.visible;onTriggered:capture.scheduleUpdate()}
    function scheduleUpdate() { capture.scheduleUpdate() }

    // Qt selects the native texture size, including display scaling.
    ShaderEffectSource {
        id: capture
        anchors.fill: parent
        live: motion.running
        smooth: true
        visible: effect.status !== Loader.Ready
        onWidthChanged: scheduleUpdate()
        onHeightChanged: scheduleUpdate()
        Component.onCompleted: scheduleUpdate()
    }

    // Preserve the full-resolution image on software-only renderers.
    Loader {
        id: effect
        anchors.fill: parent
        active: layerRoot.visible && Prefs.blurAmount > 0
                && GraphicsInfo.api !== GraphicsInfo.Software
                && GraphicsInfo.api !== GraphicsInfo.Unknown
        source: "SoftBlur.qml"
        onLoaded: item.source = capture
    }
}
