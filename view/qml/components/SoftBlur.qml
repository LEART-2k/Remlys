import QtQuick
import QtQuick.Effects
import "../styles"

MultiEffect {
    autoPaddingEnabled: false
    blurEnabled: true
    blurMax: 16
    blur: Prefs.blurAmount
}
