import QtQuick
import QtQuick.Controls.impl as Impl
import "../styles"

Glass { festive:true;
    id:sample
    required property int section
    required property var editor
    readonly property bool notes:section===3
    readonly property bool calendar:section===4
    readonly property date today:new Date()
    width:parent.width;height:calendar?146:section===1||notes?154:94
    radius:18;border.color:Prefs.line;sheen:.62
    component Ink:Text {
        font.family:Prefs.body;font.pixelSize:Prefs.px(14);color:Prefs.ink
        elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
    }
    Row {
        x:16;anchors.verticalCenter:parent.verticalCenter;spacing:16
        visible:sample.section>=5
        Rectangle {
            width:54;height:54;radius:17;color:Prefs.soft
            Impl.IconImage {
                visible:sample.section!==7;source:"../assets/settings/"+(sample.section===5?"keys":"store")+".svg"
                anchors.centerIn:parent;sourceSize:Qt.size(27,27);color:Prefs.ink
            }
            Ink {visible:sample.section===7;text:"R";anchors.centerIn:parent;font.family:Prefs.title;font.bold:true;font.pixelSize:30}
        }
        Column {
            anchors.verticalCenter:parent.verticalCenter;spacing:3
            Ink {font.bold:true;font.family:Prefs.title;font.pixelSize:Prefs.px(20)
                text:sample.section===5?"Быстрые действия":sample.section===6?"Локальные данные":Prefs.releaseLabel}
            Ink {
                color:Prefs.muted;width:sample.width-110
                text:sample.section===5?"Комбинации клавиш в приложении":sample.section===6 && sample.editor?
                    "Записей — "+sample.editor.records.length+"     Удалённых — "+sample.editor.deleted.length:"Личный органайзер"
            }
        }
    }
    Column {
        visible:sample.calendar;x:18;y:14;spacing:7
        Ink {text:Qt.locale("ru_RU").standaloneMonthName(sample.today.getMonth())+" "+sample.today.getFullYear();font.capitalization:Font.Capitalize;font.family:Prefs.title;font.pixelSize:20;font.bold:true}
        Row {
            Repeater {
                model:["Пн","Вт","Ср","Чт","Пт","Сб","Вс"]
                Rectangle {
                    width:(sample.width-36)/7;height:79;radius:12
                    readonly property int offset:index-(sample.today.getDay()+6)%7
                    readonly property bool weekend:Prefs.data.highlightWeekends && index>=5
                    color:offset===0?Prefs.soft:weekend?"#15eb5070":"transparent"
                    Column {
                        anchors.centerIn:parent;spacing:6
                        Ink {anchors.horizontalCenter:parent.horizontalCenter;text:modelData;color:parent.parent.weekend?(Prefs.dark?"#ff99ad":"#af304e"):Prefs.muted}
                        Ink {anchors.horizontalCenter:parent.horizontalCenter;text:new Date(sample.today.getFullYear(),sample.today.getMonth(),sample.today.getDate()+parent.parent.offset).getDate();font.bold:true;font.pixelSize:19}
                    }
                }
            }
        }
    }
    Item {
        visible:sample.notes || sample.section===1
        anchors.fill:parent;anchors.margins:17
        Rectangle {width:5;radius:2;height:parent.height;color:sample.notes?Prefs.data.entryColor:Prefs.accent}
        Ink {
            x:19;font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(21)
            text:sample.notes?"Идеи для проекта":"Напоминания"
        }
        Column {
            x:19;y:37;spacing:0;visible:sample.notes
            Repeater {model:2
                Item {width:sample.width-76;height:32
                    Ink {width:parent.width;text:index?"Подготовить макеты настроек":"Обсудить дизайн с командой";font.pixelSize:Prefs.data.textSize}
                    Rectangle {visible:Prefs.data.ruled;y:31;width:parent.width;height:1;color:Prefs.line}
                }
            }
        }
        Ink {visible:sample.notes && Prefs.data.wordCount;anchors.bottom:parent.bottom;anchors.right:parent.right;text:"7 слов";color:Prefs.muted;font.pixelSize:12}
        Row {
            x:18;y:38;spacing:6;visible:!sample.notes
            Repeater {
                model:sample.width<580?["Все","Сегодня","Предстоящие"]:["Все","Сегодня","Предстоящие","Выполненные"]
                Rectangle {
                    height:31;width:lab.implicitWidth+24;radius:16
                    color:index===0?Prefs.soft:Prefs.panel;border.color:Prefs.line
                    Ink {id:lab;anchors.centerIn:parent;text:modelData;font.pixelSize:Prefs.px(13)}
                }
            }
        }
        Ink {visible:!sample.notes;x:22;y:88;text:"○    Встреча с командой";font.weight:Font.Medium}
        Ink {visible:!sample.notes;anchors.right:parent.right;y:88;text:"19:00";color:Prefs.muted}
    }
}
