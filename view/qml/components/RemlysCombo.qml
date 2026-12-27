import QtQuick
import QtQuick.Controls.Basic
import "../styles"

ComboBox {
    id: box
    implicitHeight: 38
    leftPadding: 14
    rightPadding: 36
    hoverEnabled: true
    font.family: Prefs.body
    font.pixelSize: Prefs.px(14)
    contentItem: Text {
        text: box.displayText
        color: Prefs.ink
        font: box.font
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Item {
        x: box.width-27
        y: (box.height-height)/2
        width: 12
        height: 12
        rotation: menu.visible ? 180 : 0
        Behavior on rotation {NumberAnimation {duration:Prefs.ms(175)}}
        Repeater {
            model: 2
            Rectangle {
                width: 8;height: 2;radius: 1
                x: index ? 4.5 : -0.5
                y: 5
                rotation: index ? -45 : 45
                color: Prefs.ink
            }
        }
    }
    background: Glass {
        radius: 13
        color: Prefs.card
        border.color: box.visualFocus || menu.visible ? Prefs.focus : Prefs.line
        hot: box.hovered
        pushed: box.pressed
    }
    delegate: ItemDelegate {
        id: option
        required property int index
        objectName: box.objectName+"_choice"+index
        width: list.width
        height: Math.max(38,Prefs.px(38))
        text: box.textAt(index)
        highlighted: box.highlightedIndex===index
        readonly property bool chosen: box.currentIndex===index
        Accessible.selected: chosen
        hoverEnabled: true
        leftPadding: 13
        rightPadding: 34
        background: Item {}
        contentItem: Text {
            text: option.text
            color: Prefs.ink
            font.family: Prefs.body
            font.pixelSize: Prefs.px(14)
            font.weight: option.chosen ? Font.DemiBold : Font.Normal
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        Item {
            visible: option.chosen
            x: parent.width-29;y:(parent.height-16)/2
            width:16;height:16;rotation:45
            Rectangle {x:10;y:0;width:2;height:13;radius:1;color:Prefs.ink}
            Rectangle {x:5;y:11;width:7;height:2;radius:1;color:Prefs.ink}
        }
    }
    popup: Popup {
        id: menu
        y: box.height+6
        width: box.width
        margins: 10
        padding: 7
        implicitHeight: list.contentHeight+2*padding
        background: Glass {
            radius: 18
            color: Prefs.card
            border.color: Prefs.line
        }
        contentItem: ListView {
            id: list
            clip: true
            model: box.delegateModel
            currentIndex: box.highlightedIndex
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: Prefs.ms(175)
            highlightMoveVelocity: -1
            highlight: Glass {
                radius: 14
                tint: Prefs.soft
                raised: false
            }
            ScrollBar.vertical: ScrollBar {policy:list.contentHeight>list.height?ScrollBar.AlwaysOn:ScrollBar.AlwaysOff}
        }
        enter: Transition {NumberAnimation {property:"opacity";from:0;to:1;duration:Prefs.ms(150)}}
        exit: Transition {NumberAnimation {property:"opacity";to:0;duration:Prefs.ms(150)}}
    }
}
