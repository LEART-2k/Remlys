import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Menu {
    id: popup
    required property var options
    required property int selection
    signal picked(int value)

    width: Math.max(212, Prefs.px(218))
    x: parent.width - width
    y: parent.height + 7
    margins: 8
    padding: 6
    spacing: 2
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

    function toggle() {
        if (visible) close()
        else open()
    }

    background:Glass { 

        radius: 14
        color: Prefs.card
        border.color: Prefs.line
        Rectangle {
            z: -1
            x: -1; y: 3
            width: parent.width + 2; height: parent.height
            radius: 15
            color: "#15000000"
        }
    }

    Repeater {
        model: popup.options
        MenuItem {
            id: row
            objectName: "choice_" + index
            text: modelData
            checkable: true
            checked: index === popup.selection
            autoExclusive: true
            implicitHeight: Math.max(38, Prefs.px(38))
            horizontalPadding: 12
            rightPadding: 38
            hoverEnabled: true
            onTriggered: popup.picked(index)
            indicator: Item {
                visible: row.checked
                width: 16; height: 16
                x: row.width - width - 12
                anchors.verticalCenter: parent.verticalCenter
                rotation: 45
                Rectangle {x: 10; y: 0; width: 2; height: 13; radius: 1; color: Prefs.ink}
                Rectangle {x: 5; y: 11; width: 7; height: 2; radius: 1; color: Prefs.ink}
            }
            contentItem: Text {
                text: row.text
                font.family: Prefs.body
                font.pixelSize: Prefs.px(14)
                font.weight: row.checked ? Font.DemiBold : Font.Normal
                verticalAlignment: Text.AlignVCenter
                color: Prefs.ink
                elide: Text.ElideRight
            }
            background: Rectangle {
                radius: 9
                color: row.checked ? Prefs.soft : "transparent"
                HoverPlate {control:row;selected:row.checked;inside:row.hovered || row.highlighted}
                border.color: row.visualFocus ? Prefs.focus : "transparent"
            }
        }
    }
}
