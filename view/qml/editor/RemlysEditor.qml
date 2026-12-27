import "../components"
import "../styles"
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtCore

FocusScope {
    id: root
    Theme { id: appTheme }
    objectName: "editorOverlay"
    function requestTrash(item) {
        if (!item || !item.uid) return
        if (!Prefs.data.confirmDelete) {
            moveToTrash(item.uid)
            return
        }
        entryTrash.targetId=item.uid
        entryTrash.entryTitle=item.title || "Без названия"
        entryTrash.open()
    }
    RemlysDialog {
        id:entryTrash
        property string targetId
        property string entryTitle
        title:"Удалить запись?"
        contentItem:Text {
            text:"«"+entryTrash.entryTitle+"»"
            textFormat:Text.PlainText
            wrapMode:Text.Wrap
            maximumLineCount:4
            elide:Text.ElideRight
            color:Prefs.ink
        }
        acceptLabel:"Удалить"
        acceptName:"confirmEntryTrash"
        danger:true
        onAccepted:root.moveToTrash(targetId)
    }
    ExportDialog { id:exportSheet; objectName:"exportSheet" }
    FileDialog {
        id: attachmentDialog
        property url sourceUrl
        fileMode: FileDialog.SaveFile
        title: "Сохранить вложение"
        onAccepted: root.checked(root.backend.save_attachment(sourceUrl, selectedFile))
    }
    function saveAttachment(url) {
        attachmentDialog.sourceUrl = url
        attachmentDialog.selectedFile = StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
            + "/" + String(url).split("/").pop()
        attachmentDialog.open()
    }
    function exportCurrent() {
        const entry = snapshot()
        entry.title = entry.title.trim() || entry.plain.trim().slice(0,60) || "Без названия"
        entry.done = records.some(r=>r.uid===root.uid && r.done)
        if (kind!==1) {
            entry.location=""
            entry.finish=""
            entry.alarmIndex=0
            entry.allDay=false
        }
        exportSheet.showRecord(entry)
    }
    function exportRecord(item) {
        const rows = item.entries || [item]
        const result = backend.export_rows(rows.map(row => row.uid))
        if (!checked(result)) return
        const full = result.value
        if (!item.entries) { exportSheet.showRecord(full[0]); return }
        const byId = new Map(full.map(row => [row.uid, row]))
        const selected = (item.filtered || []).map(row => byId.get(row.uid)).filter(Boolean)
        exportSheet.showRecord({section:item.section,title:item.title,entries:full,filtered:selected})
    }
    property Item backdrop
    property Item reminderPage
    property Item schedulePage
    property bool important: false
    property var sizes: ({})
    property var nav
    property var home
    property var search
    property string family
    property string heading
    property bool showing: false
    opacity: showing ? 1 : 0
    visible: showing || opacity > 0
    Behavior on opacity { NumberAnimation { duration: Prefs.ms(160) } }
    readonly property var backend: typeof notesViewModel !== "undefined" ? notesViewModel : null
    readonly property var records: backend ? backend.records : []
    property string parentUid: ""

    function entriesOn(rows, date) {
        const repeats = backend && rows.some(r => r.repeatIndex) ? backend.repeats_on(date) : []
        return rows.filter(r => r.repeatIndex && !r.done ? repeats.includes(r.uid) : r.date === date)
            .map(r => r.date === date ? r : Object.assign({}, r, {date: date}))
    }
    function checked(result) {
        if (!result.error) return true
        failure.text = result.error
        failure.open()
        return false
    }
    function patch(item, fields) { return checked(backend.patch(item.uid, fields)) }
    function duplicate(item) { return checked(backend.duplicate(item.uid)) }
    MessageDialog { id: failure; title: "Remlys" }
    readonly property var deleted: backend ? backend.deleted : []
    readonly property int retention: Math.max(1, Math.min(30, Prefs.data.trashDays))
    property double now: Date.now()
    function expiredCount(days) {
        return deleted.filter(r => r.deletedAt <= Date.now()-days*86400000).length
    }
    function prune() {
        now = Date.now()
        if (backend && expiredCount(retention)) checked(backend.purge_expired(retention))
    }
    function moveToTrash(id) {
        if (!checked(backend.trash(id))) return false
        if (nav.currentIndex === 6 && readingId === id) nav.currentIndex = 0
        return true
    }
    function restoreEntry(id) { checked(backend.restore(id)) }
    function discard(id) { checked(backend.remove(id)) }
    onRetentionChanged: Qt.callLater(prune)
    Timer { interval: 60000; running: root.deleted.length > 0; repeat: true; onTriggered: root.prune() }
    readonly property int noteCount: records.filter(r=>r.kind===0).length
    signal saveRequested(var entry)
    property int kind: 0
    property string uid: ""
    property bool ruled: true
    property string tint
    property var files: []
    property string message
    property string tool: ""
    readonly property var types: ["Заметка","Расписание","Напоминание"]
    readonly property var glyphs: ["notes","calendar","bell"]
    readonly property string plain: body.text.length ? body.getText(0,body.length).replace(/\uFFFC/g," ").replace(/[\u2028\u2029]/g,"\n") : ""
    readonly property bool hasPhoto: photos.loose.length>0 || body.text.includes("<img ")
    readonly property int words: (plain.match(/[^\s☐☑•]+/g)||[]).length
    function countLabel(n) {
        return n+" "+(n%100>=11 && n%100<=14 ? "слов" : n%10===1 ? "слово" : n%10>=2 && n%10<=4 ? "слова" : "слов")
    }
    Connections {
        target: root.home
        function onRecentRequested() {
            const recent=root.records.slice().sort((a,b)=>(b.recentAt||0)-(a.recentAt||0))
            root.readEntry(recent[0])
        }
        function onCreateRequested() { if (root.nav.currentIndex === 2) root.reminderPage.createEntry(); else if(root.nav.currentIndex===1) root.schedulePage.createEntry(); else root.start(null) }
    }
    property string readingId:""
    property int previousPage:0
    property var content: ({})
    readonly property var reading: {
        const row = records.find(r => r.uid === readingId)
        return row ? Object.assign({}, content, row) : null
    }
    function openEntry(item){
        if(!item || item.kind!==0 || !item.uid || !Prefs.data.readNotes){start(item);return}
        readEntry(item)
    }
    function readEntry(item){
        if(!item || !item.uid)return
        if(nav.currentIndex!==6) previousPage=nav.currentIndex
        const result = backend.open_entry(item.uid)
        if (!checked(result)) return
        readingId = item.uid
        content = result.value
        nav.currentIndex=6
    }
    function toggleMark(id,key) {
        const row = records.find(r => r.uid === id)
        if (row) patch(row, {[key]: !row[key], hiddenRecent:false})
    }
    // Снимок хранит введённые значения, даже если дата или время ещё не дописаны.
    property bool tracking: false
    property var sourceFiles: []
    property var recovery: ({})
    property var requestedItem: null
    property bool fromStartup: false
    readonly property bool canDraft: !!backend && typeof backend.begin_draft === "function"

    function snapshot() {
        return {
            uid: root.uid, parentUid: root.parentUid, kind: root.kind,
            title: titleField.text, html: body.text, plain: root.plain,
            important: root.important, pinned: root.pinned, tint: root.tint,
            date: dateField.text, begin: begin.text, finish: finish.text,
            allDay: allDay.checked, repeatIndex: repeatBox.currentIndex,
            location: place.text, alarmIndex: alarm.currentIndex,
            loosePhotos: photos.loose, drawing: sketch.exportData(), positions: blocks.positions,
            sizes: root.sizes, files: root.files, sourceFiles: root.sourceFiles
        }
    }

    readonly property var draftSnapshot: showing ? snapshot() : null
    onDraftSnapshotChanged: {
        if (tracking && draftSnapshot && canDraft)
            backend.schedule_draft(draftSnapshot)
    }

    // Временная папка вложений меняется при каждом запуске Remlys.
    // Для уже сохранённых файлов постоянным остаётся имя папки с UUID.
    function restoreFiles(draft, currentFiles) {
        const previous = draft.sourceFiles || []
        const known = {}
        function fileId(path) { return path.split("/").slice(-2)[0] }
        for (const url of currentFiles)
            known[fileId(url)] = url
        const coords = Object.assign({}, draft.positions || {})
        const widths = Object.assign({}, draft.sizes || {})
        const urls = (draft.files || []).map(url => {
            if (!previous.includes(url)) return url
            const current = known[fileId(url)]
            if (!current || current === url) return url
            for (const map of [coords, widths]) {
                if (map[url] !== undefined) {
                    map[current] = map[url]
                    delete map[url]
                }
            }
            return current
        })
        return Object.assign({}, draft, {files: urls, positions: coords, sizes: widths})
    }

    Connections {
        target: root.Window.window
        function onClosing(event) {
            if (root.showing && root.canDraft && !root.backend.flush_draft()) {
                event.accepted = false
                root.message = "Не удалось записать черновик. Проверь сохранение перед выходом."
            }
        }
    }

    Component.onCompleted: { Qt.callLater(root.prune); Qt.callLater(root.offerLastDraft) }

    function offerLastDraft() {
        if (!canDraft || showing || recoveryPopup.visible) return
        const result = backend.begin_draft("*")
        if (!checked(result) || !result.entry) return
        fromStartup = true
        requestedItem = {uid: result.entry.uid || ""}
        recovery = result
        recoveryPopup.open()
    }

    function start(item) {
        if (showing || recoveryPopup.visible) return
        if (canDraft) {
            const result = backend.begin_draft(item && item.uid ? item.uid : "")
            if (!checked(result)) return
            if (result.entry) {
                fromStartup = false
                requestedItem = item
                recovery = result
                recoveryPopup.open()
                return
            }
        }
        openEditor(item, null)
    }

    Popup {
        id: recoveryPopup
        objectName: "draftRecovery"
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(Math.max(472, recoveryButtons.implicitWidth + 44), parent ? parent.width - 32 : 472)
        height: recoveryColumn.implicitHeight + 44
        padding: 22
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape
        background: Rectangle { radius: 18; color: Prefs.card; border.color: Prefs.line }
        contentItem: Column {
            id: recoveryColumn
            spacing: 12
            Text {
                text: "Продолжить редактирование?"
                font.family: root.heading
                font.pixelSize: 22
                color: Prefs.ink
            }
            Text {
                width: parent.width
                text: root.recovery.entry?.title || root.recovery.entry?.plain || "Без названия"
                textFormat: Text.PlainText
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                color: Prefs.ink
                font.family: root.family
                font.pixelSize: 16
            }
            Text {
                text: "Черновик от " + (root.recovery.time || "")
                color: Prefs.muted
                font.family: root.family
                font.pixelSize: 14
            }
            Row {
                id: recoveryButtons
                spacing: 8
                Btn {
                    objectName: "draftDelete"
                    text: "Удалить черновик"
                    onClicked: {
                        if (!root.backend.discard_draft()) return
                        recoveryPopup.close()
                        if (!root.fromStartup) root.openEditor(root.requestedItem, null)
                    }
                }
                Btn {
                    objectName: "draftLater"
                    text: "Позже"
                    onClicked: recoveryPopup.close()
                }
                Btn {
                    objectName: "draftResume"
                    text: "Продолжить"
                    active: true
                    onClicked: {
                        recoveryPopup.close()
                        root.openEditor(root.requestedItem, root.recovery.entry)
                    }
                }
            }
        }
    }

    function openEditor(item, draft) {
        tracking = false
        let r = item || {}
        if (r.uid) {
            const result = backend.open_entry(r.uid)
            if (!checked(result)) return
            r = result.value
        }
        sourceFiles = r.files || []
        if (draft) r = restoreFiles(draft, sourceFiles)
        uid = r.uid || ""
        parentUid = r.parentUid || ""
        kind=r.kind||0
        titleField.text=r.title||""
        pendingFormat = false
        body.clear()
        body.text = r.html ? photos.prepare(r.html) : (r.plain || "")
        body.cursorPosition = body.length
        body.cursorPosition = 0
        blocks.positions=Object.assign({},r.positions||{})
        sizes=Object.assign({},r.sizes||{})
        important=!!r.important
        files=r.files||[]
        photos.reset(r.loosePhotos)
        sketch.restore(r.drawing)
        scroll.contentY=0
        tint=r.tint||Prefs.data.entryColor
        ruled=Prefs.data.ruled
        dateField.text=draft ? draft.date : r.date||Qt.formatDate(new Date(),"dd.MM.yyyy")
        begin.text=draft ? draft.begin : r.begin||"17:00"
        finish.text=draft ? draft.finish : r.finish||schedulePage.clock(1020+Prefs.length)
        allDay.checked=!!r.allDay
        repeatBox.currentIndex=r.repeatIndex||0
        place.text=r.location||""
        alarm.currentIndex=(draft || r.kind===1) && r.alarmIndex!==undefined ? r.alarmIndex : Prefs.data.alarm
        pinned=r.pinned||false
        message=""
        if (backdrop) backdrop.scheduleUpdate()
        showing=true
        titleField.forceActiveFocus()
        tracking = true
    }
    function closeEditor(finished) {
        if (!showing) return
        if (canDraft) {
            if (finished) {
                backend.discard_draft()
            } else if (!backend.flush_draft()) {
                message = "Ошибка автосохранения. Черновик остался открыт."
                return
            }
        }
        tracking = false
        options.close()
        showing=false
        nav.forceActiveFocus()
    }
    function save() {
        if(photos.busy)return
        let key=titleField.text.trim()
        if (!key && !plain.trim() && !hasPhoto && !files.length && !sketch.strokes.length) { message="Добавь заголовок, текст, файл или рисунок";return }
        let d=Date.fromLocaleDateString(Qt.locale("ru_RU"), dateField.text, "dd.MM.yyyy")
        if (kind && (isNaN(d.getTime()) || d.getFullYear()<1000)) {message="Проверь дату";showTool("calendar");return}
        let day=kind===1 && allDay.checked
        let valid=/^([01]\d|2[0-3]):[0-5]\d$/
        if (kind && !day && (!valid.test(begin.text) || (kind===1 && (!valid.test(finish.text)||finish.text<=begin.text)))) {
            message="Проверь начало и конец";showTool("clock");return
        }
        let entry={uid:root.uid,parentUid:root.parentUid,kind:kind,title:key||plain.trim().slice(0,60)||(hasPhoto?"Фотография":"Без названия"),
            important:important,positions:blocks.positions,sizes:sizes,drawing:sketch.exportData(),
            loosePhotos:photos.loose,html:body.text,plain:plain,files:files,tint:tint,pinned:pinned, recentAt:Date.now(),
            date:kind?dateField.text:"",begin:kind&&!day?begin.text:"",finish:kind===1&&!day?finish.text:"",
            allDay:day,repeatIndex:kind?repeatBox.currentIndex:0,location:kind===1?place.text:"",
            alarmIndex:kind===1?alarm.currentIndex:0,
            stamp:kind?dateField.text+"  "+(day?"Весь день":begin.text+(kind===1?" – "+finish.text:"")):"Сегодня"}
        if (kind === 2) entry.done = records.some(r=>r.uid===entry.uid && r.done)
        if (!backend) { message = "Запусти Remlys через main.py"; return }
        const result = backend.save(entry)
        if (result.error) { message = result.error; return }
        entry.uid = result.value
        if (readingId === entry.uid && nav.currentIndex === 6) {
            const stored = backend.open_entry(entry.uid)
            content = stored.value || entry
        }
        saveRequested(entry)
        search.clear()
        if(nav.currentIndex!==6 || readingId!==entry.uid)nav.currentIndex=kind
        if (kind === 2) reminderPage.saved(entry,d)
        if (kind === 1) schedulePage.saved(d)
        closeEditor(true)
    }
    property bool pinned: false
    function showTool(name,button) {
        if (options.visible && tool===name && options.parent===button) {
            options.close()
            return
        }
        if (options.visible) options.close()
        if (name==="draw") {
            tool="draw"
            sketch.expanded=!sketch.expanded
            if (sketch.expanded) Qt.callLater(scroll.showEnd)
            return
        }
        if (name==="plus") { tool="plus"; picker.open();return }
        if (name==="pin") {pinned=!pinned;return}
        options.parent=button||sheet
        tool=name
        options.open()
    }
    // Без выделения сохраняем стиль ввода, не форматируя слово под курсором.
    property bool pendingFormat: false
    property int pendingStart: 0
    property int pendingLength: 0
    property bool nextBold: false
    property bool nextItalic: false
    readonly property bool boldOn: pendingFormat ? nextBold : body.cursorSelection.font.bold
    readonly property bool italicOn: pendingFormat ? nextItalic : body.cursorSelection.font.italic
    readonly property bool canFormat: showing && body.activeFocus && !options.visible
                                      && !picker.visible && !removePrompt.visible && !exportSheet.visible && !attachmentDialog.visible

    function armFormat(bold, italic) {
        pendingStart = body.cursorPosition
        pendingLength = body.length
        nextBold = bold
        nextItalic = italic
        pendingFormat = true
    }

    function toggleStyle(name) {
        if (body.selectionStart !== body.selectionEnd) {
            pendingFormat = false
            styleSelection(name)
            return
        }
        armFormat(name === "bold" ? !boldOn : boldOn,
                  name === "italic" ? !italicOn : italicOn)
    }

    function styleSelection(name) {
        const first = body.selectionStart
        const last = body.selectionEnd
        const backwards = body.cursorPosition === first
        // Участки с разными шрифтами правим раздельно, сохраняя второй стиль.
        const runs = []
        let allOn = true
        const text = body.getText(first, last)
        const html = body.getFormattedText(first, last)
        const mixed = html.includes("<span") &&
                      !/<!--StartFragment--><span[^>]*>[^<]*<\/span><!--EndFragment-->/.test(html)
        for (let i = first; i < last;) {
            const step = text.codePointAt(i - first) > 0xffff ? 2 : 1
            const end = mixed ? Math.min(last, i + step) : last
            body.select(i, end)
            const f = body.cursorSelection.font
            const bold = f.bold
            const italic = f.italic
            const prev = runs[runs.length - 1]
            if (prev && prev.bold === bold && prev.italic === italic)
                prev.end = end
            else
                runs.push({start:i, end:end, bold:bold, italic:italic})
            if (!(name === "bold" ? bold : italic))
                allOn = false
            i = end
        }
        for (const run of runs) {
            if (run[name] === !allOn)
                continue
            body.select(run.start, run.end)
            if (name === "bold")
                body.cursorSelection.font.bold = !allOn
            else
                body.cursorSelection.font.italic = !allOn
        }
        body.select(backwards ? last : first, backwards ? first : last)
    }

    // Составной ввод и вставка из буфера могут пройти мимо обработчика клавиш.
    function finishInput() {
        const added = body.length - pendingLength
        const start = pendingStart, end = start + added
        pendingFormat = false
        if (added <= 0 || body.cursorPosition !== end || body.selectionStart !== body.selectionEnd)
            return
        body.select(start, end)
        let font = body.cursorSelection.font
        font.bold = nextBold
        font.italic = nextItalic
        body.cursorSelection.font = font
        body.cursorPosition = end
    }

    function handleTyping(event) {
        if (body.selectionStart !== body.selectionEnd)
            return
        if (event.matches(StandardKey.Undo) || event.matches(StandardKey.Redo)) {
            pendingFormat = false
            return
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter ||
            event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) {
            const bold = boldOn, italic = italicOn
            pendingFormat = false
            Qt.callLater(function() {
                if (root.canFormat && body.selectionStart === body.selectionEnd &&
                        (bold !== root.boldOn || italic !== root.italicOn))
                    root.armFormat(bold, italic)
            })
            return
        }
        if (!pendingFormat || !event.text || body.inputMethodComposing || /[\u0000-\u001f\u007f]/.test(event.text)
                || (event.modifiers & Qt.MetaModifier)
                || ((event.modifiers & Qt.ControlModifier) && !(event.modifiers & Qt.AltModifier)))
            return
        // Первый символ задаёт стиль. Дальше Qt наследует его при обычном вводе.
        const escaped = event.text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
        const css = "white-space:pre; font-weight:" + (nextBold ? 700 : 400)
                  + "; font-style:" + (nextItalic ? "italic" : "normal")
        event.accepted = true
        pendingFormat = false
        body.insert(body.cursorPosition, '<span style="' + css + '">' + escaped + '</span>')
    }

    Shortcut { sequence: "Ctrl+B"; enabled: root.canFormat; onActivated: root.formatText("bold") }
    Shortcut { sequence: "Ctrl+I"; enabled: root.canFormat; onActivated: root.formatText("italic") }

    function formatText(name) {
        body.forceActiveFocus()
        if (name === "bold" || name === "italic")
            toggleStyle(name)
        else {
            let pos=body.selectionStart
            let start=body.getText(0,pos).replace(/[\u2028\u2029]/g,"\n").lastIndexOf("\n")+1
            let old=body.getText(start,Math.min(body.length,start+2))
            let mark=name==="list"?"• ":"☐ "
            if (old==="☐ " || old==="☑ " || old==="• ") body.remove(start,start+2)
            if (mark==="☐ " && old==="☐ ") body.insert(start,"☑ ")
            else if (old!==mark && !(mark==="☐ " && old==="☑ ")) body.insert(start,mark)
        }
    }
    function importFiles(urls) {
        let extra=[], images=[]
        message=""
        for(let i=0;i<urls.length;i++) {
            let url=urls[i].toString()
            if(!/^file:/i.test(url)) continue
            if(/\.(gif|jpe?g|png|bmp|webp|avif|heic|tiff?)$/i.test(url)) images.push(url)
            else extra.push(url)
        }
        if (images.length) {
            let ready = []
            for (const url of images) {
                if (!backend) { ready.push(url); continue }
                const result = backend.photo(url)
                if (checked(result)) ready.push(result.value)
            }
            if (ready.length) photos.add(ready)
        }
        if(extra.length) {
            files=Array.from(new Set(files.concat(extra)))
            if(!images.length) Qt.callLater(scroll.showEnd)
        }
    }
    FileDialog {
        id:picker
        objectName:"photoPicker"
        fileMode:FileDialog.OpenFiles
        title:"Фото, GIF или файл"
        nameFilters:["Все файлы (*)","Изображения (*.jpg *.jpeg *.png *.gif *.bmp *.webp)"]
        onAccepted:root.importFiles(selectedFiles)
    }
    Shortcut { sequence: "Escape"; enabled: root.showing && !options.visible && !picker.visible && !removePrompt.visible && !exportSheet.visible && !attachmentDialog.visible; onActivated: photos.chosen>=0 ? photos.deselect() : root.closeEditor() }
    Shortcut { sequence: "Ctrl+S"; enabled: root.showing && !options.visible && !picker.visible && !removePrompt.visible && !exportSheet.visible && !attachmentDialog.visible; onActivated: root.save() }
    Rectangle { anchors.fill: parent; color: "#52303140" }
    WinterScene {
        objectName:"editorSnow"
        anchors.fill:parent
        visible:Prefs.winter && root.visible
        snowOnly:true
        quiet:true
    }
    MouseArea { anchors.fill: parent; hoverEnabled:true; acceptedButtons: Qt.AllButtons; onWheel: wheel=>wheel.accepted=true }
    function deleteCurrent(){
        if (moveToTrash(uid)) closeEditor(true)
    }
    RemlysDialog {
        id:removePrompt
        anchors.centerIn:parent;modal:true;focus:true
        width:410;title:"Переместить в «Удалённые»?"
        contentItem:Text {
            text:"Сохранённую версию можно будет восстановить в течение "+root.retention+" дн. Несохранённые изменения пропадут."
            wrapMode:Text.Wrap;color:Prefs.ink
        }
        acceptLabel:"Переместить"; acceptName:"trashCurrent";danger:true
        onAccepted:root.deleteCurrent()
    }
    component Btn: Button {
        id: b
        property string hint: ""
        property string symbol: ""
        property bool active: false
        property bool chip: false
        height: 40; width: text ? implicitWidth : 40
        padding: 10; horizontalPadding: text ? 15 : 8
        font.family: root.family; font.pixelSize: Prefs.px(14)
        icon.source: symbol ? "../assets/editorIcons/"+symbol+".png" : ""
        icon.width: text ? 17 : 20; icon.height: text ? 17 : 20
        icon.color: Prefs.ink
        palette.buttonText: Prefs.ink
        opacity: enabled?1:0.36
        hoverEnabled: true
        Accessible.name: hint || text
        ToolTip {
            parent:b
            x:b.width+9; y:(b.height-height)/2
            visible: b.hovered && !!b.hint && !b.down && !options.visible && root.showing && !picker.visible
            delay:320; padding:7; horizontalPadding:12
            contentItem:Text {text:b.hint;color:"white";font.family:root.family;font.pixelSize: Prefs.px(13)}
            background:Rectangle {radius:10;color:"#df292833"}
        }
        background:Glass { raised:b.chip||b.active||b.hovered;pushed:b.down

            radius: b.chip?height/2:12
            color: b.down?Prefs.soft:b.active?Prefs.soft:b.hovered?Prefs.line:b.chip?Prefs.panel:"transparent"
            border.color: b.visualFocus?Prefs.focus:"transparent"
        }
    }
    component PrimaryBtn: Btn {
        id:primaryBtn
        icon.color: Prefs.liquid ? Prefs.ink : "white"
        palette.buttonText: Prefs.liquid ? Prefs.ink : "white"
        background: Facet {
            button:primaryBtn
            action:true
            glass:Prefs.liquid
            corner:primaryBtn.chip ? height/2 : 12
        }
    }

    component Field: TextField {
        font.family: root.family; font.pixelSize: Prefs.px(15); color:Prefs.ink
        height: 40; width: 145
        background:Glass { 
radius: 10; color:Prefs.panel;border.color:parent.activeFocus?"#b5a6f0":Prefs.line}
    }
    component Pill: Glass {
        width: 60; radius: width/2; color:Prefs.card;border.color:Prefs.line
        Repeater {
            model: 8
            Rectangle {z:-1;anchors.centerIn:parent; anchors.verticalCenterOffset:3;width:parent.width+index*2;height:parent.height+index*2;radius:width/2;color:"#03181833"}
        }
    }
    Glass {
        id: sheet
        objectName: "noteEditorWindow"
        anchors.centerIn: parent
        width: parent.width - Math.min(parent.width*0.143,Math.max(16,parent.width-820))
        height: parent.height - Math.min(parent.height*0.12,Math.max(16,parent.height-660))
        radius: 24; color:Prefs.card
        scale: root.showing?1:0.975
        Behavior on scale {NumberAnimation { duration: Prefs.ms(180); easing.type:Easing.OutCubic }}
        readonly property int pad: width<750?16:34
        readonly property bool small: height<670
        TextField {
            id: titleField
            objectName: "noteTitleInput"
            anchors.left:parent.left; anchors.leftMargin:sheet.pad; anchors.right:actions.left; anchors.rightMargin:10
            y:sheet.small?5:15; height:58
            padding:0; background:null
            placeholderText:"Заголовок"; color:Prefs.ink
            font.family:root.heading; font.bold:true; font.pixelSize:sheet.width<800?24:32
            onAccepted:body.forceActiveFocus()
        }
        Row {
            id:actions
            anchors.right:parent.right; anchors.rightMargin:sheet.pad
            y:sheet.small?14:24; spacing:5
            Text { visible:sheet.width>780; text:root.uid?"Редактирование   ":"●  Черновик   ";color:Prefs.muted;font.family:root.family;font.pixelSize: Prefs.px(14);anchors.verticalCenter:parent.verticalCenter }
            Btn {symbol:"undo";hint:"Отменить";enabled:body.canUndo;onClicked:{root.pendingFormat=false;body.undo()}}
            Btn {symbol:"redo";hint:"Повторить";enabled:body.canRedo;onClicked:{root.pendingFormat=false;body.redo()}}
            Btn {
                objectName:"exportCurrent"
                icon.source:"../assets/editorIcons/export.svg"
                hint:"Экспорт текущей версии"
                enabled:!photos.busy
                onClicked:root.exportCurrent()
            }
            Btn {objectName:"ruling";symbol:"ruled";hint:"Разлиновка";active:root.ruled;onClicked:root.ruled=!root.ruled}
            Btn {
                objectName:"deleteEntryButton";visible:root.uid.length>0
                icon.source:"../assets/editorIcons/trash.svg"
                hint:"Переместить в удалённые"
                onClicked:if(Prefs.data.confirmDelete) removePrompt.open(); else root.deleteCurrent()
            }
            Btn {objectName:"closeButton";text:"×";width:40;font.pixelSize: Prefs.px(23);chip:true;hint:"Закрыть и оставить черновик";onClicked:root.closeEditor()}
        }
        Rectangle {id:rule;y:sheet.small?68:88;width:parent.width;height:1;color:Prefs.line}
        Flow {
            id:meta
            x:sheet.pad; y:rule.y+(sheet.small?10:20); width:parent.width-2*x; spacing:7
            Btn {objectName:"typeButton";chip:true;active:true;symbol:root.glyphs[root.kind];text:root.types[root.kind]+"  ⌄";onClicked:root.showTool("type",this)}
            Btn {visible:root.kind!==0;chip:true;symbol:"calendar";text:dateField.text;onClicked:root.showTool("calendar",this)}
            Btn {visible:root.kind!==0;chip:true;symbol:"clock";text:root.kind===1&&allDay.checked?"Весь день":begin.text+(root.kind===1?" – "+finish.text:"");onClicked:root.showTool("clock",this)}
            Btn {visible:root.kind!==0;chip:true;symbol:"repeat";text:repeatBox.currentText;onClicked:root.showTool("repeat",this)}
            Btn {
                visible: root.kind === 2 && !!root.parentUid
                chip: true
                text: "Отвязать"
                hint: "Связано с записью «" + (root.records.find(r => r.uid === root.parentUid)?.title || "") + "»"
                onClicked: root.parentUid = ""
            }
            Btn {visible:root.kind===0 && root.pinned;chip:true;symbol:"pin";text:"Закреплено";onClicked:root.pinned=false}
        }
        Row {
            id:extra
            x:sheet.pad; y:meta.y+meta.height+4
            visible:root.kind===1
            Btn {symbol:"place";width:Math.min(implicitWidth,sheet.width*0.45);text:place.text||"Место";onClicked:root.showTool("place",this)}
            Btn {symbol:"bell";text:alarm.currentText;onClicked:root.showTool("bell",this)}
        }
        readonly property real topY: extra.y+(extra.visible?44:0)+(small?4:12)
        readonly property int foot: height-(small?38:54)
        readonly property var tools: root.kind===0?["pin","draw","color"]:root.kind===1?["calendar","clock","repeat","place","bell","draw","color"]:["calendar","clock","repeat","draw","color"]
        readonly property var tips: ({"bold":"Жирный","italic":"Курсив","list":"Маркер строки","checklist":"Флажок строки","pin":"Закрепить","draw":"Рисунок","color":"Цвет записи","calendar":"Дата","clock":"Время","repeat":"Повтор","place":"Место","bell":"Напомнить"})
        readonly property real step: Math.min(46,Math.max(34,Math.floor((foot-topY-64)/(4+tools.length))))
        Pill {
            id:toolFrame
            x:rail.x+13
            y:sheet.foot+30-height
            height:rail.scrollNeeded ? 60 : sheet.tools.length*sheet.step+72
        }
        Flickable {
            id:rail
            readonly property bool scrollNeeded: contentHeight>height
            x:sheet.width<750?0:10;y:sheet.topY-10;width:86
            height:sheet.foot-y-33;clip:true
            contentHeight:Math.max(height, (4+sheet.tools.length)*sheet.step+50)
            boundsBehavior:Flickable.StopAtBounds
            Pill {
                x:13;y:10;height:4*sheet.step+12
                Column {
                    anchors.centerIn:parent
                    Repeater {
                        model:["bold","italic","list","checklist"]
                        Btn {
                            required property string modelData
                            objectName:modelData
                            symbol:modelData;hint:sheet.tips[modelData];width:42;height:sheet.step
                            focusPolicy:Qt.NoFocus
                            active:modelData==="bold"?root.boldOn:modelData==="italic"?root.italicOn:false
                            onClicked:root.formatText(modelData)
                        }
                    }
                }
            }
            Item {
                x:13;width:60;height:sheet.tools.length*sheet.step+12
                y:rail.scrollNeeded ? rail.contentHeight-height-10 : toolFrame.y-rail.y
                Pill {visible:rail.scrollNeeded;height:parent.height}
                Column {
                    x:9;y:6
                    Repeater {
                        model:sheet.tools
                        Btn {
                            required property string modelData
                            objectName:"tool_"+modelData
                            symbol:modelData==="color"?"":modelData
                            hint:sheet.tips[modelData];width:42;height:sheet.step
                            active:(modelData==="pin" && root.pinned)||(modelData==="draw" && sketch.expanded)
                            Rectangle {visible:parent.modelData==="color";anchors.centerIn:parent;width:20;height:20;radius:10;color:root.tint||"#b5a6f0"
                            }
                            onClicked:root.showTool(modelData,this)
                        }
                    }
                }
            }
        }
        Item {
            x:toolFrame.x;y:sheet.foot-26;width:60;height:56
            Rectangle {visible:!rail.scrollNeeded;x:14;y:-2;width:32;height:1;color:Prefs.line}
            PrimaryBtn {objectName:"attachments";x:8;y:4;width:44;height:44;symbol:"plus";chip:true
                hint:"Фото, GIF или файл";focusPolicy:Qt.NoFocus;onClicked:root.showTool("plus",this)}
        }
        Rectangle {
            id:paper
            x:rail.x+96;y:sheet.topY;width:parent.width-x-sheet.pad
            height:Math.max(50,sheet.foot-y-40)
            color:Prefs.dark?Qt.darker(Prefs.panel,1.13):"white";border.color:Prefs.line;radius:14
            Flickable {
                id:scroll
                anchors.fill:parent;anchors.margins:14
                contentWidth:width;contentHeight:Math.max(height,blocks.y+blocks.height+10)
                function showEnd() {
                    blocks.arrange()
                    let last=sketch.expanded && root.tool==="draw"?sketch:attachments.itemAt(attachments.count-1)
                    if(last) contentY=Math.min(blocks.y+last.y,Math.max(0,blocks.y+last.y+last.height+8-height))
                }
                clip:true;boundsBehavior:Flickable.StopAtBounds
                ScrollBar.vertical:ScrollBar {}
                function reveal() {
                    let r=body.cursorRectangle
                    if(r.y<contentY) contentY=r.y
                    else if(r.y+r.height>contentY+height) contentY=r.y+r.height-height
                }
                MouseArea {anchors.fill:parent;onClicked:{photos.chosen=-1;body.forceActiveFocus();body.cursorPosition=body.length}}
                Repeater {
                    model:root.ruled ? Math.ceil(scroll.height/body.pitch)+2 : 0
                    Rectangle {
                        x:0;width:scroll.width-8;height:1;color:Prefs.line
                        y:Math.round((Math.floor(scroll.contentY/body.pitch)+index+1)*body.pitch)-1
                    }
                }
                PhotoLayer {
                    id:photos; playing:root.showing; objectName:"photoLayer"; field:body;viewport:scroll
                    onFailed:reason=>root.message=reason
                }
                DropArea {
                    anchors.fill:parent
                    onDropped:drop=>{
                        if(drop.hasUrls) {
                            body.cursorPosition=Math.max(0,body.positionAt(0,drop.y))
                            root.importFiles(drop.urls)
                            drop.acceptProposedAction()
                        }
                    }
                }
                TextEdit {
                    id:body; z:1
                    objectName:"noteBodyInput"
                    FontMetrics { id:metrics; font:body.font }
                    readonly property real pitch: Math.max(18,Math.ceil(metrics.height))
                    width:scroll.width-10
                    textFormat:TextEdit.RichText
                    wrapMode:TextEdit.Wrap
                    selectByMouse:true;persistentSelection:true
                    font.family:root.family;font.pixelSize:Prefs.data.textSize
                    color:Prefs.ink;selectionColor:"#d6ceff";selectedTextColor:"#1f1f22"
                    TapHandler {onPressedChanged:if(pressed) photos.chosen=-1}
                    Keys.onPressed:event=>{
                        if(photos.chosen>=0 && (event.key===Qt.Key_Delete || event.key===Qt.Key_Backspace)) {
                            photos.erase(photos.pictures[photos.chosen]);event.accepted=true
                        } else { photos.chosen=-1; root.handleTyping(event) }
                    }
                    onCursorPositionChanged: {
                        if (root.pendingFormat && length === root.pendingLength && cursorPosition !== root.pendingStart)
                            root.pendingFormat = false
                    }
                    onTextChanged: if (root.pendingFormat) root.finishInput()
                    onSelectedTextChanged: if (selectionStart !== selectionEnd) root.pendingFormat = false
                    onCursorRectangleChanged:Qt.callLater(scroll.reveal)
                    Text {visible:!body.length&&!root.hasPhoto;text:"Начни писать…";font:body.font;color:"#92929d"}
                }
                Item {
                    id:blocks
                    y:Math.max(body.height,photos.photoBottom)+14; width:scroll.width-14
                    property var positions:({})
                    property int topLayer:0
                    function raiseBlock(box) {
                        topLayer=Math.max(topLayer, ...Object.keys(positions).map(k=>positions[k].z||0))+1
                        moveBlock(box,box.x,box.y)
                    }
                    function moveBlock(box,px,py) {
                        let next=Object.assign({},positions)
                        next[box.blockKey]={x:px,y:py,z:topLayer}
                        positions=next
                    }
                    function arrange() {
                        let bottom=0
                        for(let i=0;i<=attachments.count;i++){
                            let item=i===attachments.count?sketch:attachments.itemAt(i)
                            if(!item||!item.visible) continue
                            item.autoY=bottom
                            bottom=Math.max(bottom,item.y+item.height+12)
                        }
                        measure()
                    }
                    function measure() {
                        let h=sketch.visible?sketch.y+sketch.height:0
                        for(let i=0;i<attachments.count;i++){
                            let item=attachments.itemAt(i)
                            if(item) h=Math.max(h,item.y+item.height)
                        }
                        height=h
                    }
                    onPositionsChanged:Qt.callLater(measure)
                    Repeater {
                        id:attachments
                        onCountChanged:Qt.callLater(blocks.arrange)
                        model:root.files
                        MediaBlock {
                            required property string modelData
                            required property int index
                            path:modelData
                            available:blocks.width
                            preferred:root.sizes[path]||((gif||photo)?224:320)
                            running:root.showing
                            onResizeRequested: value=>{
                                let next=Object.assign({},root.sizes)
                                next[path]=value
                                root.sizes=next
                            }
                            onSaveRequested: root.saveAttachment(path)
                            onRemoved: {
                                let next=Object.assign({},root.sizes)
                                delete next[path]
                                let coords=Object.assign({},blocks.positions)
                                delete coords[path]
                                blocks.positions=coords
                                root.sizes=next
                                root.files=root.files.filter((v,i)=>i!==index)
                            }
                        }
                    }
                    SketchPad {
                        id: sketch
                        available: blocks.width
                        // Точки добавляются в существующий массив. Снимаем весь штрих при отпускании.
                        Connections {
                            target: {
                                const canvas = Array.from(sketch.children).find(child => child instanceof Canvas)
                                return canvas ? Array.from(canvas.children).find(child => child instanceof MouseArea) || null : null
                            }
                            function onPressedChanged() {
                                if (target && !target.pressed && root.tracking && root.canDraft)
                                    root.backend.schedule_draft(root.snapshot())
                            }
                        }
                    }
                }
            }
        }
        Text {
            x:paper.x;width:saveBtn.x-x-14;y:sheet.foot-height/2
            text:root.message||(Prefs.data.wordCount?root.countLabel(root.words):"");color:root.message?(Prefs.dark?"#ff939c":"#a53e44"):Prefs.muted
            font.family:root.family;font.pixelSize: Prefs.px(14);horizontalAlignment:Text.AlignRight;wrapMode:Text.Wrap
        }
        PrimaryBtn {
            id:saveBtn;objectName:"saveButton"
            anchors.right:parent.right;anchors.rightMargin:sheet.pad;y:sheet.foot-24
            enabled:!photos.busy;text:"Сохранить";width:145;height:48
            font.pixelSize: Prefs.px(16)
            onClicked:root.save()
        }
        Popup {
            id:options
            objectName:"toolMenu"
            closePolicy:Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
            modal:false
            readonly property point offset: parent ? parent.mapToItem(sheet,0,0) : Qt.point(0,0)
            x:(root.tool==="type"?sheet.pad:paper.x)-offset.x
            y:(root.tool==="type"?meta.y+44:Math.max(8,sheet.foot-height-12))-offset.y
            width:Math.min(356,sheet.width-paper.x-8);height:fields.implicitHeight+32
            padding:16;focus:true
            background:Glass { 
color:Prefs.card;radius:18;border.color:Prefs.line}
            contentItem:Column {
                id:fields;spacing:12
                Repeater {
                    model:root.tool==="type"?root.types:[]
                    Btn {
                        required property int index
                        required property string modelData
                        objectName:"kind"+index
                        width:fields.width;symbol:root.glyphs[index];text:modelData;active:index===root.kind
                        onClicked:{ root.kind=index;root.message="";options.close() }
                    }
                }
                Text {visible:root.tool!=="type";text:sheet.tips[root.tool]||"";font.family:root.heading;font.pixelSize: Prefs.px(21);color:Prefs.ink}
                Row {
                    visible:root.tool==="calendar";spacing:8
                    Field {id:dateField;objectName:"dateField";inputMask:"99.99.9999";width:136}
                    Btn {text:"Сегодня";chip:true;onClicked:dateField.text=Qt.formatDate(new Date(),"dd.MM.yyyy")}
                    Btn {text:"+1";hint:"Завтра";chip:true;onClicked:dateField.text=Qt.formatDate(new Date(Date.now()+86400000),"dd.MM.yyyy")}
                }
                CheckBox {id:allDay;objectName:"allDay";visible:root.tool==="clock"&&root.kind===1;text:"Весь день"}
                Row {
                    visible:root.tool==="clock"&&!(root.kind===1&&allDay.checked);spacing:8
                    Field {id:begin;objectName:"begin";inputMask:"99:99";width:105}
                    Text {visible:root.kind===1;text:"до";anchors.verticalCenter:parent.verticalCenter}
                    Field {id:finish;objectName:"finish";visible:root.kind===1;inputMask:"99:99";width:105}
                }
                Field {id:place;visible:root.tool==="place";width:parent.width;placeholderText:"Где проходит событие?"}
                RemlysCombo {id:repeatBox;visible:root.tool==="repeat";width:parent.width;model:["Без повтора","Ежедневно","По будням","Еженедельно","Пн и Ср","Ежемесячно"]}
                RemlysCombo {id:alarm;visible:root.tool==="bell";width:parent.width;model:["Без напоминания","В момент начала","За 5 минут","За 15 минут","За 30 минут","За час","За день"]}
                Row {
                    visible:root.tool==="color";spacing:6
                    Repeater {
                        model:["#b5a6f0","#87bded","#8fceba","#eec17b","#ea999f","#b1b5c0"]
                        Btn {
                            required property string modelData
                            width:42;active:root.tint===modelData
                            Rectangle {anchors.centerIn:parent;width:24;height:24;radius:12;color:parent.modelData}
                            onClicked:{root.tint=modelData;options.close()}
                        }
                    }
                }
                PrimaryBtn {objectName:"optionsDone";visible:root.tool!=="type"&&root.tool!=="color";text:"Готово";anchors.right:parent.right;onClicked:{root.message="";options.close()}}
            }
        }
    }
}
