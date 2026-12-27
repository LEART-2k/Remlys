import QtQuick
import QtMultimedia
MediaPlayer {
    id: player
    property real level: .65
    signal failed()
    audioOutput: AudioOutput {volume:player.level}
    function preview(file,volume) {
        stop()
        level=volume
        source=file
        play()
    }
    onErrorOccurred:failed()
}
