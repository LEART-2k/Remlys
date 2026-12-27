import "../styles"
import QtQuick
Rectangle {
    id:card
    property string path
    readonly property string blockKey:path
    property real available
    property real preferred:224
    property bool running
    signal resizeRequested(real value)
    signal removed()
    signal saveRequested()
    readonly property bool gif:/\.gif$/i.test(path)
    readonly property bool photo:/\.(jpe?g|png|bmp|webp|avif|heic|svg|tiff?|ico)$/i.test(path)
    readonly property bool preview:(gif||photo) && media.item!==null && media.item.status!==Image.Error
    readonly property bool failed:(gif||photo) && media.item!==null && media.item.status===Image.Error
    width:Math.min(available,preferred)
    height:preview?52+media.height:52
    radius:12;color:Prefs.card;border.color:Prefs.line
    Text {
        x:12;y:0;height:40;width:Math.max(0,actions.x-14)
        verticalAlignment:Text.AlignVCenter;elide:Text.ElideMiddle;font.pixelSize:13
        textFormat:Text.PlainText;color:card.failed?"#a33e46":Prefs.ink
        text:(card.failed?"Нет превью · ":"")+decodeURIComponent(card.path.split("/").pop())
    }
    Row {
        id:actions;y:5;anchors.right:parent.right;anchors.rightMargin:card.preview?5:27
        BlockButton {ink:Prefs.ink;text:"↓";hint:"Сохранить вложение";onClicked:card.saveRequested()}
        BlockButton {ink:Prefs.ink;text:"×";hint:"Убрать из записи";onClicked:card.removed()}
    }
    Loader {
        id:media;x:6;y:34;width:parent.width-12
        height:!card.preview?0:Math.max(40,Math.min(width*1.25,width*(item.implicitHeight||100)/(item.implicitWidth||160)))
        active:card.running && (card.gif||card.photo)
        sourceComponent:card.gif?movie:still
        visible:card.preview
    }
    Component {id:still; Image {source:card.path; asynchronous:true; autoTransform:true;fillMode:Image.PreserveAspectFit;sourceSize.width:1600}}
    Component {id:movie; AnimatedImage {source:card.path;playing:card.running;cache:false;fillMode:Image.PreserveAspectFit}}
    property real autoY:0
    readonly property var location:parent ? parent.positions[blockKey] : null
    x:location?Math.max(0,Math.min(available-width,location.x)):0
    y:location?location.y:autoY
    z:location?location.z:0
    onHeightChanged:if(parent) Qt.callLater(parent.arrange)
    onVisibleChanged:if(parent) Qt.callLater(parent.arrange)
    BlockGrip {minimum:150;reservedRight:card.preview?38:60;imageArea:card.preview}
}
