import QtQuick
import "../styles"
Rectangle {
    id: base
    required property int skin
    required property var prefs
    property bool sample:false
    property bool systemStyle:false
    readonly property bool winter:skin===3
    readonly property bool glass:skin===1
    readonly property color paint: !sample && !systemStyle && prefs.backgroundColor ? prefs.backgroundColor : winter?"#17375a":Prefs.card
    readonly property color ink: (paint.r*.30+paint.g*.59+paint.b*.11)<.55?"#fafbff":"#151b2a"
    readonly property color accent: !sample && !systemStyle && prefs.accentColor ? prefs.accentColor : winter?"#8bdfff":Prefs.accent
    radius:systemStyle?9:skin===2?12:22
    color:Qt.rgba(paint.r,paint.g,paint.b,systemStyle?1:1-(sample?.20:prefs.transparency/100)*(glass?.68:.44))
    border.color:glass?"#baffffff":winter?"#7097c7f7":Prefs.line
    BorderImage {
        visible:base.glass
        anchors.fill:parent;anchors.margins:-12
        source:"../assets/glass/"+(Prefs.dark?"d":"l")+"22.png"
        border {left:34;top:34;right:34;bottom:34}
    }
    Loader {
        anchors.fill:parent;anchors.margins:4
        active:base.winter && (base.sample || base.prefs.decoration) && (base.sample || base.prefs.intensity>0)
        sourceComponent:Component {Winter {intensity:base.sample?40:base.prefs.intensity}}
    }
}
