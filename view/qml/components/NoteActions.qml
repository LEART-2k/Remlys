import QtQuick
import QtQuick.Controls.Basic
import "../styles"

Row {
    id:bar
    required property var entry
    required property var editor
    property bool expanded:false
    spacing:6
    Repeater {
        model:["edit","pin","star","export","trash"]
        Button {
            id:act
            required property string modelData
            readonly property bool marked:modelData==="pin"?!!bar.entry.pinned:modelData==="star" && !!bar.entry.important
            objectName:(bar.expanded?"reader_":"quick_")+modelData+"_"+bar.entry.uid
            width:longLabel?implicitWidth:(bar.expanded?39:32);height:bar.expanded?39:32
            readonly property bool longLabel:bar.expanded && bar.parent.width>550 && modelData==="edit"
            padding:0;horizontalPadding:longLabel?15:0;spacing:7
            hoverEnabled:true
            text:modelData==="export"?"Экспорт в PDF, Word, TXT или HTML":modelData==="trash"?"Удалить":modelData==="edit"?"Редактировать":modelData==="pin"?(marked?"Открепить":"Закрепить"):(marked?"Снять отметку «Важно»":"Отметить важным")
            Accessible.name:text
            display:longLabel?AbstractButton.TextBesideIcon:AbstractButton.IconOnly
            icon.source:"../assets/editorIcons/"+modelData+".svg"
            icon.width:17;icon.height:17
            icon.color:modelData==="trash"?(Prefs.dark?"#ff939c":"#ad263b"):longLabel && !Prefs.liquid?"white":marked && modelData==="star"?(Prefs.dark?"#ffcd63":"#995a00"):Prefs.ink
            palette.buttonText:Prefs.liquid?Prefs.ink:"white";font.family:Prefs.body;font.pixelSize:Prefs.px(14)
            background: Item {
                Glass {
                    anchors.fill:parent
                    visible:!act.longLabel
                    festive:act.modelData==="edit" || act.modelData==="star" || act.modelData==="export"
                    trimVariant:act.modelData==="star"?1:0
                    radius:Prefs.liquid?16:10
                    color:act.marked?Prefs.soft:Prefs.card;hot:act.hovered&&!act.marked;pushed:act.down
                    border.color:act.visualFocus?Prefs.focus:Prefs.line
                }
                Facet {
                    anchors.fill:parent
                    visible:act.longLabel
                    action:true
                    button:act
                    glass:Prefs.liquid
                    corner:Prefs.liquid?height/2:10
                }
            }
            Hint {text:act.longLabel?"":act.text}
            onClicked:if(modelData==="export")bar.editor.exportRecord(bar.entry);else if(modelData==="trash")bar.editor.requestTrash(bar.entry);else if(modelData==="edit")bar.editor.start(bar.entry);else bar.editor.toggleMark(bar.entry.uid,modelData==="pin"?"pinned":"important")
        }
    }
}
