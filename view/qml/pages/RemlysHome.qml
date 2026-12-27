import "../components"
import "../styles"
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Controls.impl as Impl

Item {
    id: welcome
    readonly property Item createTarget:create
    Theme { id: appTheme }
    objectName: "homePage"
    FontLoader {
        id: greetingFont
        source: appTheme.headingFont
    }

    property string fontName
    property Item navigation
    // Оба входа в меню создания передают один сигнал.
    signal createRequested
    Connections {
        target: welcome.navigation
        function onCreateRequested() {
            welcome.createRequested();
        }
    }
    signal recentRequested

    // Случайная пара выбирается один раз при создании стартового экрана.
    readonly property var greetings: ["Привет! Что запишем сегодня?", "С возвращением! Какие планы?", "Привет! Что важно не забыть?", "Рад тебя видеть! С чего начнём?", "Привет! Есть идея для заметки?", "Привет! О чём тебе напомнить?"]
    readonly property var clips: ["wave.gif", "read.gif", "dream.gif", "pencil.gif", "tea.gif"]
    Component.onCompleted: {
        welcome.normalMessage = greetings[Math.floor(Math.random() * greetings.length)];

    }

    readonly property string chosenClip: clips[Math.floor(Math.random() * clips.length)]
    property string normalMessage
    property date localTime: new Date()
    property string versionText: Prefs.releaseLabel
    readonly property double minute: Math.floor(localTime.getTime()/60000)
    function instant(r, time) {
        const d=r.date.split("."), t=(time||"00:00").split(":")
        return new Date(+d[2],d[1]-1,+d[0],+t[0],+t[1]).getTime()
    }
    readonly property var upcomingItems: editor ? editor.records.map(r=>r.nextDate?Object.assign({},r,{date:r.nextDate}):r).filter(r => {
        if(!r.kind || r.done || !r.date) return false
        const end=r.allDay?"23:59":r.finish||r.begin
        return instant(r,end)>=minute*60000
    }).sort((a,b)=>instant(a,a.begin)-instant(b,b.begin)).slice(0,5) : []
    onVisibleChanged:if(visible)localTime=new Date()
    signal searchRequested(string query)
    property Item editor
    property bool showAll: false
    readonly property var importantItems: editor ? editor.records.filter(r => r.important)
        .sort((a,b) => (b.recentAt || 0) - (a.recentAt || 0) || a.uid.localeCompare(b.uid)) : []
    onImportantItemsChanged: if (importantItems.length <= 3) showAll = false
    function subtitle(entry, now) {
        if (!entry.kind) return "Заметка"
        if (!entry.date) return entry.kind === 1 ? "Расписание" : "Напоминание"
        const ru = Qt.locale("ru_RU")
        const date = Date.fromLocaleDateString(ru, entry.date, "dd.MM.yyyy")
        const tomorrow = new Date(now.getFullYear(), now.getMonth(), now.getDate()+1)
        const label = isNaN(date.getTime()) ? entry.date
            : date.toDateString() === now.toDateString() ? "Сегодня"
            : date.toDateString() === tomorrow.toDateString() ? "Завтра"
            : ru.toString(date, date.getFullYear() === now.getFullYear() ? "d MMMM" : "dd.MM.yyyy")
        return label + (entry.allDay ? ", весь день" : entry.begin ? ", " + entry.begin : "")
    }
    Timer {
        interval: 1000
        running: welcome.visible
        repeat: true
        onTriggered: welcome.localTime = new Date()
    }
    Column {
        anchors.right: parent.right
        anchors.rightMargin: 40
        y: welcome.height < 700 ? 10 : 21
        Text {
            objectName: "homeClock"
            MouseArea {
                anchors.fill: parent
                property int taps: 0
                Timer { id: timeout; interval:1200; onTriggered:parent.taps=0 }
                onClicked: {
                    timeout.restart()
                    if(++taps===7) {
                        taps=0
                        Prefs.applyMode(3)
                    }
                }
            }
            anchors.right: parent.right
            text: Qt.formatTime(welcome.localTime, "HH:mm")
            font.family: Prefs.title
            font.bold: true
            font.pixelSize: 30
            color: Prefs.extended ? Prefs.accent : appTheme.ink
        }
        Text {
            objectName: "homeDate"
            anchors.right: parent.right
            text: {
                const dateText = Qt.locale("ru_RU").toString(welcome.localTime, "dddd, d MMMM");
                return dateText.charAt(0).toUpperCase() + dateText.slice(1);
            }
            font.family: welcome.fontName
            font.pixelSize: Prefs.px(14)
            color: Prefs.muted
        }
    }
    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.topMargin: welcome.height < 700 ? 74 : 94
        anchors.bottomMargin: welcome.height < 700 ? 86 : 108
        contentWidth: width
        contentHeight: Math.max(height, centerBlock.height+12)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }
        Column {
            id: centerBlock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(0, (viewport.height - height) / 2)
            width: Math.max(1, Math.min(720, viewport.width - 64))
            spacing: welcome.height < 700 ? 10 : 22
            Column {
                width: parent.width

                spacing: 14
                AnimatedImage {
                    objectName:"winterCat"
                    visible:Prefs.winter && Prefs.data.mascot && !Prefs.extended
                    anchors.horizontalCenter:parent.horizontalCenter
                    height:Math.min(175,welcome.height*.2);width:height*1.1
                    fillMode:Image.PreserveAspectFit
                    source:visible ? "../assets/gifs/winter/" + welcome.chosenClip : ""
                    playing:visible && Prefs.data.animations
                }
                Text {
                    id: message
                    visible: Prefs.data.greeting
                    objectName: "homeGreeting"
                    width: parent.width
                    text: Prefs.extended ? decodeURIComponent(Qt.atob("JUQwJTk1JUQxJTg5JUQxJTkxJTIwJUQwJUJFJUQwJUI0JUQwJUJEJUQxJTgzJTJDJTIwRGFybGluZyUzRiUyMCVEMCVBRiUyMCVEMCVCRiVEMSU4MCVEMCVCRSUyMCVEMCVCNyVEMCVCMCVEMCVCQyVEMCVCNSVEMSU4MiVEMCVCQSVEMSU4MyVFMiU4MCVBNg==")) : Prefs.winter ? "Привет! Что задумали?" : welcome.normalMessage
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.family: greetingFont.status === FontLoader.Ready ? Prefs.title : welcome.fontName
                    font.pixelSize: Math.max(24, Math.min(34, welcome.width / 23))
                    font.weight: Font.Bold
                    font.italic: false
                    font.letterSpacing: 0
                    color: appTheme.ink
                }
                Loader {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(174,welcome.height*0.2);height:width
                    visible: active
                    active: Prefs.extended && welcome.visible && Prefs.data.mascot
                    sourceComponent: Prefs.illustration
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: Prefs.extended && Prefs.data.greeting
                    text: decodeURIComponent(Qt.atob("JUQwJTkxJUQxJThCJUQxJTgyJUQxJThDJTIwJUQwJUI4JUQwJUJCJUQwJUI4JTIwJUQwJUJEJUQwJUI1JTIwJUQwJUIxJUQxJThCJUQxJTgyJUQxJThDJTNGJTIwJUQwJTlGJUQwJUI4JUQxJTgyJUQxJThDJTIx"))
                    font.family: Prefs.title
                    font.pixelSize: Prefs.px(18)
                    color: Prefs.accent
                }
                Glass {
                    festive:true
                    visible:Prefs.winter && Prefs.data.countdown
                    tint:Prefs.liquid?Qt.rgba(Prefs.glass.r,Prefs.glass.g,Prefs.glass.b,Math.max(.85,Prefs.glass.a)):Prefs.card
                    anchors.horizontalCenter:parent.horizontalCenter
                    width:Math.min(parent.width,counter.implicitWidth+40);height:40;radius:20
                    border.color:Prefs.line
                    Text {
                        id:counter;anchors.centerIn:parent
                        color:Prefs.ink;font.family:Prefs.body;font.pixelSize:Prefs.px(15)
                        text:{
                            const d=Prefs.calendarDay, y=d.getFullYear()
                            if(d.getMonth()===0 && d.getDate()<=15) return "С Новым "+y+" годом!"
                            const n=(Date.UTC(y+1,0,1)-Date.UTC(y,d.getMonth(),d.getDate()))/86400000
                            const word=n%100>=11 && n%100<=14?"дней":n%10===1?"день":n%10>=2 && n%10<=4?"дня":"дней"
                            return "До Нового года "+n+" "+word
                        }
                    }
                }
                AnimatedImage {
                    id: mascot
                    source: visible ? "../assets/gifs/" + welcome.chosenClip : ""
                    visible: !Prefs.winter && Prefs.data.mascot && !Prefs.extended
                    objectName: "homeGif"
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(155, welcome.height * 0.17)
                    height: width * 10 / 11
                    fillMode: Image.PreserveAspectFit
                    playing: !Prefs.winter && !Prefs.extended && welcome.visible && Prefs.data.animations && Prefs.data.mascot
                    smooth: true
                }
            }

            Column {
                objectName: "importantBlock"
                visible: welcome.importantItems.length > 0
                width: parent.width
                spacing: 14
                Item {
                    width: parent.width
                    height: 34
                    Impl.IconImage {
                        anchors.verticalCenter: parent.verticalCenter
                        source: "../assets/editorIcons/star.svg"
                        sourceSize.width: 26
                        sourceSize.height: 26
                        color: "#ed960a"
                    }
                    Text {
                        x: 36
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Важное"
                        font.family: Prefs.title
                        font.bold: true
                        font.pixelSize: Prefs.px(24)
                        color: appTheme.ink
                    }
                    Button {
                        id: more
                        objectName: "allImportant"
                        anchors.right: parent.right
                        visible: welcome.importantItems.length > 3
                        height: 34
                        text: welcome.showAll ? "Свернуть  ⌃" : "Показать все  ›"
                        onClicked: welcome.showAll = !welcome.showAll
                        font.family: welcome.fontName
                        font.pixelSize: Prefs.px(14)
                        palette.buttonText: Prefs.muted
                        background: Rectangle {
                            radius: 8
                            color:more.visualFocus?Prefs.soft:"transparent"
                            HoverPlate {control:more}
                        }
                    }
                }
                Grid {
                    id: cards
                    width: parent.width
                    columns: width >= 585 ? 3 : width >= 400 ? 2 : 1
                    spacing: 12
                    Repeater {
                        model: welcome.showAll ? welcome.importantItems : welcome.importantItems.slice(0,3)
                        delegate: Button {
                            id: card
                            required property var modelData
                            required property int index
                            objectName: "importantCard" + index
                            width: (cards.width - (cards.columns-1)*cards.spacing) / cards.columns
                            height: welcome.height < 700 ? 112 : 136
                            padding: 0
                            hoverEnabled: true
                            readonly property int kind: modelData.kind || 0
                            readonly property string info: welcome.subtitle(modelData, welcome.localTime)
                            Accessible.name: modelData.title + ", " + info
                            onClicked: welcome.editor.readEntry(modelData)
                            background: Item {}
                            contentItem: Glass {
                                festive:true;trimVariant:card.index
                                radius: 18
                                color: Prefs.liquid ? Prefs.glass : [appTheme.note,appTheme.event,appTheme.reminder][card.kind]
                                border.width: card.visualFocus ? 2 : 0
                                border.color: Prefs.focus
                                hot:card.hovered;pushed:card.down
                                Impl.IconImage {
                                    x: 18
                                    y: 16
                                    source: ["../assets/icons/notes.svg","../assets/icons/calendar.svg","../assets/icons/bell.svg"][card.kind]
                                    sourceSize.width: 30
                                    sourceSize.height: 30
                                    color:Prefs.liquid ? Prefs.ink : ["#754acc","#19845d","#b56b10"][card.kind]
                                }
                                Text {
                                    id: cardTitle
                                    x: 18
                                    width: parent.width - 36
                                    anchors.bottom: meta.top
                                    anchors.bottomMargin: 5
                                    text: card.modelData.title
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.family: Prefs.title
                                    font.bold: true
                                    font.pixelSize: Prefs.px(19)
                                    color:Prefs.liquid ? Prefs.ink : "#222229"
                                }
                                Text {
                                    id: meta
                                    x: 18
                                    width: parent.width - 36
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 15
                                    text: card.info
                                    elide: Text.ElideRight
                                    font.family: welcome.fontName
                                    font.pixelSize: Prefs.px(14)
                                    color:Prefs.liquid ? Prefs.muted : "#62626b"
                                }
                            }
                            ToolTip.visible: hovered && cardTitle.truncated
                            ToolTip.text: modelData.title
                            ToolTip.delay: 450
                        }
                    }
                }
            }
            Column {
                spacing: welcome.height < 700 ? 6 : 10
                width: parent.width
                Item {
                    width: parent.width
                    height: welcome.height < 700 ? 30 : 46
                    Canvas {
                        visible:Prefs.winter
                        enabled:false
                        property bool night:Prefs.dark
                        onNightChanged:requestPaint()
                        onVisibleChanged:if(visible)requestPaint()
                        width:Math.min(385,parent.width+40)
                        height:welcome.upcomingItems.length?78:125
                        x:-38;y:parent.height-height/2+(welcome.upcomingItems.length?-12:5)
                        onPaint:{
                            const c=getContext("2d")
                            c.reset()
                            c.clearRect(0,0,width,height)
                            c.scale(width/2,height/2)
                            const g=c.createRadialGradient(1,1,0,1,1,1)
                            g.addColorStop(0,night?"rgba(18,26,47,.65)":"rgba(251,253,255,.77)")
                            g.addColorStop(.52,night?"rgba(18,26,47,.47)":"rgba(251,253,255,.57)")
                            g.addColorStop(1,night?"rgba(18,26,47,0)":"rgba(251,253,255,0)")
                            c.fillStyle=g;c.fillRect(0,0,2,2)
                        }
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        text: "Ближайшие дела"
                        font.family: Prefs.title
                        font.bold: true
                        font.pixelSize: Prefs.px(21)
                        color: Prefs.ink
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        anchors.right: parent.right
                        text: ""
                        font.family: welcome.fontName
                        font.pixelSize: Prefs.px(14)
                        color: Prefs.muted
                    }
                }
                Repeater {
                    model: welcome.upcomingItems
                    delegate: Button {
                        id: task
                        required property var modelData
                        required property int index
                        objectName:"upcoming"+index
                        Accessible.name:modelData.title+", "+due.text
                        hoverEnabled:true
                        onClicked:welcome.editor.readEntry(modelData)
                        width: centerBlock.width
                        height: welcome.height < 700 ? 52 : 64
                        background:Glass { festive:true;trimVariant:task.index;
                            radius:Prefs.liquid?20:14
                            tint:Prefs.liquid?Prefs.glass:appTheme.surface
                            hot:task.hovered;pushed:task.down;ring:task.visualFocus
                            border.color:Prefs.liquid?"transparent":Prefs.line
                        }
                        Rectangle {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: 38
                            height: 38
                            radius: 12
                            color: task.modelData.kind === 1 ? "#eeebff" : "#fff1df"
                            Image {
                                anchors.centerIn: parent
                                source: task.modelData.kind === 1 ? "../assets/icons/calendar.svg" : "../assets/icons/bell.svg"
                                width: 20
                                height: 20
                            }
                        }
                        Text {
                            x: 68
                            width: Math.max(0,due.x-x-12)
                            textFormat:Text.PlainText
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.title
                            elide: Text.ElideRight
                            font.family: welcome.fontName
                            font.pixelSize: Prefs.px(16)
                            color: Prefs.ink
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 22
                            anchors.verticalCenter: parent.verticalCenter
                            id:due
                            width:Math.min(implicitWidth,parent.width*.46)
                            horizontalAlignment:Text.AlignRight;wrapMode:Text.Wrap
                            text: welcome.subtitle(task.modelData,welcome.localTime)
                            font.family: welcome.fontName
                            font.pixelSize: Prefs.px(15)
                            color: Prefs.muted
                        }
                    }
                }
                Text {
                    visible: welcome.upcomingItems.length === 0
                    text: "Ближайших дел пока нет"
                    font.family: welcome.fontName
                    font.pixelSize: Prefs.px(15)
                    color: Prefs.winter ? Prefs.ink : Prefs.muted
                }
            }
        }
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 40
        anchors.verticalCenter: actions.verticalCenter
        text: welcome.versionText
        color: Prefs.muted
        font.family: welcome.fontName
        font.pixelSize: Prefs.px(13)
    }
    Rectangle {
        id: hint
        objectName: "homeActionHint"
        readonly property Item targetButton: create.hovered ? create : recent.hovered ? recent : create.visualFocus ? create : recent.visualFocus ? recent : null
        x: targetButton ? Math.max(8, actions.x + targetButton.x + (targetButton.width - width) / 2) : 0
        y: actions.y - height - 10
        width: hintLabel.implicitWidth + 24
        height: 32
        color: "#252529"
        radius: 12
        opacity: targetButton ? 1 : 0
        visible: opacity > 0 && targetButton !== null
        Behavior on opacity {
            NumberAnimation {
                duration: Prefs.ms(130)
            }
        }
        Text {
            id: hintLabel
            objectName: "homeHintText"
            anchors.centerIn: parent
            text: hint.targetButton ? hint.targetButton.Accessible.name : ""
            font.family: welcome.fontName
            font.pixelSize: Prefs.px(13)
            font.weight: Font.Medium
            color: "white"
        }
    }
    Row {
        id: actions
        x: 40
        anchors.bottom: parent.bottom
        anchors.bottomMargin: welcome.height < 700 ? 14 : 30
        spacing: 10
        Button {
            id: create
            objectName: "homeCreateButton"
            width: 56
            height: 56
            hoverEnabled: true
            Accessible.name: "Создать…"
            icon.source: "../assets/icons/plus.svg"
            icon.width: 26
            icon.height: 26
            icon.color: Prefs.liquid ? Prefs.ink : "white"
            onClicked: welcome.createRequested()
            background: Facet {button:create;action:true;glass:Prefs.liquid;corner:18}
        }
        Button {
            id: recent
            enabled:!!welcome.editor && welcome.editor.records.length>0
            opacity:enabled?1:.45
            objectName: "homeRecentButton"
            width: 56
            height: 56
            hoverEnabled: true
            Accessible.name: "Последняя запись"
            icon.source: "../assets/icons/recent.svg"
            icon.width: 25
            icon.height: 25
            icon.color: Prefs.ink
            onClicked: welcome.recentRequested()
            background:Glass { festive:true;trimVariant:1

                radius: 16
                color:Prefs.panel;hot:recent.hovered;pushed:recent.down
                border.color: recent.visualFocus ? "#8080ca" : Prefs.line
            }
        }
    }
}
