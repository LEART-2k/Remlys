import QtQuick
import QtQuick.Controls.Basic
import "../styles"

ToolTip {
    id:tip
    delay:380
    visible:parent.hovered && !parent.down && !!text
    padding:7;horizontalPadding:11
    x:(parent.width-width)/2;y:-height-7
    margins:6
    contentItem:Text {
        text:tip.text;textFormat:Text.PlainText
        color:"white";font.family:Prefs.body;font.pixelSize:Prefs.px(13)
        elide:Text.ElideRight
    }
    background:Rectangle {radius:9;color:"#f12b2b33";border.color:"#40585866"}
}
