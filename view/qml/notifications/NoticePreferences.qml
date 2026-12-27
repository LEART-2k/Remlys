import QtQuick

QtObject {
    id: values
    objectName: "noticePreferences"
    property bool activeNotices: true
    property int mode: 3
    property bool archive: true
    property bool quiet: false
    property string startTime: "22:00"
    property string endTime: "08:00"
    property bool games: true
    property bool singleSound: true
    property int skin: 0
    property string backgroundColor: ""
    property string accentColor: ""
    property int transparency: 20
    property int blur: 45
    property int sizeIndex: 1
    property int corner: 3
    property int seconds: 6
    property int appear: 1
    property int disappear: 0
    property bool decoration: true
    property int intensity: 65
    property bool sound: true
    property int volume: 65
    property int tone: 0
    property string audioFile: ""

    property bool initialized: false
    function store(key) {
        if(initialized && typeof notesViewModel !== "undefined" && notesViewModel)
            notesViewModel.set_preference("notice."+key, values[key])
    }
    Component.onCompleted: {
        if (typeof notesViewModel !== "undefined" && notesViewModel) {
            const saved = notesViewModel.preferences()
            for (const key of ['activeNotices', 'mode', 'archive', 'quiet', 'startTime', 'endTime', 'games', 'singleSound', 'skin', 'backgroundColor', 'accentColor', 'transparency', 'blur', 'sizeIndex', 'corner', 'seconds', 'appear', 'disappear', 'decoration', 'intensity', 'sound', 'volume', 'tone', 'audioFile']) {
                const name = "notice."+key
                if (saved[name] !== undefined) values[key] = saved[name]
            }
        }
        initialized = true
    }
    onActiveNoticesChanged: store("activeNotices")
    onModeChanged: store("mode")
    onArchiveChanged: store("archive")
    onQuietChanged: store("quiet")
    onStartTimeChanged: store("startTime")
    onEndTimeChanged: store("endTime")
    onGamesChanged: store("games")
    onSingleSoundChanged: store("singleSound")
    onSkinChanged: store("skin")
    onBackgroundColorChanged: store("backgroundColor")
    onAccentColorChanged: store("accentColor")
    onTransparencyChanged: store("transparency")
    onBlurChanged: store("blur")
    onSizeIndexChanged: store("sizeIndex")
    onCornerChanged: store("corner")
    onSecondsChanged: store("seconds")
    onAppearChanged: store("appear")
    onDisappearChanged: store("disappear")
    onDecorationChanged: store("decoration")
    onIntensityChanged: store("intensity")
    onSoundChanged: store("sound")
    onVolumeChanged: store("volume")
    onToneChanged: store("tone")
    onAudioFileChanged: store("audioFile")
    function route(state) {
        return !activeNotices ? -1 : mode===3 ? (state===3 ? 0 : 1) : mode
    }
}
