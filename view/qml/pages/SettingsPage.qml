import "../notifications"
import "../components"
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl as Impl
import QtQuick.Dialogs as Dialogs
import "../styles"

Item {
    id: page
    objectName:"settingsPage"
    property var search
    property var editor
    property int section:0
    property int lookTab:0
    readonly property int pad:sub.width<720?18:30
    readonly property bool narrow:sub.width<760
    readonly property var categories:[
        ["Основные","Язык, запуск и стартовая страница","settings/sliders"],
        ["Персонализация","Тема, цвета, шрифты и анимации","settings/palette"],
        ["Уведомления","Режимы, оформление, звуки и правила","icons/bell"],
        ["Заметки и редактор","Цвет записи, разлиновка и формат текста","settings/pen"],
        ["Календарь","Режим просмотра, время и события","icons/calendar"],
        ["Горячие клавиши","Сочетания клавиш для быстрых действий","settings/keys"],
        ["Хранилище и данные","Удалённые записи и история поиска","settings/store"],
        ["О программе","BBBW Studio, авторы и частые вопросы","settings/info"]
    ]
    readonly property var sections:[
        [
            ["Язык приложения","label","Русский"],
            ["Стартовая страница","startPage",["Главная","Заметки","Расписание","Напоминания"]],
            ["Кнопка «Главная» на панели","showHome"],
            ["Сворачивать панель при запуске","compact"],
            ["Подтверждать удаление","confirmDelete"]
        ],
        [
            ["Акцентный цвет","accent"],
            ["Шрифт интерфейса","typeface",["Jost + Inter","Inter","Системный"]],
            ["Размер текста","scalePercent",90,115,1],
            ["Анимации","animations"],
            ["Размытие фона","blur",0,100,1],
            ["Приветствие на главной","greeting"],
            ["Гифки на главной","mascot"]
        ],
        [
            
        ],
        [
            ["Открывать заметки для просмотра","readNotes"],
            ["Цвет новой записи","entryColor"],
            ["Разлиновка редактора","ruled"],
            ["Размер текста в редакторе","textSize",14,24,1],
            ["Показывать количество слов","wordCount"],
            ["Порядок заметок","sortMode",["Сначала закреплённые","По названию"]]
        ],
        [
            ["Выделять выходные","highlightWeekends"],
            ["Вид расписания при запуске","scheduleView",["День","Неделя","Месяц","Год"]],
            ["Календарь напоминаний","reminderView",["День","Неделя","Месяц","Год"]],
            ["Напоминание о новом событии","alarm",["Без напоминания","В момент начала","За 5 минут","За 15 минут","За 30 минут","За час","За день"]],
            ["Длительность события","durationIndex",["15 минут","30 минут","1 час","1 ч 30 мин","2 часа"]],
            ["Шаг перемещения событий","snapIndex",["1 минута","5 минут","10 минут","15 минут","30 минут"]]
        ],
        [
            ["Поиск по записям","searchKey",["Ctrl+K","Ctrl+F","Alt+K"]],
            ["Сохранить запись","label","Ctrl + S"],
            ["Закрыть редактор или вернуться назад","label","Esc"]
        ],
        [
            ["Хранить удалённые записи","trashDays"],
            ["История поиска в этом сеансе","keepHistory"],
            ["Недавние запросы","clear"],
            ["Хранилище","label","remlys.db"]
        ],
        [
            ["Версия","label",Prefs.releaseLabel],
            ["Интерфейс","label","Qt Quick · QML"],
            ["Проект на GitHub","github"]
        ]
    ]
    readonly property var hints:[
        "Стартовая страница и состояние панели применятся при следующем запуске.",
        "",
        "Для напоминаний после выхода выбери автоматический режим и разреши уведомления в Windows.",
        "",
        "Начальный вид календаря применяется после перезапуска.",
        "",
        "Записи сохраняются на этом устройстве. Срок хранения отсчитывается с момента удаления. История поиска доступна до закрытия приложения.",
        "Remlys — личный органайзер для заметок, расписания и напоминаний."
    ]
    property bool selected:true
    onSectionChanged:{detail.contentY=0;reveal.restart()}
    onLookTabChanged:{detail.contentY=0;reveal.restart()}
    NumberAnimation {id:reveal;target:settingsColumn;property:"opacity";from:.48;to:1;duration:Prefs.ms(175)}
    component Heading:Text {
        font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(21);color:Prefs.ink
    }
    component Action:Button {
        id:a
        font.family:Prefs.body;font.pixelSize:Prefs.px(14)
        height:38;leftPadding:16;rightPadding:16
        palette.buttonText:Prefs.ink
        background:Glass { festive:true;radius:15;color:Prefs.card;hot:a.hovered;pushed:a.down;border.color:a.visualFocus?Prefs.focus:Prefs.line}
    }
    SettingsNavigation {
        id:navigation;x:12;y:14;height:parent.height-28
        width:page.width<850?72:Math.min(280,Math.max(229,page.width*.216))
        categories:page.categories;current:page.section
        onPicked:value=>page.section=value
    }
    Item {
        id:sub
        readonly property int active:page.section
        anchors.left:navigation.right;anchors.right:parent.right;height:parent.height
        Heading {x:page.pad;y:22;text:page.categories[sub.active][0];font.pixelSize:Prefs.px(page.narrow?26:32)}
        SlidingTabs {
            x:page.pad;y:76;width:parent.width-2*x
            visible:sub.active===1
            stretch:true;labels:["Оформление","Шрифты","Анимации","Сезоны"];current:page.lookTab;prefix:"lookTab"
            onPicked:value=>page.lookTab=value
        }
        NotificationSettings {
            id: notices
            visible: page.section===2 && page.selected
            anchors.fill: parent
            anchors.topMargin: 76
            anchors.leftMargin: page.pad
            anchors.rightMargin: page.pad
        }
        Flickable {
            id:detail
            visible:sub.active!==2
            anchors.fill:parent;anchors.topMargin:sub.active===1?127:72;anchors.bottomMargin:16
            contentWidth:width;contentHeight:settingsColumn.height+28
            clip:true;boundsBehavior:Flickable.StopAtBounds
            ScrollBar.vertical:ScrollBar{}
            Column {
                id:settingsColumn;x:page.pad;y:8;width:parent.width-2*x;spacing:12
                WinterSettings {width:parent.width;visible:sub.active===1 && page.lookTab===3}
                Loader {width:parent.width;active:sub.active===7;visible:active;source:"AboutStudio.qml"}
                SettingsSample {visible:sub.active>=5 && sub.active!==7;section:sub.active;editor:page.editor}
                Column {
                    visible:sub.active===1 && page.lookTab===0;width:parent.width;spacing:16
                    Heading {text:"Тема приложения";font.pixelSize:Prefs.px(21)}
                    Grid {
                        id:previews
                        width:parent.width;spacing:page.narrow?10:18
                        columns:Prefs.data.extraPalette?(width<500?2:4):3
                        Repeater {
                            model:Prefs.data.extraPalette?[0,1,2,3]:[0,1,2]
                            delegate:Item {
                                required property int modelData
                                width:(previews.width-previews.spacing*(previews.columns-1))/previews.columns
                                height:preview.height
                                ThemePreview {id:preview;index:parent.modelData;width:parent.width}
                            }
                        }
                    }
                    Glass { festive:true;
                        id:glassSetting
                        width:parent.width
                        height:Prefs.liquid?127:74
                        radius:18
                        tint:Prefs.liquid?Prefs.glass:Prefs.card
                        border.color:Prefs.line
                        Behavior on height {NumberAnimation{duration:Prefs.ms(195);easing.type:Easing.OutCubic}}
                        Rectangle {
                            x:16;y:17;width:40;height:40;radius:13;color:Prefs.soft
                            Impl.IconImage {
                                anchors.centerIn:parent;sourceSize:Qt.size(24,24)
                                source:"../assets/settings/glass.svg";color:Prefs.ink
                            }
                        }
                        Column {
                            x:68;anchors.verticalCenter:effectToggle.verticalCenter;spacing:3
                            width:effectToggle.x-x-8
                            Text {text:"Жидкое стекло";font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(18);color:Prefs.ink}
                            Text {
                                text:page.narrow?"Объём и прозрачность":"Полупрозрачные панели, объёмные кнопки и блики"
                                font.family:Prefs.body;font.pixelSize:Prefs.px(13);color:Prefs.muted
                                width:parent.width;elide:Text.ElideRight
                            }
                        }
                        Loader {
                            id:effectToggle
                            anchors.right:parent.right;anchors.rightMargin:18;y:20
                            property string key:"glassEnabled"
                            property var spec:["Жидкое стекло"]
                            sourceComponent:toggle
                        }
                        Item {
                            y:72;width:parent.width;height:46
                            visible:opacity>0;enabled:Prefs.liquid
                            opacity:Prefs.liquid?1:0
                            Behavior on opacity {NumberAnimation{duration:Prefs.ms(155)}}
                            Rectangle {x:18;width:parent.width-36;height:1;color:Prefs.line}
                            Text {
                                x:20;y:16;text:"Прозрачность";color:Prefs.ink
                                font.family:Prefs.body;font.pixelSize:Prefs.px(14)
                            }
                            Loader {
                                anchors.right:parent.right;anchors.rightMargin:18;y:8
                                property string key:"transparency"
                                property var spec:["Прозрачность","transparency",0,75,1]
                                sourceComponent:rangeItem
                            }
                        }
                    }
                }
                Repeater {
                    model:sub.active===7?[]:page.sections[sub.active]
                    Glass { festive:true;
                        id:setting
                        required property int index
                        trimVariant:index
                        required property var modelData
                        property string key:modelData[1]
                        property bool colors:key==="accent"||key==="entryColor"
                        property bool stacked:key==="startPage" || caption.implicitWidth+widget.width+64>width
                        visible:sub.active!==1 || page.lookTab===(key==="accent"||key==="blur"?0:key==="typeface"||key==="scalePercent"?1:2)
                        width:settingsColumn.width
                        height:stacked?widget.height+62:Math.max(66,widget.height+24)
                        radius:18;sheen:.57;border.color:Prefs.line;tint:Prefs.glass
                        Text {
                            id:caption;text:setting.modelData[0];x:18
                            y:setting.stacked?13:(parent.height-height)/2
                            font.family:Prefs.body;font.pixelSize:Prefs.px(15);font.weight:Font.Medium;color:Prefs.ink
                        }
                        Loader {
                            id:widget
                            property string key:setting.key
                            property var spec:setting.modelData
                            x:setting.stacked?18:parent.width-width-18
                            y:setting.stacked?44:(parent.height-height)/2
                            sourceComponent:key==="startPage"?launchTiles:key==="trashDays"?retention:setting.colors?swatches:key==="label"?(sub.active===5?keycaps:labelItem):key==="clear"||key==="github"?actionItem:
                                spec.length===2?toggle:spec.length===3?selector:rangeItem
                        }
                    }
                }
                Heading {visible:(sub.active===1 && page.lookTab!==3) || sub.active===3 || sub.active===4;text:"Предпросмотр";topPadding:6}
                SettingsSample {visible:(sub.active===1 && page.lookTab!==3) || sub.active===3 || sub.active===4;section:sub.active;editor:page.editor}
                Text {
                    visible:sub.active!==7 && !!text;topPadding:18;text:page.hints[sub.active];wrapMode:Text.WordWrap;width:parent.width
                    color:Prefs.muted;font.family:Prefs.body;font.pixelSize:Prefs.px(14)
                }
                Item {
                    width:parent.width;height:70;visible:sub.active===1
                    Action {objectName:"resetLook";anchors.right:parent.right;y:20;text:"Восстановить по умолчанию";onClicked:resetDialog.open()}
                }
            }
        }
    }
    Component {
        id:launchTiles
        Grid {
            id:launch;width:settingsColumn.width-36;spacing:10;columns:width<580?2:4
            Repeater {
                model:spec[2]
                Button {
                    id:option;objectName:"startPage"+index
                    width:(launch.width-(launch.columns-1)*launch.spacing)/launch.columns;height:78
                    readonly property bool chosen:Prefs.data.startPage===index
                    Accessible.name:modelData;Accessible.selected:chosen
                    onClicked:Prefs.data.startPage=index
                    background:Glass { festive:true;
                        radius:15;tint:option.chosen?Prefs.soft:Prefs.panel;hot:option.hovered&&!option.chosen;pushed:option.down
                        raised:option.chosen;border.color:option.chosen||option.visualFocus?Prefs.focus:Prefs.line
                    }
                    contentItem:Column {
                        spacing:6;topPadding:6
                        Impl.IconImage {anchors.horizontalCenter:parent.horizontalCenter;source:"../assets/icons/"+["home","notes","calendar","bell"][index]+".svg";sourceSize:Qt.size(22,22);color:Prefs.ink}
                        Text {width:parent.width;text:modelData;horizontalAlignment:Text.AlignHCenter;font.family:Prefs.body;font.pixelSize:Prefs.px(14);font.bold:option.chosen;color:Prefs.ink}
                    }
                    Text {anchors.right:parent.right;anchors.rightMargin:10;y:6;text:"✓";visible:option.chosen;color:Prefs.ink}
                }
            }
        }
    }
    Component {
        id:keycaps
        Row {
            spacing:7
            Repeater {
                model:spec[2].split(" + ")
                Glass { festive:true;
                    width:cap.implicitWidth+24;height:35;radius:10;color:Prefs.panel;border.color:Prefs.line
                    Text {id:cap;anchors.centerIn:parent;text:modelData;color:Prefs.ink;font.family:Prefs.body;font.pixelSize:Prefs.px(14);font.weight:Font.DemiBold}
                }
            }
        }
    }
    Component {
        id:labelItem
        Text {text:spec[2];font.family:Prefs.body;font.pixelSize:Prefs.px(15);color:Prefs.muted}
    }
    Component {
        id:actionItem
        Action {
            text:key==="github"?"Открыть GitHub ↗":"Очистить ("+page.search.history.length+")"
            enabled:key==="github"||page.search.history.length>0
            opacity:enabled?1:0.55
            onClicked:if(key==="github")Qt.openUrlExternally("https://github.com/LEART-2k/Remlys");else page.search.history=[]
        }
    }
    Component {
        id:retention
        Row {
            spacing:8
            Repeater {
                model:[7,15,30]
                Action {
                    required property int modelData
                    objectName:"keep_"+modelData
                    text:(Prefs.data.trashDays===modelData?"✓ ":"")+modelData+" дн."
                    onClicked:page.setDays(modelData)
                }
            }
            Action {objectName:"customDays";text:[7,15,30].includes(Prefs.data.trashDays)?"Свой срок":"Свой срок · "+Prefs.data.trashDays;onClicked:{days.value=Prefs.data.trashDays;custom.open()}}
        }
    }
    property int proposedDays:15
    function setDays(n){
        proposedDays=Math.min(30,Math.max(1,n))
        if(editor.expiredCount(proposedDays)>0) shorten.open()
        else Prefs.data.trashDays=proposedDays
    }
    RemlysDialog {
        id:custom;title:"Срок хранения (1–30 дней)";width:365;anchors.centerIn:parent;modal:true
        contentItem:SpinBox {id:days;objectName:"daysInput";from:1;to:30;editable:true;value:15}
        acceptLabel:"Применить"; acceptName:"saveDays"
        onAccepted:page.setDays(days.value)
    }
    RemlysDialog {
        id:shorten;anchors.centerIn:parent;modal:true;width:350
        title:"Сократить срок хранения?"
        contentItem:Text {wrapMode:Text.Wrap;color:Prefs.ink;text:"Записей, которые будут удалены навсегда — "+(page.editor?page.editor.expiredCount(page.proposedDays):0)+". Восстановить их будет нельзя."}
        acceptLabel:"Сократить"; acceptName:"shortenDays";danger:true
        onAccepted:Prefs.data.trashDays=page.proposedDays
    }
    Component {
        id:toggle
        RemlysSwitch {
            id:sw
            objectName:"pref_"+key
            Accessible.name:spec[0]
            implicitWidth:52;implicitHeight:34
            checked:Prefs.data[key]
            onToggled:{
                Prefs.data[key]=checked
                if(key==="keepHistory"&&!checked) page.search.history=[]
            }
        }
    }
    Component {
        id:selector
        RemlysCombo {
            id:combo;palette.text:Prefs.ink;palette.buttonText:Prefs.ink;objectName:"pref_"+key
            implicitWidth:page.narrow?210:300;implicitHeight:38
            Accessible.name:spec[0]
            model:spec[2];font.family:Prefs.body;font.pixelSize:Prefs.px(14)
            currentIndex:Prefs.data[key]
            onActivated:i=>Prefs.data[key]=i

        }
    }
    Component {
        id:rangeItem
        Row {
            spacing:10
            SolidSlider {
                id:slider;objectName:"pref_"+key
                Accessible.name:spec[0]
                width:page.narrow?Math.min(152,Math.max(92,settingsColumn.width-258)):246;height:34
                from:spec[2];to:spec[3];stepSize:spec[4]
                value:Prefs.data[key]
                onMoved:Prefs.data[key]=Math.round(value)
            }
            Text {anchors.verticalCenter:parent.verticalCenter;width:60;horizontalAlignment:Text.AlignRight;text:Math.round(slider.value)+(key==="textSize"?" px":" %");font.family:Prefs.body;font.pixelSize:14;color:Prefs.ink}
        }
    }
    Component {
        id:swatches
        Row {
            id: paletteRow
            property string field: key==="accent" && Prefs.extended ? "extraAccent" : key
            property int taps: 0
            Timer {id: pauseTimer;interval:1200;onTriggered:paletteRow.taps=0}
            spacing:page.narrow?8:13
            Repeater {
                model:Prefs.colors
                Button {
                    id:dot
                    objectName:key+index
                    width:page.narrow?30:34;height:width
                    Accessible.name:modelData
                    onClicked: {
                        Prefs.data[paletteRow.field]=modelData
                        if(key==="accent" && index===6 && !Prefs.extended) {
                            pauseTimer.restart()
                            if(++paletteRow.taps===7) {
                                paletteRow.taps=0
                                Prefs.applyMode(3)
                            }
                        } else paletteRow.taps=0
                    }
                    background:Rectangle {
                        radius:width/2;color:modelData;border.color:dot.visualFocus?Prefs.ink:"transparent"
                        HoverPlate {control:dot}
                        Text {anchors.centerIn:parent;text:Prefs.data[paletteRow.field]===modelData?"✓":"";color:Prefs.contrast(parent.color);font.pixelSize:19;font.bold:true}
                    }
                }
            }
            Button {
                id:custom
                objectName:"customColor"
                property bool own:Prefs.colors.indexOf(Prefs.data[paletteRow.field])<0
                width:page.narrow?30:34;height:width
                text:"+";font.pixelSize:19;padding:0;Accessible.name:"Свой цвет"
                palette.buttonText:own?Prefs.contrast(circle.color):Prefs.ink
                background:Rectangle {id:circle;radius:width/2;border.color:Prefs.line;color:custom.own?Prefs.data[paletteRow.field]:Prefs.surface}
                onClicked:{colorPicker.field=paletteRow.field;colorPicker.selectedColor=Prefs.data[paletteRow.field];colorPicker.open()}
            }
        }
    }
    Dialogs.ColorDialog {
        id:colorPicker
        property string field
        title:"Выберите цвет"
        onAccepted:Prefs.data[field]=selectedColor.toString()
    }
    RemlysDialog {
        id:resetDialog;modal:true;anchors.centerIn:parent
        title:"Сбросить оформление?"
        Label {text:"Записи и остальные настройки сохранятся."}
        acceptLabel:"Сбросить"; acceptName:"resetAccept"
        onAccepted:Prefs.resetLook()
    }
}
