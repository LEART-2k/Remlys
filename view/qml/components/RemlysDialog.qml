import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Dialog {
    id:dialog
    property string acceptLabel:"Сохранить"
    property string acceptName:""
    property bool allowed:true
    property bool danger:false
    parent:Overlay.overlay;anchors.centerIn:parent;modal:true;focus:true
    padding:22;topPadding:10;bottomPadding:18
    width:392
    background:Glass { 
color:Prefs.card;radius:18;border.color:Prefs.line}
    Overlay.modal:Rectangle {color:"#650f1017"}
    header:Text {
        leftPadding:22;rightPadding:20;topPadding:19;bottomPadding:2
        text:dialog.title;color:Prefs.ink;font.family:Prefs.title;font.bold:true
        font.pixelSize:Prefs.px(21);wrapMode:Text.WordWrap
    }
    font.family:Prefs.body;font.pixelSize:Prefs.px(14)
    footer:Item {
        implicitHeight:60
        Row {
            spacing:10;anchors.right:parent.right;anchors.rightMargin:20
            Button {
                id:cancel;objectName:"dialogCancel";text:"Отмена"
                height:39;horizontalPadding:16;palette.buttonText:Prefs.ink
                background:Glass { 
radius:10;color:Prefs.panel;hot:cancel.hovered;pushed:cancel.down;border.color:cancel.visualFocus?Prefs.focus:Prefs.line}
                onClicked:dialog.reject()
            }
            Button {
                id:ok;objectName:dialog.acceptName;text:dialog.acceptLabel
                height:39;horizontalPadding:17;enabled:dialog.allowed
                hoverEnabled:true
                palette.buttonText:!Prefs.liquid ? "white" : dialog.danger ? (Prefs.dark?"#ffb0bb":"#92142b") : Prefs.ink
                opacity:enabled?1:0.45
                background:Facet {
                    button:ok
                    action:true
                    glass:Prefs.liquid
                    danger:dialog.danger
                    corner:dialog.danger && Prefs.liquid ? height/2 : 10
                }
                onClicked:dialog.accept()
            }
        }
    }
}
