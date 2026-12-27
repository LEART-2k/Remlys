import QtQuick
import QtQuick.Controls.Basic

Slider {
    id:slide
    implicitHeight:34
    padding:0
    stepSize:1
    snapMode:Slider.SnapOnRelease
    live:true
    // Keep the fill and thumb aligned while dragging and on keyboard input.
    property real displayPosition: visualPosition
    Behavior on displayPosition {
        enabled:!slide.pressed && Prefs.data.animations
        NumberAnimation {duration:105;easing.type:Easing.OutCubic}
    }
    background:Rectangle {
        objectName:"solidTrack"
        x:10;y:(slide.height-height)/2
        width:Math.max(0,slide.width-20);height:6;radius:3
        color:Prefs.dark?"#525461":"#d6dae4"
        Rectangle {
            height:parent.height;radius:3;width:parent.width*slide.displayPosition
            color:Qt.rgba(Prefs.accent.r,Prefs.accent.g,Prefs.accent.b,1)
        }
    }
    handle:Rectangle {
        objectName:"solidKnob"
        width:20;height:20;radius:10
        x:slide.displayPosition*(slide.availableWidth-width);y:(slide.height-height)/2
        color:"#ffffff"
        border.width:slide.visualFocus?2:1
        border.color:slide.visualFocus?Prefs.focus:Prefs.dark?"#c3c6d1":"#a8b2c4"
        scale:slide.pressed?1.12:1
        Behavior on scale {NumberAnimation{duration:Prefs.ms(150);easing.type:Easing.OutCubic}}
    }
}
