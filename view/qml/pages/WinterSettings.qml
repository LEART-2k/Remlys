import QtQuick
import QtQuick.Controls.Basic
import "../components"
import "../styles"

Column {
    id:season
    spacing:12
    component LabelText:Text {
        font.family:Prefs.body;font.pixelSize:Prefs.px(15)
        color:Prefs.ink;elide:Text.ElideRight
    }
    component Option:Item {
        id:opt
        required property string key
        required property string title
        property string hint:""
        width:parent.width;height:hint?64:49
        Column {
            x:18;anchors.verticalCenter:parent.verticalCenter;width:toggle.x-24;spacing:3
            LabelText {text:opt.title;width:parent.width}
            LabelText {visible:!!opt.hint;text:opt.hint;font.pixelSize:Prefs.px(13);color:Prefs.muted;width:parent.width}
        }
        RemlysSwitch {
            id:toggle;objectName:"winter_"+opt.key;Accessible.name:opt.title
            anchors.right:parent.right;anchors.rightMargin:16;anchors.verticalCenter:parent.verticalCenter
            checked:opt.enabled && Prefs.data[opt.key]
            onToggled:Prefs.data[opt.key]=checked
        }
    }
    component RangeRow:Item {
        id:row
        required property string key
        required property string title
        height:50;width:parent.width
        enabled:Prefs.data.snow;opacity:enabled?1:.5
        LabelText {x:18;anchors.verticalCenter:parent.verticalCenter;text:row.title;width:bar.x-22}
        SolidSlider {
            id:bar;objectName:"winter_"+row.key;Accessible.name:row.title
            anchors.verticalCenter:parent.verticalCenter
            x:Math.min(190,parent.width*.42);width:parent.width-x-80
            from:0;to:100;value:Prefs.data[row.key]
            onMoved:Prefs.data[row.key]=Math.round(value)
        }
        LabelText {anchors.right:parent.right;anchors.rightMargin:18;anchors.verticalCenter:parent.verticalCenter;text:Math.round(bar.value)+"%"}
    }
    LabelText {text:"Сезонное оформление";font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(21)}
    Glass { festive:true;
        width:parent.width;height:top.height+10;border.color:Prefs.line
        Column {
            id:top;width:parent.width;y:5
            Option {title:"Новогоднее оформление";key:"winterEnabled"}
            Option {title:"Жидкое стекло";key:"glassEnabled"}
            Option {title:"Включать автоматически";key:"winterAuto";enabled:Prefs.data.winterEnabled;opacity:enabled?1:.5;hint:"С 1 декабря по 15 января"}
        }
    }
    LabelText {text:"Фон";font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(20)}
    Grid {
        id:gallery
        width:parent.width;spacing:12
        columns:width<360?1:width<600?2:3
        Repeater {
            model:Prefs.winterNames
            Button {
                id:tile
                required property int index
                required property string modelData
                objectName:"landscape"+index
                width:(season.width-(gallery.columns-1)*gallery.spacing)/gallery.columns;height:Math.min(190,width*.56+40)
                text:modelData
                padding:4
                highlighted:Prefs.landscape===index
                background:Glass { festive:true;hot:tile.hovered;ring:tile.highlighted || tile.visualFocus;radius:14}
                contentItem:Item {
                    Rectangle {
                        width:parent.width;height:parent.height-32;radius:10
                        color:"transparent";clip:true
                        WinterLandscape {anchors.fill:parent;styleIndex:tile.index}
                        Rectangle {
                            anchors.left:parent.left;anchors.margins:6;y:6
                            visible:tile.highlighted;width:24;height:24;radius:12;color:"#276bd8";border.color:"white"
                            Text {anchors.centerIn:parent;text:"✓";color:"white";font.bold:true}
                        }
                    }
                    LabelText {width:parent.width;anchors.bottom:parent.bottom;anchors.bottomMargin:6;horizontalAlignment:Text.AlignHCenter;text:tile.text;font.pixelSize:Prefs.px(width<200?13:14);minimumPixelSize:10;fontSizeMode:Text.HorizontalFit}
                }
                onClicked:Prefs.data.winterStyle=index
            }
        }
    }
    LabelText {text:"Эффекты";font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(20)}
    Glass { festive:true;
        width:parent.width;height:effects.height+10;border.color:Prefs.line
        Column {
            id:effects;width:parent.width;y:5
            Option {title:"Украшения интерфейса";key:"festiveTrim";hint:"Иней на стекле и подвески на главной"}
            Option {
                title:"Иней на заметках";key:"noteFrost"
                enabled:Prefs.data.festiveTrim
                opacity:enabled?1:.5
                hint:enabled?"На карточках заметок с жидким стеклом":"Сначала включите «Украшения интерфейса»"
            }
            Option {title:"Падающий снег";key:"snow"}
            RangeRow {title:"Интенсивность";key:"snowAmount"}
            RangeRow {title:"Скорость";key:"snowSpeed"}
            Option {title:"Гирлянда";key:"garland"}
            Option {title:"Обратный отсчёт";key:"countdown"}
        }
    }
}
