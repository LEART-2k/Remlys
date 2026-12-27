import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Item {
    id: tabs
    required property var labels
    required property int current
    required property string prefix
    signal picked(int value)
    property bool stretch:false
    height:38
    readonly property real gap: Prefs.liquid ? 2 : 7
    readonly property real natural: measure.reduce((a,b)=>a+b,0)
    readonly property var measure: labels.map(t=>metrics.advanceWidth(t)+32)
    FontMetrics {
        id:metrics
        font.family:Prefs.body
        font.pixelSize:Math.min(Prefs.px(14),tabs.width<515?12:16)
        font.weight:Font.Medium
    }
    Glass {width:tabs.stretch?parent.width:Math.min(parent.width,tabs.natural+6+tabs.gap*(tabs.labels.length-1));height:38;radius:19;visible:Prefs.liquid;sheen:.72}
    readonly property Item target: buttons.count>current ? buttons.itemAt(current) : null
    Glass {
        id:selection
        festive:true
        objectName:tabs.prefix+"Highlight"
        x:tabs.target?tabs.target.x:0
        width:tabs.target?tabs.target.width:0
        y:2;height:34;radius:17
        tint:Prefs.liquid?Prefs.card:Prefs.soft
        Behavior on x {NumberAnimation{duration:Prefs.ms(205);easing.type:Easing.InOutCubic}}
        Behavior on width {NumberAnimation{duration:Prefs.ms(205);easing.type:Easing.InOutCubic}}
    }
    Repeater {
        id:buttons
        model:tabs.labels
        Button {
            id:button
            required property int index
            required property string modelData
            objectName:tabs.prefix+index
            readonly property real free:tabs.width-6-tabs.gap*(tabs.labels.length-1)
            readonly property real factor:Math.min(1,free/tabs.natural)
            x:3+index*tabs.gap+(tabs.stretch?index*width:tabs.measure.slice(0,index).reduce((a,b)=>a+b,0)*factor)
            width:tabs.stretch?free/tabs.labels.length:tabs.measure[index]*factor;height:34;y:2
            text:modelData;padding:0;hoverEnabled:true
            Accessible.selected:tabs.current===index
            contentItem:Text {
                text:button.text
                font:metrics.font
                color:Prefs.ink
                horizontalAlignment:Text.AlignHCenter;verticalAlignment:Text.AlignVCenter
                fontSizeMode:Text.HorizontalFit;minimumPixelSize:10
            }
            background:Rectangle {
                radius:17
                color:"transparent"
                border.color:button.visualFocus?Prefs.focus:Prefs.liquid?"transparent":Prefs.line
                HoverPlate {control:button;selected:tabs.current===button.index}
            }
            onClicked:tabs.picked(index)
        }
    }
}
