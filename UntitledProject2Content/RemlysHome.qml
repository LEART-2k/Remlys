import QtQuick
import QtQuick.Controls.Basic

Item {
    id: welcome
    objectName: "homePage"
    FontLoader {
        id: greetingFont
        source: "remlysFonts/Jost_700Bold.ttf"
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
        message.text = greetings[Math.floor(Math.random() * greetings.length)];
        mascot.source = "remlysHome/" + clips[Math.floor(Math.random() * clips.length)];
    }

    property date localTime: new Date()
    property string versionText: "Remlys  v0.1 Alpha"
    // Заменить демонстрационные записи данными приложения.
    property var upcomingItems: [
        {
            title: "Встреча с командой",
            time: "19:00",
            kind: "event"
        },
        {
            title: "Отправить презентацию",
            time: "20:30",
            kind: "reminder"
        }
    ]
    signal searchRequested(string query)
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
            anchors.right: parent.right
            text: Qt.formatTime(welcome.localTime, "HH:mm")
            font.family: greetingFont.name
            font.bold: true
            font.pixelSize: 30
            color: "#222226"
        }
        Text {
            objectName: "homeDate"
            anchors.right: parent.right
            text: {
                const dateText = Qt.locale("ru_RU").toString(welcome.localTime, "dddd, d MMMM");
                return dateText.charAt(0).toUpperCase() + dateText.slice(1);
            }
            font.family: welcome.fontName
            font.pixelSize: 14
            color: "#696972"
        }
    }
    Shortcut {
        enabled: welcome.visible
        sequence: "Ctrl+K"
        onActivated: {
            field.forceActiveFocus();
            field.selectAll();
        }
    }
    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.topMargin: welcome.height < 700 ? 74 : 94
        anchors.bottomMargin: welcome.height < 700 ? 86 : 108
        contentWidth: width
        contentHeight: Math.max(height, centerBlock.height)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AsNeeded
        }
        Column {
            id: centerBlock
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(0, (viewport.height - height) / 2)
            width: Math.min(610, viewport.width - 64)
            spacing: welcome.height < 700 ? 10 : 22
            Column {
                width: parent.width

                spacing: 14
                Text {
                    id: message
                    objectName: "homeGreeting"
                    width: parent.width
                    text: "Привет! Что запишем сегодня?"
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    font.family: greetingFont.status === FontLoader.Ready ? greetingFont.name : welcome.fontName
                    font.pixelSize: Math.max(24, Math.min(34, welcome.width / 23))
                    font.weight: Font.Bold
                    font.italic: false
                    font.letterSpacing: 0
                    color: "#222226"
                }
                AnimatedImage {
                    id: mascot
                    objectName: "homeGif"
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(155, welcome.height * 0.17)
                    height: width * 10 / 11
                    fillMode: Image.PreserveAspectFit
                    playing: welcome.visible
                    smooth: true
                }
            }

            Rectangle {
                id: searchBox
                objectName: "homeSearchBox"
                width: parent.width
                height: welcome.height < 700 ? 46 : 56
                radius: 16
                color: "#fafafb"
                border.color: field.activeFocus ? "#92929c" : "#dfdfe5"
                onActiveFocusChanged: if (activeFocus)
                    field.forceActiveFocus()
                Image {
                    x: 19
                    anchors.verticalCenter: parent.verticalCenter
                    source: "images/search.svg"
                    width: 21
                    height: 21
                    opacity: 0.65
                }
                TextField {
                    id: field
                    objectName: "homeSearchField"
                    anchors.fill: parent
                    leftPadding: 54
                    rightPadding: 98
                    placeholderText: "Поиск по всем разделам"
                    placeholderTextColor: "#72727b"
                    color: "#222226"
                    font.family: welcome.fontName
                    font.pixelSize: 16
                    background: Item {}
                    onAccepted: if (text.trim())
                        welcome.searchRequested(text.trim())
                    Keys.onEscapePressed: {
                        clear();
                        welcome.forceActiveFocus();
                    }
                }
                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 15
                    anchors.verticalCenter: parent.verticalCenter
                    width: 66
                    height: 28
                    radius: 7
                    color: "white"
                    border.color: "#dddddf"
                    Text {
                        anchors.centerIn: parent
                        text: "Ctrl + K"
                        font.family: welcome.fontName
                        font.pixelSize: 12
                        color: "#65656c"
                    }
                }
            }
            Column {
                spacing: welcome.height < 700 ? 6 : 10
                width: parent.width
                Item {
                    width: parent.width
                    height: welcome.height < 700 ? 30 : 46
                    Text {
                        anchors.bottom: parent.bottom
                        text: "Ближайшие дела"
                        font.family: greetingFont.name
                        font.bold: true
                        font.pixelSize: 21
                        color: "#242428"
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        anchors.right: parent.right
                        text: "Сегодня"
                        font.family: welcome.fontName
                        font.pixelSize: 14
                        color: "#73737c"
                    }
                }
                Repeater {
                    model: welcome.upcomingItems
                    delegate: Rectangle {
                        width: centerBlock.width
                        height: welcome.height < 700 ? 52 : 64
                        radius: 14
                        color: "#ffffff"
                        border.color: "#e6e6ea"
                        Rectangle {
                            x: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: 38
                            height: 38
                            radius: 12
                            color: modelData.kind === "event" ? "#eeebff" : "#fff1df"
                            Image {
                                anchors.centerIn: parent
                                source: modelData.kind === "event" ? "images/calendar.svg" : "images/bell.svg"
                                width: 20
                                height: 20
                            }
                        }
                        Text {
                            x: 68
                            width: parent.width - 152
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.title
                            elide: Text.ElideRight
                            font.family: welcome.fontName
                            font.pixelSize: 16
                            color: "#202025"
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 22
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.time
                            font.family: welcome.fontName
                            font.pixelSize: 15
                            color: "#484850"
                        }
                    }
                }
                Text {
                    visible: welcome.upcomingItems.length === 0
                    text: "На сегодня дел больше нет"
                    font.family: welcome.fontName
                    font.pixelSize: 15
                    color: "#696972"
                }
            }
        }
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 40
        anchors.verticalCenter: actions.verticalCenter
        text: welcome.versionText
        color: "#777781"
        font.family: welcome.fontName
        font.pixelSize: 13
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
                duration: 130
            }
        }
        Text {
            id: hintLabel
            objectName: "homeHintText"
            anchors.centerIn: parent
            text: hint.targetButton ? hint.targetButton.Accessible.name : ""
            font.family: welcome.fontName
            font.pixelSize: 13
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
            icon.source: "images/plus.svg"
            icon.width: 26
            icon.height: 26
            icon.color: "white"
            onClicked: welcome.createRequested()
            background: Rectangle {
                radius: 16
                color: create.down ? "#111114" : create.hovered ? "#404045" : "#222226"
                border.color: create.visualFocus ? "#8080ca" : "transparent"
                border.width: 2
            }
        }
        Button {
            id: recent
            objectName: "homeRecentButton"
            width: 56
            height: 56
            hoverEnabled: true
            Accessible.name: "Последняя запись"
            icon.source: "remlysHome/recent.svg"
            icon.width: 25
            icon.height: 25
            icon.color: "#29292d"
            onClicked: welcome.recentRequested()
            background: Rectangle {
                radius: 16
                color: recent.down ? "#e3e3e7" : recent.hovered ? "#eeeeef" : "#f8f8fa"
                border.color: recent.visualFocus ? "#8080ca" : "#e2e2e6"
            }
        }
    }
}
