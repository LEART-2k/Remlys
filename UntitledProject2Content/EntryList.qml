import QtQuick
import QtQuick.Controls.Basic

ListView {
    id: view
    property var editor
    property int section
    property string query
    property string family
    clip: true
    model: editor ? editor.records.filter(r => r.kind === section &&
        (r.title+" "+r.plain).toLowerCase().includes(query.trim().toLowerCase())) : []
    ScrollBar.vertical: ScrollBar {}
    Text {
        visible: !view.count
        x: 40; y: 14
        font.family: view.family
        color: "#696970"
        text: view.section === 0 ? "Заметки не найдены" : view.section === 1 ? "В расписании пока нет событий" : "Нет предстоящих напоминаний"
    }
    delegate: ItemDelegate {
        id: row
        required property var modelData
        width: view.width; height: 94
        onClicked: view.editor.start(modelData)
        background: Rectangle { color: row.hovered ? "#f8f8fa" : "white" }
        Rectangle {
            x: 20; y: 26; width: 9; height: 9; radius: 5
            color: row.modelData.tint || "transparent"
        }
        Text {
            x: 40; y: 19; width: Math.max(0,badge.x-52)
            text: row.modelData.title; textFormat: Text.PlainText
            elide: Text.ElideRight; font.family: view.family
            font.pixelSize: 16; font.weight: Font.DemiBold; color: "#202024"
        }
        Text {
            x: 40; y: 52; width: parent.width-80
            text: row.modelData.plain.replace(/\s+/g, " "); textFormat: Text.PlainText
            elide: Text.ElideRight; font.family: view.family; font.pixelSize: 14; color: "#64646b"
        }
        Rectangle {
            id: badge
            anchors.right: parent.right; anchors.rightMargin: 40
            y: 16; height: 28; width: stamp.width+24
            color: "#f5f5f7"; radius: 14; border.color: "#e3e3e7"
            Text {
                id: stamp
                anchors.centerIn: parent; font.family: view.family; font.pixelSize: 12
                color: "#53535e"; text: row.modelData.stamp
            }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#d0d0d6" }
    }
}
