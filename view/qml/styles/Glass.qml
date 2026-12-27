import QtQuick

Rectangle {
    id: face
    property bool hot: false
    property bool pushed: false
    property bool ring: false
    property bool raised: true
    property real sheen: 1
    property color tint: Prefs.glass
    radius: 18
    color: tint
    readonly property int arc: Math.min(26, Math.max(10, Math.round((Math.min(radius,height/2,width/2)-10)/4)*4+10))
    Behavior on color {ColorAnimation {duration:Prefs.ms(175)}}
    HoverPlate {inside:face.hot;pressed:face.pushed}
    BorderImage {
        id: rim
        anchors.fill: parent
        anchors.margins: -12
        visible: Prefs.liquid && opacity > 0 && face.width >= 18 && face.height >= 18
        source: "../assets/glass/" + (Prefs.dark ? "d" : "l") + face.arc + ".png"
        border {left:face.arc+12;right:face.arc+12;top:face.arc+12;bottom:face.arc+12}
        smooth: true
        opacity: face.raised ? face.sheen : 0
        Behavior on opacity {NumberAnimation {duration:Prefs.ms(165)}}
    }
    Rectangle {
        anchors.fill:parent
        radius:face.radius
        color:"transparent"
        border.width:2
        border.color:Prefs.focus
        opacity: face.ring ? 1 : 0
        Behavior on opacity {NumberAnimation {duration:Prefs.ms(160)}}
    }
}
