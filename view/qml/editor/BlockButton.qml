import QtQuick
import "../styles"
import QtQuick.Controls.Basic
Button {
    id: btn
    property color ink:"#242432"
    property string hint
    width:30; height:30; padding:0
    font.pixelSize:18
    Accessible.name:hint
    hoverEnabled:true
    contentItem:Text {
        text:btn.text; font:btn.font
        color:btn.enabled?(btn.hovered||btn.down?"#242432":btn.ink):"#858591"
        horizontalAlignment:Text.AlignHCenter
        verticalAlignment:Text.AlignVCenter
    }
    focusPolicy:Qt.NoFocus
    background:Rectangle {radius:8; color:"transparent";HoverPlate {control:btn}}
    ToolTip {
        parent:btn; visible:btn.hovered && !btn.down; delay:400
        x:btn.width+6;y:0
        contentItem:Text {text:btn.hint;color:"white";font.pixelSize:13}
        background:Rectangle {radius:9;color:"#df292833"}
    }
}
