import "../styles"
import QtQuick
import QtQuick.Controls.Basic

Glass {
    id: rail
    keepTrimLoaded:true
    festive:Prefs.liquid
    radius:Prefs.liquid?26:0
    Theme { id: appTheme }
    objectName: "sidebar"
    FontLoader {
        id: brandFont
        source: appTheme.headingFont
    }

    readonly property var tourItems:[newNoteButton,notesButton,scheduleButton,remindersButton,null,settingsButton]
    signal createRequested()
    property bool normalCompact: false
    property bool expandedInSettings:false
    readonly property bool compact:currentIndex===3 ? !expandedInSettings : normalCompact
    onCurrentIndexChanged:if(currentIndex!==3)expandedInSettings=false
    readonly property real layoutWidth: compact ? 68 : 240
    readonly property bool moving: resizeMotion.running
    readonly property real labelOpacity: Math.max(0, Math.min(1,(width-156)/78))
    width: layoutWidth
    z: 4
    Behavior on width {
        enabled: rail.ready && Prefs.data.animations
        NumberAnimation { id:resizeMotion; duration:210; easing.type:Easing.InOutCubic }
    }
    color:Prefs.liquid?Prefs.glass:appTheme.sidebar
    property string fontName
    property int currentIndex: 4
    property int readerOrigin:0
    property bool searching:false
    readonly property bool glassNav: Prefs.liquid
    readonly property int selectedPage: searching ? 7 : currentIndex===6 ? readerOrigin : currentIndex
    readonly property real targetOffset: currentIndex===4 ? 0 : 52
    property bool ready:false
    Glass {
        id: selectedLens
        keepTrimLoaded:true
        festive:true;trimVariant:1
        objectName:"navigationHighlight"
        visible: rail.selectedPage!==4 || Prefs.data.showHome
        x:12
        width:rail.width-24
        readonly property real targetY: {
            switch(rail.selectedPage) {
            case 4:return 88+rail.targetOffset
            case 5:return trashButton.y
            case 3:return settingsButton.y
            case 7:return 232+rail.homeSpace+rail.targetOffset
            default:return 88+rail.homeSpace+rail.targetOffset+48*rail.selectedPage
            }
        }
        // Both edges follow the same destination, with a short delay on the trailing edge.
        property real front: targetY
        property real tail: targetY
        Behavior on front {
            enabled:rail.ready && Prefs.data.animations
            NumberAnimation { duration:215; easing.type:Easing.InOutCubic }
        }
        Behavior on tail {
            enabled:rail.ready && Prefs.data.animations
            NumberAnimation { duration:300; easing.type:Easing.InOutCubic }
        }
        readonly property real stretch: Math.min(20,Math.abs(front-tail)*0.85)
        y:(front+tail-stretch)/2
        height:44+stretch
        radius:rail.glassNav?height/2:appTheme.navigationRadius
        tint:rail.glassNav?(Prefs.dark?Prefs.hover:Prefs.card):Prefs.soft
        sheen:0.92
    }
    Component.onCompleted: {
        Qt.callLater(function(){rail.ready=true})
        normalCompact=Prefs.data.compact
        currentIndex=[4,0,1,2][Prefs.data.startPage]
    }
    readonly property string title: [notesButton.text, scheduleButton.text, remindersButton.text, settingsButton.text, "Главная","Удалённые","Просмотр"][currentIndex]
    readonly property int homeSpace:Prefs.data.showHome?48:0
    property real offset: currentIndex === 4 ? 0 : 52
    Behavior on offset {
        NumberAnimation {
            duration: Prefs.ms(250)
            easing.type: Easing.InOutCubic
        }
    }
    Rectangle {
        anchors.right: parent.right
        height: parent.height
        width: 1
        color: Prefs.liquid?"transparent":appTheme.divider
    }
    Text {
        id: appTitle
        Canvas {
            visible:Prefs.winter && !Prefs.extended
            x:-7;y:-9;width:27;height:23;rotation:-14
            onVisibleChanged:if(visible) requestPaint()
            onPaint:{
                const c=getContext("2d");c.clearRect(0,0,width,height)
                c.fillStyle="#d83548";c.beginPath();c.moveTo(6,16);c.quadraticCurveTo(6,-6,25,10);c.lineTo(24,16);c.fill()
                c.fillStyle="white";c.beginPath();c.arc(5,15,4,0,Math.PI*2);c.fill()
                c.strokeStyle="white";c.lineWidth=5;c.lineCap="round";c.beginPath();c.moveTo(9,16);c.lineTo(24,16);c.stroke()
            }
        }
        Canvas {
            visible: Prefs.extended
            onVisibleChanged: if(visible) requestPaint()
            width: parent.width+18;height:20;x:-9;y:-8
            onPaint:{
                const c=getContext("2d");c.fillStyle="#ff849c"
                for(let i=0;i<2;++i){
                    c.save();if(i){c.translate(width,0);c.scale(-1,1)}
                    c.beginPath();c.moveTo(10,18);c.quadraticCurveTo(2,13,5,1);c.quadraticCurveTo(9,10,19,12);c.closePath();c.fill();c.restore()
                }
            }
        }
        objectName: "appTitle"
        x: 24
        y: 21
        opacity:rail.labelOpacity
        visible:opacity>0
        text: "Remlys"
        font.family: brandFont.status === FontLoader.Ready ? Prefs.title : rail.fontName
        font.pixelSize: Prefs.px(28)
        font.weight: Font.Bold
        font.letterSpacing: -0.5
        color: appTheme.titleInk
    }
    Button {
        id: sidebarToggle
        objectName: "sidebarToggle"
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 22
        width: 40
        height: 40
        hoverEnabled: true
        icon.source: "../assets/icons/panel.svg"
        icon.color: Prefs.ink
        icon.width: 20
        icon.height: 20
        Accessible.name: rail.compact ? "Развернуть панель" : "Свернуть панель"
        onClicked: if(rail.currentIndex===3) rail.expandedInSettings=!rail.expandedInSettings; else rail.normalCompact=!rail.normalCompact
        background: Rectangle {
            radius: appTheme.navigationRadius
            color: sidebarToggle.visualFocus ? Prefs.soft : "transparent"
            HoverPlate {control:sidebarToggle}
        }
    }
    readonly property Item hoverTarget: !compact || moving ? null : sidebarToggle.hovered ? sidebarToggle : homeButton.hovered ? homeButton : trashButton.hovered ? trashButton : notesButton.hovered ? notesButton : newNoteButton.hovered ? newNoteButton : scheduleButton.hovered ? scheduleButton : remindersButton.hovered ? remindersButton : settingsButton.hovered ? settingsButton : null
    Rectangle {
        visible: rail.hoverTarget !== null
        x: rail.width + 8
        y: rail.hoverTarget ? rail.hoverTarget.mapToItem(rail, 0, 0).y + (rail.hoverTarget.height - height) / 2 : 0
        z: 8
        color: "#27272b"
        height: 30
        radius: 15
        width: tip.implicitWidth + 24
        Text {
            id: tip
            anchors.centerIn: parent
            text: !rail.hoverTarget ? "" : rail.hoverTarget === sidebarToggle ? "Развернуть панель" : rail.hoverTarget.text
            font.family: rail.fontName
            font.pixelSize: Prefs.px(13)
            color: "white"
        }
    }
    Button {
        id: newNoteButton
        objectName: "newNoteButton"
        x: 12
        y: 76 + 12 * opacity
        width: rail.width - 24
        height: 44
        opacity: rail.offset / 52
        visible: opacity > 0
        enabled: rail.offset >= 51
        text: "Создать…"
        onClicked: rail.createRequested()
        font.family: rail.fontName
        font.pixelSize: Prefs.px(15)
        font.weight: Font.DemiBold
        icon.source: "../assets/icons/plus.svg"
        icon.width: 20
        icon.height: 20
        icon.color: Prefs.liquid ? Prefs.ink : "white"
        palette.buttonText: Prefs.liquid ? Prefs.ink : "white"
        padding:0
        contentItem:RailLabel {control:newNoteButton;centered:true}
        hoverEnabled: true
        background: Facet {button:newNoteButton;action:true;glass:Prefs.liquid;corner:(Prefs.liquid ? 22 : 11)}
    }
    ItemDelegate {
        id: homeButton
        objectName: "homeButton"
        x: 12
        y: 88 + rail.offset
        width: rail.width - 24
        height: 44
        visible: Prefs.data.showHome
        text: "Главная"
        onClicked: rail.currentIndex = 4
        font.family: rail.fontName
        font.pixelSize: Prefs.px(14)
        font.weight: Font.Medium
        icon.source: "../assets/icons/home.svg"
        icon.width: 19
        icon.height: 19
        icon.color: rail.selectedPage===4 ? (Prefs.dark?Prefs.accent:Prefs.primary) : Prefs.ink
        palette.text: Prefs.ink
        padding:0
        contentItem:RailLabel {control:homeButton}
        hoverEnabled: true
        background:Rectangle {
            radius:rail.glassNav?22:appTheme.navigationRadius
            color:"transparent"
            border.color:parent.visualFocus?Prefs.focus:rail.glassNav?"transparent":Prefs.line
            Facet {anchors.fill:parent;glass:rail.glassNav;button:homeButton;selected:rail.selectedPage===4}
        }
    }
    ItemDelegate {
        id: trashButton
        objectName: "trashButton"
        x: 12
        y: parent.height - 108
        width: rail.width - 24
        height: 44
        text: "Удалённые"
        onClicked: rail.currentIndex = 5
        font.family: rail.fontName
        font.pixelSize: Prefs.px(14)
        font.weight: Font.Medium
        icon.source: "../assets/editorIcons/trash.svg"
        icon.width: 19
        icon.height: 19
        icon.color: rail.selectedPage===5 ? (Prefs.dark?Prefs.accent:Prefs.primary) : Prefs.ink
        palette.text: Prefs.ink
        padding:0
        contentItem:RailLabel {control:trashButton}
        hoverEnabled: true
        background:Rectangle {
            radius:rail.glassNav?22:appTheme.navigationRadius
            color:"transparent"
            border.color:parent.visualFocus?Prefs.focus:rail.glassNav?"transparent":Prefs.line
            Facet {anchors.fill:parent;glass:rail.glassNav;button:trashButton;selected:rail.selectedPage===5}
        }
    }
    ItemDelegate {
        id: notesButton
        objectName: "notesButton"
        x: 12
        y: 88 + rail.offset + rail.homeSpace
        width: rail.width - 24
        height: 44
        text: "Заметки"
        onClicked: rail.currentIndex = 0
        font.family: rail.fontName
        font.pixelSize: Prefs.px(14)
        font.weight: Font.Medium
        icon.source: "../assets/icons/notes.svg"
        icon.width: 19
        icon.height: 19
        icon.color: rail.selectedPage===0 ? (Prefs.dark?Prefs.accent:Prefs.primary) : Prefs.ink
        palette.text: Prefs.ink
        padding:0
        contentItem:RailLabel {control:notesButton}
        hoverEnabled: true
        background:Rectangle {
            radius:rail.glassNav?22:appTheme.navigationRadius
            color:"transparent"
            border.color:parent.visualFocus?Prefs.focus:rail.glassNav?"transparent":Prefs.line
            Facet {anchors.fill:parent;glass:rail.glassNav;button:notesButton;selected:rail.selectedPage===0}
        }
    }
    ItemDelegate {
        id: scheduleButton
        objectName: "scheduleButton"
        x: 12
        y: 136 + rail.offset + rail.homeSpace
        width: rail.width - 24
        height: 44
        text: "Расписание"
        onClicked: rail.currentIndex = 1
        font.family: rail.fontName
        font.pixelSize: Prefs.px(14)
        font.weight: Font.Medium
        icon.source: "../assets/icons/calendar.svg"
        icon.width: 19
        icon.height: 19
        icon.color: rail.selectedPage===1 ? (Prefs.dark?Prefs.accent:Prefs.primary) : Prefs.ink
        palette.text: Prefs.ink
        padding:0
        contentItem:RailLabel {control:scheduleButton}
        hoverEnabled: true
        background:Rectangle {
            radius:rail.glassNav?22:appTheme.navigationRadius
            color:"transparent"
            border.color:parent.visualFocus?Prefs.focus:rail.glassNav?"transparent":Prefs.line
            Facet {anchors.fill:parent;glass:rail.glassNav;button:scheduleButton;selected:rail.selectedPage===1}
        }
    }
    ItemDelegate {
        id: remindersButton
        objectName: "remindersButton"
        x: 12
        y: 184 + rail.offset + rail.homeSpace
        width: rail.width - 24
        height: 44
        text: "Напоминания"
        onClicked: rail.currentIndex = 2
        font.family: rail.fontName
        font.pixelSize: Prefs.px(14)
        font.weight: Font.Medium
        icon.source: "../assets/icons/bell.svg"
        icon.width: 19
        icon.height: 19
        icon.color: rail.selectedPage===2 ? (Prefs.dark?Prefs.accent:Prefs.primary) : Prefs.ink
        palette.text: Prefs.ink
        padding:0
        contentItem:RailLabel {control:remindersButton}
        hoverEnabled: true
        background:Rectangle {
            radius:rail.glassNav?22:appTheme.navigationRadius
            color:"transparent"
            border.color:parent.visualFocus?Prefs.focus:rail.glassNav?"transparent":Prefs.line
            Facet {anchors.fill:parent;glass:rail.glassNav;button:remindersButton;selected:rail.selectedPage===2}
        }
    }
    ItemDelegate {
        id: settingsButton
        objectName: "settingsButton"
        x: 12
        y: parent.height - 60
        width: rail.width - 24
        height: 44
        text: "Настройки"
        onClicked: rail.currentIndex = 3
        font.family: rail.fontName
        font.pixelSize: Prefs.px(14)
        font.weight: Font.Medium
        icon.source: "../assets/icons/settings.svg"
        icon.width: 19
        icon.height: 19
        icon.color: rail.selectedPage===3 ? (Prefs.dark?Prefs.accent:Prefs.primary) : Prefs.ink
        palette.text: Prefs.ink
        padding:0
        contentItem:RailLabel {control:settingsButton}
        hoverEnabled: true
        background:Rectangle {
            radius:rail.glassNav?22:appTheme.navigationRadius
            color:"transparent"
            border.color:parent.visualFocus?Prefs.focus:rail.glassNav?"transparent":Prefs.line
            Facet {anchors.fill:parent;glass:rail.glassNav;button:settingsButton;selected:rail.selectedPage===3}
        }
    }
}
