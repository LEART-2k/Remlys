import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Switch {
    id: sw
    implicitWidth:52
    implicitHeight:34
    padding:0
    background:Item {}
    indicator:Rectangle {
        objectName:"plainSwitchTrack"
        x:(sw.width-width)/2
        y:(sw.height-height)/2
        width:48;height:24;radius:12
        color:sw.checked ? Qt.rgba(Prefs.accent.r,Prefs.accent.g,Prefs.accent.b,1) : Prefs.dark ? "#555561" : "#b9bac5"
        Behavior on color {ColorAnimation{duration:Prefs.ms(165)}}
        Rectangle {
            visible:sw.visualFocus
            anchors.fill:parent;anchors.margins:-3;radius:15
            color:"transparent";border.color:Prefs.focus
        }
        Rectangle {
            objectName:"plainSwitchHandle"
            width:20;height:20;radius:10;y:2
            x:2+24*sw.visualPosition
            color:"white";border.color:"#20000000"
            Behavior on x {
                enabled:!sw.pressed
                NumberAnimation {duration:Prefs.ms(165);easing.type:Easing.OutCubic}
            }
        }
    }
}
