import QtQuick

// No animation survives a pointer exit. The plate never paints outside its bounds.
Item {
    id: plate
    objectName: "hoverPlate"
    anchors.fill: parent
    property Item control: parent.parent
    property real corner: parent.radius
    property bool selected: false
    property bool inside: control && control.hovered
    property bool pressed: control && control.down
    readonly property bool eligible: enabled && visible && !selected && inside && !pressed
    property real amount: 0
    readonly property real level: pressed ? 1 : eligible ? amount : 0
    property color accent: Prefs.accent
    function dye(a) { return Qt.rgba(accent.r,accent.g,accent.b,a) }
    onEligibleChanged: {
        delay.stop()
        rise.stop()
        amount=0
        if(eligible)delay.start()
    }
    Timer {
        id:delay
        interval:55
        onTriggered:if(plate.eligible)rise.start()
    }
    NumberAnimation {
        id:rise;target:plate;property:"amount";from:0;to:1
        duration:Prefs.ms(145);easing.type:Easing.OutCubic
    }
    Rectangle {
        anchors.fill:parent;radius:plate.corner
        visible:plate.level>0
        opacity:plate.level
        color:plate.dye(plate.pressed?(Prefs.dark?.21:.17):(Prefs.dark?.14:.10))
        border.color:Prefs.liquid?plate.dye(Prefs.dark?.48:.35):"transparent"
        Rectangle {
            visible:Prefs.liquid && width>5 && height>5
            anchors.fill:parent;anchors.margins:1
            radius:Math.max(0,plate.corner-1)
            border.color:Prefs.dark?"#32ffffff":"#9dffffff"
            gradient:Gradient {
                GradientStop {position:0;color:Prefs.dark?"#24ffffff":"#6cffffff"}
                GradientStop {position:.33;color:"#04ffffff"}
                GradientStop {position:.8;color:plate.dye(.035)}
                GradientStop {position:1;color:Prefs.dark?"#14ffffff":"#39ffffff"}
            }
        }
    }
}
