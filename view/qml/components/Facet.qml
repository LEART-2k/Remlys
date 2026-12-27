import QtQuick
import "../styles"

Item {
    id: face
    required property Item button
    Loader {
        active:face.visible && face.action && Prefs.liquid && Prefs.winter && Prefs.data.festiveTrim
        enabled:false;z:4
        anchors.fill:parent
        sourceComponent:WinterTrim {corner:face.corner}
    }
    property bool action: false
    property bool selected: false
    property bool glass: true
    property real corner: height/2
    property bool danger:false
    readonly property color accent: danger ? (Prefs.dark?"#ff6375":"#e42a43") : Prefs.accent
    readonly property real strength: (1 - Prefs.data.transparency/100) * (Prefs.dark ? .32 : .26)
    readonly property real pointerX: follow.hovered ? follow.point.position.x : width/2
    function dye(a) { return Qt.rgba(accent.r,accent.g,accent.b,a) }
    HoverHandler {id:follow;parent:face.button;enabled:face.visible && face.action}
    HoverPlate {accent:face.accent;control:face.button;corner:face.corner;selected:face.selected;z:2}
    scale:action && button.down ? 0.97 : 1
    Behavior on scale {NumberAnimation{duration:Prefs.ms(155)}}
    Rectangle {
        anchors.fill:parent
        radius:face.corner
        color:face.glass || !face.action ? "transparent" : face.danger ? "#bb3044" : Prefs.primary
        border.color:face.button.visualFocus?Prefs.focus:"transparent"
        border.width:2
    }
    Glass {
        visible:face.glass && face.action
        anchors.fill:parent
        radius:face.corner
        tint:Qt.rgba(Prefs.glass.r,Prefs.glass.g,Prefs.glass.b,Prefs.glass.a*.64)
        sheen:.82
        pushed:false
    }
    Rectangle {
        visible:face.glass && face.action
        anchors.fill:parent
        anchors.margins:face.action?1:0
        radius:face.corner
        border.color:face.action?face.dye(.48):Prefs.dark?"#60ffffff":"#deffffff"
        gradient:Gradient {
            GradientStop {position:0;color:face.action?face.dye(face.strength*1.6):Prefs.dark?"#25ffffff":"#63ffffff"}
            GradientStop {position:.28;color:face.action?face.dye(face.strength*.60):"#09ffffff"}
            GradientStop {position:.62;color:face.action?face.dye(face.strength*.29):"#02ffffff"}
            GradientStop {position:1;color:face.action?face.dye(face.strength*1.45):Prefs.dark?"#1fffffff":"#68ffffff"}
        }
        Rectangle {
            anchors.fill:parent;anchors.margins:2;radius:face.corner-2;color:"transparent"
            border.color:Prefs.dark?"#22ffffff":"#80ffffff"
        }
        Repeater {
            model:2
            Rectangle {
                width:Math.min(50,parent.width*.42)
                height:2
                y:index?parent.height-4:2
                radius:1
                readonly property real inset:Math.min((parent.width-width)/2,face.corner*.8)
                x:Math.max(inset, Math.min(parent.width-width-inset,(index?parent.width-face.pointerX:face.pointerX)-width/2))
                Behavior on x {NumberAnimation{duration:Prefs.ms(80)}}
                gradient:Gradient {
                    orientation:Gradient.Horizontal
                    GradientStop {position:0;color:"#00ffffff"}
                    GradientStop {position:.5;color:"#ffffffff"}
                    GradientStop {position:1;color:"#00ffffff"}
                }
            }
        }
    }
}
