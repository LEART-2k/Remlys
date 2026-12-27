import "../components"
import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Item {
    id:page
    objectName:"deletedPage"
    required property var editor
    readonly property int pad:width<720?18:36
    readonly property var rows:editor?editor.deleted:[]
    onVisibleChanged:if(visible && editor)editor.prune()
    component Action:Button {
        id:control
        property bool danger:false
        height:36;horizontalPadding:12
        palette.buttonText:danger ? (!Prefs.liquid?"white":Prefs.dark?"#ffb0bb":"#92142b") : Prefs.ink
        font.family:Prefs.body;font.pixelSize:Prefs.px(13)
        background:Item {
            Facet {
                anchors.fill:parent;visible:control.danger
                button:control;action:true;danger:true;glass:Prefs.liquid
                corner:Prefs.liquid?height/2:9
            }
            Glass {
                anchors.fill:parent;visible:!control.danger
                festive:true;radius:Prefs.liquid?height/2:9;tint:Prefs.liquid?Prefs.glass:Prefs.panel;hot:control.hovered;pushed:control.down
                border.color:control.visualFocus?Prefs.focus:Prefs.line
            }
        }
    }
    Text {
        x:page.pad;y:28;text:"Удалённые";font.family:Prefs.title;font.bold:true
        font.pixelSize:Prefs.px(32);color:Prefs.ink
    }
    Text {
        id:hint
        x:page.pad;y:86;width:parent.width-2*x;wrapMode:Text.Wrap
        text:"Срок хранения — "+page.editor.retention+" дн. Изменить его можно в настройках хранилища."
        color:Prefs.muted;font.family:Prefs.body;font.pixelSize:Prefs.px(14)
    }
    Column {
        visible:!page.rows.length
        anchors.centerIn:parent;spacing:10
        Text {text:"Здесь пока пусто";font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(23);color:Prefs.ink;anchors.horizontalCenter:parent.horizontalCenter}
        Text {text:"Здесь можно восстановить удалённые записи.";color:Prefs.muted;font.family:Prefs.body;font.pixelSize:Prefs.px(14)}
    }
    ListView {
        id:list;x:page.pad;y:hint.y+hint.height+24
        width:parent.width-2*x;height:Math.max(0,parent.height-y-16)
        model:page.rows;clip:true;spacing:Prefs.liquid?14:9
        topMargin:Prefs.liquid?10:0
        bottomMargin:topMargin
        ScrollBar.vertical:ScrollBar {}
        delegate:Glass {
            id:row
            required property int index
            required property var modelData
            objectName:"deletedCard_"+modelData.uid
            x:Prefs.liquid?10:0
            width:list.width-x-10; height:width<680?125:84
            radius:Prefs.liquid?22:14
            tint:Prefs.liquid?Prefs.glass:Prefs.card
            border.color:Prefs.line
            festive:true
            trimVariant:index
            sheen:.82
            Column {
                x:16;y:16;spacing:6;width:row.width<680?row.width-32:buttons.x-28
                Text {text:row.modelData.title;textFormat:Text.PlainText;width:parent.width;elide:Text.ElideRight;font.family:Prefs.body;font.weight:Font.DemiBold;font.pixelSize:Prefs.px(16);color:Prefs.ink}
                Text {
                    width:parent.width;elide:Text.ElideRight
                    text:["Заметка","Расписание","Напоминание"][row.modelData.kind]+"  ·  До "+Qt.formatDateTime(new Date(row.modelData.deletedAt+page.editor.retention*86400000),"dd.MM.yyyy hh:mm")
                    font.family:Prefs.body;font.pixelSize:Prefs.px(13);color:Prefs.muted
                }
            }
            Row {
                id:buttons;spacing:8;x:row.width<680?16:row.width-width-15;y:row.width<680?75:24
                Action {objectName:"restore_"+row.modelData.uid;text:"Восстановить";onClicked:page.editor.restoreEntry(row.modelData.uid)}
                Action {objectName:"purge_"+row.modelData.uid;danger:true;text:"Удалить навсегда";onClicked:{confirm.uid=row.modelData.uid;confirm.name=row.modelData.title;confirm.open()}}
            }
        }
    }
    RemlysDialog {
        id:confirm
        property string uid
        property string name
        anchors.centerIn:parent;width:Math.min(410,page.width-30);modal:true
        title:"Удалить навсегда?"
        contentItem:Text {wrapMode:Text.Wrap;textFormat:Text.PlainText;text:"Восстановить запись «"+confirm.name+"» будет нельзя.";color:Prefs.ink}
        acceptLabel:"Удалить навсегда"; acceptName:"confirmPurge";danger:true
        onAccepted:page.editor.discard(uid)
    }
}
