import QtQuick
import QtQuick.Controls.impl as Impl

Item {
    id:label
    required property Item control
    property bool centered:false
    readonly property real reveal: Math.max(0,Math.min(1,(width-96)/112))
    clip:true
    Impl.IconImage {
        id:glyph
        source:label.control.icon.source
        color:label.control.icon.color
        sourceSize:Qt.size(label.control.icon.width,label.control.icon.height)
        anchors.verticalCenter:parent.verticalCenter
        x:label.centered ? Math.round((parent.width-width-(caption.implicitWidth+8)*label.reveal)/2) : 13
    }
    Text {
        id:caption
        anchors.verticalCenter:parent.verticalCenter
        x:glyph.x+glyph.width+(label.centered?8:12)
        text:label.control.text
        font:label.control.font
        color:label.centered ? label.control.palette.buttonText : label.control.palette.text
        opacity:label.reveal
    }
}
