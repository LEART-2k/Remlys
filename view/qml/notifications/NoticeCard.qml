import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl as Impl
import "../styles"
import "../components"

NoticeTheme {
    id: card
    property bool timed:false
    property string heading:"Встреча с командой"
    property string description:"Начало через 5 минут"
    property bool choosing:false
    property bool stackPaused:false
    property string prefix:"preview"
    property string clock:Qt.formatTime(new Date(),"hh:mm")
    signal action(string name,int minutes)
    readonly property bool paused:pointer.hovered || choosing || stackPaused
    readonly property int inset:winter?26:14
    height:(skin===2?108:124)+(winter?24:0)+(systemStyle?0:(prefs.sizeIndex-1)*12)
    HoverHandler {id:pointer}
    Rectangle {
        x:14;y:card.inset;width:35;height:35;radius:11
        color:Qt.tint(card.paint,Qt.rgba(card.accent.r,card.accent.g,card.accent.b,.42))
        Impl.IconImage {anchors.centerIn:parent;source:"../assets/icons/calendar.svg";sourceSize.width:20;sourceSize.height:20;color:card.ink}
    }
    Text {
        x:59;y:card.inset;width:stamp.x-x-6
        text:card.heading;elide:Text.ElideRight;font.family:Prefs.body;font.pixelSize:15;font.bold:true;color:card.ink
    }
    Text {
        id:stamp;anchors.right:parent.right;anchors.rightMargin:39;y:card.inset+1
        text:card.clock;font.family:Prefs.body;font.pixelSize:12;color:card.ink;opacity:.76
    }
    Text {
        x:59;y:card.inset+21;width:card.width-x-12;elide:Text.ElideRight;text:(card.systemStyle?"Windows · ":"")+card.description
        font.family:Prefs.body;font.pixelSize:13;color:card.ink;opacity:.82
    }
    Button {
        objectName:card.prefix+"Close";Accessible.name:"Закрыть"
        anchors.right:parent.right;anchors.rightMargin:6;y:card.inset-7;width:30;height:30
        text:"×";font.pixelSize:20;palette.buttonText:card.ink
        background:Rectangle {radius:15;color:"transparent";HoverPlate {}}
        onClicked:if(card.choosing)card.choosing=false;else card.action("close",0)
    }
    component Cmd:Button {
        id:c
        width:(card.width-38)/2;height:32
        font.family:Prefs.body;font.pixelSize:13;palette.buttonText:card.ink
        background:Rectangle {
            radius:card.systemStyle?6:16
            border.color:Qt.rgba(card.ink.r,card.ink.g,card.ink.b,.17)
            color:Qt.rgba(card.accent.r,card.accent.g,card.accent.b,c===done?.25:.09)
            HoverPlate {control:c}
        }
    }
    Row {
        x:15;spacing:8;anchors.bottom:parent.bottom;anchors.bottomMargin:card.winter?19:12
        visible:!card.choosing
        Cmd {id:done;objectName:card.prefix+"Done";text:"✓  Выполнено";onClicked:card.action("done",0)}
        Cmd {objectName:card.prefix+"Later";text:"Отложить  ⌄";onClicked:card.choosing=true}
    }
    Row {
        visible:card.choosing
        x:15;spacing:4;anchors.bottom:parent.bottom;anchors.bottomMargin:card.winter?19:12
        Repeater {
            model:[5,10,30,60]
            Cmd {
                required property int modelData
                objectName:card.prefix+"Delay"+modelData
                width:(card.width-42)/4;horizontalPadding:0
                text:modelData===60?"1 ч":modelData+" мин"
                onClicked:{card.choosing=false;card.action("snooze",modelData)}
            }
        }
    }
    Rectangle {
        visible:card.timed;height:2;radius:1;x:20;y:card.height-6;color:card.accent
        width:(card.width-40)*Math.max(0,1-ticker.elapsed/(card.prefs.seconds*1000))
    }
    Timer {
        id:ticker
        property int elapsed:0
        interval:50;repeat:true;running:card.visible && card.timed && !card.paused
        onTriggered:{elapsed+=interval;if(elapsed>=card.prefs.seconds*1000)card.action("timeout",0)}
    }
}
