import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl as Impl
import QtQuick.Dialogs as D
import "../styles"
import "../components"

Item {
    id: root
    objectName:"notificationSettings"
    property alias preferences: cfg
    signal testRequested(int mode,int state)
    signal notificationAction(string action,int minutes)
    signal soundRequested(url source,real volume)
    readonly property bool busy: audioFile.visible || picker.visible
    readonly property bool compact: width<840 || height<640
    readonly property bool custom: cfg.mode!==0
    readonly property var modes:["Windows","Remlys","Комбинированный","Автоматический"]
    readonly property var skins:["Remlys","Liquid Glass","Минимализм","Новогодняя"]
    property int tab:0
    readonly property bool inTray: !!Window.window && !Window.window.visible
    readonly property int stateIndex:inTray ? 2 : Window.window && Window.window.visibility===Window.Minimized ? 1 : 0
    signal desktopAction(string notificationId,string action,int minutes)
    signal windowsRequested(string notificationId,string heading,string description)
    readonly property bool simulateWindows: typeof notesViewModel === "undefined" || !notesViewModel
    Connections {
        target: root.simulateWindows ? null : notesViewModel
        function onReminder(uid, heading, body) { root.notify(uid, heading, body) }
        function onNativeFailed(uid, heading, body, fallback) {
            root.message = "Канал Windows недоступен"
            if (fallback) {
                desktop.push(uid,heading,body,false)
                if(cfg.sound) root.listen()
            }
        }
        function onDismissRequested(uid) { desktop.dismissUid(uid) }
    }
    onDesktopAction: (uid, action, minutes) => {
        if (!simulateWindows && !uid.startsWith("test-"))
            notesViewModel.notice_action(uid,action,minutes)
    }
    onWindowsRequested: (uid, heading, description) => {
        if (!simulateWindows) notesViewModel.native_notice(uid,heading,description,false)
    }
    property alias workArea:desktop.workArea
    property alias desktopScreen:desktop.screenIndex
    function notify(uid,heading,description) {
        const mode=cfg.route(stateIndex)
        if(mode<0)return
        if(mode!==0)desktop.push(uid,heading,description,false)
        if(mode===0 || mode===2){
            if(simulateWindows)desktop.push(uid,heading,description,true)
            else windowsRequested(uid,heading,description)
        }
        if (mode===1 && cfg.archive && !simulateWindows)
            notesViewModel.native_notice(uid,heading,description,true)
        if(cfg.sound && mode!==0)listen()
    }
    NoticeStack {
        id:desktop
        prefs:cfg
        host:root.Window.window
        onResponded:(uid,action,minutes)=>{
            root.respond(action,minutes)
            root.desktopAction(uid,action,minutes)
        }
    }
    property string message:""
    readonly property int route:cfg.route(stateIndex)
    readonly property int previewRoute:route
    NoticePreferences {id:cfg}
    onVisibleChanged:if(!visible){message="";if(audio.item)audio.item.stop()}
    onTabChanged:{fields.contentY=0;message=""}
    function listen(){
        if(!cfg.sound || !cfg.activeNotices)return
        const url=cfg.tone===3 ? cfg.audioFile : Qt.resolvedUrl("tone"+cfg.tone+".wav")
        if(!url)return
        soundRequested(url,cfg.volume/100)
        audio.active=true
        if(audio.item)audio.item.preview(url,cfg.volume/100)
        else message="Для прослушивания нужен модуль Qt Multimedia"
    }
    function respond(a,m){
        notificationAction(a,m)
        message=a==="done"?"Отмечено как выполненное":a==="snooze"?"Отложено на "+m+" мин":a==="close"?"Уведомление закрыто":""
    }
    Loader {
        id:audio;active:false;source:"Listen.qml"
        onLoaded:item.failed.connect(function(){root.message="Не удалось воспроизвести звук"})
    }
    D.FileDialog {
        id:audioFile;title:"Выберите звук";nameFilters:["Звук (*.wav *.mp3 *.ogg *.flac *.m4a)"]
        onAccepted:{cfg.audioFile=selectedFile.toString();cfg.tone=3}
    }
    D.ColorDialog {
        id:picker;property string field
        onAccepted:cfg[field]=selectedColor.toString()
    }
    component Caption: Text {
        color:Prefs.ink;font.family:Prefs.body;font.pixelSize:Prefs.px(14)
        verticalAlignment:Text.AlignVCenter;wrapMode:Text.WordWrap
    }
    component Title: Caption {
        font.family:Prefs.title;font.bold:true;font.pixelSize:Prefs.px(20)
        width:parent.width
    }
    component Act: Button {
        id:act
        property bool main:false
        height:40;horizontalPadding:14;font.family:Prefs.body;font.pixelSize:Prefs.px(14)
        palette.buttonText:Prefs.ink
        opacity:enabled?1:.45
        background:Glass { festive:true;
            radius:18;hot:act.hovered;pushed:act.down
            tint:act.main?Prefs.soft:Prefs.card
            border.color:act.visualFocus?Prefs.focus:Prefs.line
        }
    }
    component Section: Column {
        width:parent.width;spacing:12;opacity:enabled?1:.47
    }
    component Line: Glass { festive:true;
        property string label
        property string field
        property real reserved:84
        width:parent.width;height:Math.max(58,txt.implicitHeight+20)
        radius:16;border.color:Prefs.line;sheen:.57
        Caption {id:txt;x:16;width:parent.width-20-parent.reserved;anchors.verticalCenter:parent.verticalCenter;text:parent.label}
    }
    component Toggle: Line {
        id:tg
        RemlysSwitch {
            id:sw;objectName:"notice_"+tg.field
            anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter
            width:52;height:34;padding:0;checked:cfg[tg.field]
            Accessible.name:tg.label
            onToggled:cfg[tg.field]=checked
        }
    }
    component Select: Line {
        id:sel
        property var choices
        property var store:cfg
        reserved:Math.min(width*.58,240)
        RemlysCombo {
            objectName:"notice_"+sel.field
            anchors.right:parent.right;anchors.rightMargin:10;anchors.verticalCenter:parent.verticalCenter
            width:sel.reserved-10;model:sel.choices;currentIndex:sel.store[sel.field]
            Accessible.name:sel.label
            onActivated:i=>sel.store[sel.field]=i
        }
    }
    component Level:Line {
        id:lv
        property int low:0
        property int high:100
        property string unit:"%"
        reserved:width*.56
        SolidSlider {
            id:slide;objectName:"notice_"+lv.field
            anchors.verticalCenter:parent.verticalCenter;x:parent.width-lv.reserved;width:lv.reserved-64
            from:lv.low;to:lv.high;stepSize:1;value:cfg[lv.field];Accessible.name:lv.label
            onMoved:cfg[lv.field]=Math.round(value)
        }
        Caption {anchors.right:parent.right;anchors.rightMargin:12;anchors.verticalCenter:parent.verticalCenter;text:cfg[lv.field]+lv.unit}
    }
    component Cards: Grid {
        id:grid
        property bool themes:false
        width:parent.width;columns:2;spacing:12
        Repeater {
            model:grid.themes?root.skins:root.modes
            Button {
                id:tile
                required property int index
                required property string modelData
                readonly property bool chosen:(grid.themes?cfg.skin:cfg.mode)===index
                objectName:(grid.themes?"skin":"modeNotice")+index
                width:(grid.width-12)/2;height:grid.themes?142:102
                Accessible.name:modelData;Accessible.selected:chosen
                onClicked:if(grid.themes)cfg.skin=index;else cfg.mode=index
                background:Glass { festive:true;
                    radius:19;hot:tile.hovered&&!tile.chosen;pushed:tile.down
                    tint:tile.chosen?Prefs.soft:Prefs.glass
                    border.color:tile.chosen||tile.visualFocus?Prefs.focus:Prefs.line
                    border.width:tile.chosen?2:1
                }
                contentItem:Item {
                    Loader {
                        active:grid.themes;enabled:false;anchors.horizontalCenter:parent.horizontalCenter;y:7
                        width:parent.width-18;height:83
                        sourceComponent:Component {
                            Rectangle {
                                radius:13
                                gradient:Gradient {
                                    GradientStop {position:0;color:["#94d4ff","#bdd9ff","#cbd3df","#132e53"][tile.index]}
                                    GradientStop {position:1;color:["#5286cc","#938ad5","#93a6bc","#6096ca"][tile.index]}
                                }
                                NoticeCard {
                                    anchors.centerIn:parent;width:334;scale:Math.min(.48,(parent.width-20)/width)
                                    skin:tile.index;prefs:cfg;sample:true;enabled:false
                                }
                            }
                        }
                    }
                    Impl.IconImage {
                        visible:!grid.themes;anchors.horizontalCenter:parent.horizontalCenter;y:6
                        source:"./mode"+tile.index+".svg";sourceSize.width:28;sourceSize.height:28;color:Prefs.ink
                    }
                    Caption {
                        y:grid.themes?95:41;width:parent.width;height:22;text:tile.modelData;horizontalAlignment:Text.AlignHCenter
                        font.weight:tile.chosen?Font.DemiBold:Font.Medium;font.pixelSize:Prefs.px(16);fontSizeMode:Text.HorizontalFit;minimumPixelSize:10;wrapMode:Text.NoWrap
                    }
                    Caption {
                        visible:!grid.themes && tile.index===3;y:64;text:"По умолчанию";color:Prefs.muted;font.pixelSize:12;anchors.horizontalCenter:parent.horizontalCenter
                    }
                    Rectangle {
                        visible:tile.chosen;anchors.right:parent.right;anchors.rightMargin:6;y:5;width:22;height:22;radius:11;color:Prefs.accent
                        Caption {anchors.centerIn:parent;text:"✓";font.bold:true;color:Prefs.contrast(Prefs.accent)}
                    }
                }
            }
        }
    }
    component Paint: Line {
        id:paint;reserved:112
        Act {
            width:47;x:parent.width-106;anchors.verticalCenter:parent.verticalCenter
            Accessible.name:paint.label
            Rectangle {anchors.centerIn:parent;width:24;height:24;radius:12;border.color:Prefs.line;color:paint.field==="accentColor"?example.accent:example.paint}
            onClicked:{picker.field=paint.field;picker.selectedColor=paint.field==="accentColor"?example.accent:example.paint;picker.open()}
        }
        Act {x:parent.width-52;width:42;anchors.verticalCenter:parent.verticalCenter;text:"↺";Accessible.name:"Сбросить цвет";onClicked:cfg[paint.field]=""}
    }
    SlidingTabs {
        id:tabs;labels:["Основные","Оформление","Звуки","Правила"];current:root.tab;prefix:"noticeTab"
        width:parent.width;y:4;onPicked:value=>root.tab=value
    }
    Flickable {
        id:fields;objectName:"noticeScroll"
        x:-10;y:56;width:root.compact?root.width+20:root.width-Math.min(450,root.width*.43)-12
        height:parent.height-y;clip:true;contentWidth:width;contentHeight:form.height+36
        boundsBehavior:Flickable.StopAtBounds;ScrollBar.vertical:ScrollBar{}
        Column {
            id:form;x:10;y:12;width:fields.width-20;spacing:16
            Section {
                visible:root.tab===0
                Toggle {label:"Включить уведомления";field:"activeNotices"}
                Section {
                    enabled:cfg.activeNotices
                    Title {text:"Режим уведомлений"}
                    Cards {}
                    Glass { festive:true;
                        width:parent.width;clip:true;radius:16;sheen:.57;border.color:Prefs.line
                        visible:height>0
                        height:cfg.mode===3?autoInfo.implicitHeight+30:0
                        Behavior on height {NumberAnimation{duration:Prefs.ms(195);easing.type:Easing.OutCubic}}
                        Caption {
                            id:autoInfo;x:16;y:15;width:parent.width-32;lineHeight:1.26
                            text:"Пока Remlys открыт, свёрнут или находится в трее, уведомления показывает само приложение. После полного выхода напоминания передаются Windows. Для этого выбери «Выйти» в меню значка Remlys в трее."
                        }
                    }
                    Select {label:"Напоминать о событиях";field:"alarm";store:Prefs.data;choices:["Не напоминать","В момент начала","За 5 минут","За 15 минут","За 30 минут","За час","За день"]}
                }
            }
            Section {
                visible:root.tab===1
                Caption {visible:!root.custom;width:parent.width;text:"Для оформления выберите режим с уведомлениями Remlys."}
                Section {
                    enabled:root.custom && cfg.activeNotices
                    Title {text:"Тема уведомления"}
                    Cards {themes:true}
                    Toggle {visible:cfg.skin===3;label:"Декоративные эффекты";field:"decoration"}
                    Level {visible:cfg.skin===3 && cfg.decoration;label:"Интенсивность";field:"intensity"}
                    Paint {label:"Цвет фона";field:"backgroundColor"}
                    Paint {label:"Акцентный цвет";field:"accentColor"}
                    Level {label:"Прозрачность";field:"transparency"}
                    Level {label:"Размытие";field:"blur"}
                    Select {label:"Размер";field:"sizeIndex";choices:["Компактный","Обычный","Крупный"]}
                    Level {label:"Длительность";field:"seconds";low:2;high:30;unit:" с"}
                    Select {label:"Появление";field:"appear";choices:["Плавное","Сдвиг","Масштаб","Без анимации"]}
                    Select {label:"Исчезновение";field:"disappear";choices:["Плавное","Сдвиг","Масштаб","Без анимации"]}
                }
            }
            Section {
                visible:root.tab===2;enabled:cfg.activeNotices
                Title {text:"Звук уведомлений"}
                Toggle {label:"Включить звук";field:"sound"}
                Section {
                    enabled:cfg.sound && root.custom
                    Level {label:"Громкость";field:"volume"}
                    Select {label:"Мелодия";field:"tone";choices:["Мягкий звон","Капли","Аккорд"].concat(cfg.audioFile?["Свой звук"]:[])}
                    Act {width:parent.width;text:"Загрузить свой звук";onClicked:audioFile.open()}
                    Caption {visible:cfg.tone===3;width:parent.width;text:cfg.audioFile.split("/").pop();elide:Text.ElideMiddle;maximumLineCount:1}
                    Act {objectName:"listenNotice";main:true;width:parent.width;text:"▷  Прослушать";onClicked:root.listen()}
                }
                Caption {width:parent.width;color:Prefs.muted;text:"Своя мелодия применяется к уведомлениям Remlys. Системный звук настраивается в Windows."}
                Toggle {label:"Исключить повторное воспроизведение звука";field:"singleSound"}
            }
            Section {
                visible:root.tab===3;enabled:cfg.activeNotices
                Title {text:"Тихие часы"}
                Toggle {label:"Не беспокоить";field:"quiet"}
                Row {
                    visible:cfg.quiet;spacing:10
                    Repeater {
                        model:["startTime","endTime"]
                        Row {
                            spacing:6
                            Caption {text:index?"до":"с";height:38}
                            TextField {
                                width:92;height:38;inputMask:"99:99";color:Prefs.ink;horizontalAlignment:Text.AlignHCenter
                                text:cfg[modelData];font.pixelSize:16
                                background:Glass { festive:true;radius:12;color:Prefs.card;border.color:Prefs.line}
                                onEditingFinished:if(/^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(text))cfg[modelData]=text;else text=cfg[modelData]
                            }
                        }
                    }
                }
                Toggle {label:"Отключать уведомления во время полноэкранных игр";field:"games"}
                Toggle {label:"Сохранять уведомления Remlys в центре уведомлений Windows без повторного всплытия";field:"archive";enabled:root.custom;opacity:enabled?1:.45}
                Caption {width:parent.width;color:Prefs.muted;text:"Проверка игрового режима доступна, пока Remlys запущен. На тестовый показ тихие часы и игры не влияют."}
            }
            Item {id:placeholder;width:parent.width;height:root.compact?side.height:0;visible:root.compact}
        }
    }
    Column {
        id:side
        parent:root.compact?placeholder:root
        width:root.compact?placeholder.width:Math.min(450,root.width*.43)
        x:root.compact?0:root.width-width;y:root.compact?0:68
        spacing:13
        Title {text:"Предпросмотр"}
        Rectangle {
            width:parent.width;height:198;radius:22
            gradient:Gradient {
                GradientStop {position:0;color:Prefs.dark?"#364460":"#c7e6ff"}
                GradientStop {position:1;color:Prefs.dark?"#2d2845":"#ccd1fc"}
            }
            Item {
                anchors.fill:parent;clip:true
                layer.enabled:cfg.blur>0 && root.previewRoute!==0
                layer.effect:SoftBlur {blur:cfg.blur/100;blurMax:40}
                Repeater {
                    model:4
                    Rectangle {
                        x:parent.width*.14+index*29;y:20-index*21;width:parent.width;height:420;radius:width/2
                        color:"transparent";border.width:17;border.color:"#48ffffff"
                        opacity:root.previewRoute===0?.34:.95-cfg.blur*.006
                    }
                }
            }
            NoticeCard {
                id:example;anchors.centerIn:parent;width:Math.min(parent.width-24,root.previewRoute===0?364:[316,364,420][cfg.sizeIndex])
                prefs:cfg;systemStyle:root.previewRoute===0;skin:systemStyle?0:cfg.skin
                onAction:(a,m)=>root.respond(a,m)
            }
        }
        Act {
            objectName:"testNotice";width:parent.width;main:true;enabled:cfg.activeNotices
            text:"Отправить тестовое уведомление"
            onClicked:{
                root.message=""
                root.testRequested(root.previewRoute,root.stateIndex)
                root.notify("test-"+Date.now(),"Встреча с командой","Начало через 5 минут")
            }
        }
        Caption {
            width:parent.width;color:Prefs.muted;font.pixelSize:Prefs.px(13)
            text:root.message || (root.route<0?"Уведомления выключены":"На рабочем столе · "+root.modes[root.previewRoute]+(root.route!==1 && root.simulateWindows?" (имитация Windows)":""))
        }
        Item {
            visible:root.tab===1 && root.custom
            width:parent.width;height:26
            Title {text:"Расположение"}
            Caption {
                anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter
                text:monitor.labels[cfg.corner];color:Prefs.muted
            }
        }
        PositionMonitor {
            id:monitor
            visible:root.tab===1 && root.custom
            enabled:cfg.activeNotices
            width:parent.width
            corner:cfg.corner
            onPicked:value=>cfg.corner=value
        }
    }
}
