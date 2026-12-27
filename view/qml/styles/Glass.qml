import QtQuick

Rectangle {
    id: face
    property bool festive:false
    property bool keepTrimLoaded:false
    property int trimVariant:0
    property bool trimAllowed:true
    Loader {
        active:face.festive && (face.visible || face.keepTrimLoaded) && Prefs.liquid && Prefs.winter && Prefs.data.festiveTrim && face.trimAllowed
        enabled:false;z:3
        anchors.fill:parent
        // Reuse the same rounded edges across cards and during rail resizing.
        readonly property int arcSize:face.radius
        sourceComponent:face.width>=2*arcSize+2 && face.height>=2*arcSize+2
                        && face.radius===arcSize && [15,18,22,26].includes(arcSize) ? tiled : drawn
        Component {
            id:tiled
            BorderImage {
                objectName:"winterTrim"
                readonly property int inset:face.radius
                source:"../assets/ice/"+(Prefs.dark?"d":"l")+inset+".png"
                border {left:inset;right:inset;top:inset;bottom:inset}
                horizontalTileMode:BorderImage.Round
                verticalTileMode:BorderImage.Round
            }
        }
        Component {id:drawn;WinterTrim {corner:face.radius;variant:face.trimVariant}}
    }
    property bool hot: false
    property bool pushed: false
    property bool ring: false
    property bool raised: true
    property real sheen: 1
    property color tint: Prefs.glass
    radius: 18
    color: tint
    readonly property int arc: Math.min(26, Math.max(10, Math.round((Math.min(radius,height/2,width/2)-10)/4)*4+10))
    Behavior on color {ColorAnimation {duration:Prefs.ms(175)}}
    HoverPlate {inside:face.hot;pressed:face.pushed}
    BorderImage {
        id: rim
        anchors.fill: parent
        anchors.margins: -12
        visible: Prefs.liquid && opacity > 0 && face.width >= 18 && face.height >= 18
        source: "../assets/glass/" + (Prefs.dark ? "d" : "l") + face.arc + ".png"
        border {left:face.arc+12;right:face.arc+12;top:face.arc+12;bottom:face.arc+12}
        smooth: true
        opacity: face.raised ? face.sheen : 0
        Behavior on opacity {NumberAnimation {duration:Prefs.ms(165)}}
    }
    Rectangle {
        anchors.fill:parent
        radius:face.radius
        color:"transparent"
        border.width:2
        border.color:Prefs.focus
        opacity: face.ring ? 1 : 0
        Behavior on opacity {NumberAnimation {duration:Prefs.ms(160)}}
    }
}
