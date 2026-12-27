import "styles"
import "components"
import "pages"
import "editor"
import QtQuick
import QtQuick.Controls.Basic


Rectangle {
    id: root
    Theme { id: appTheme }
    objectName: "root"
    FontLoader {
        id: headingFont
        source: appTheme.headingFont
    }

    width: 1400
    height: 900
    color: appTheme.surface

    FontLoader {
        id: interFont
        source: appTheme.bodyFont
    }

    // Содержимое под окном редактора
    Rectangle {
        id: mainPage
        enabled: !editorOverlay.visible
        visible: !editorOverlay.visible
        anchors.fill: parent
        color: appTheme.surface
        WinterScene {
            anchors.fill:parent
            visible:Prefs.winter
            quiet:sidebar.currentIndex !== 4
        }
        RemlysPanel {
            id: sidebar
            searching: globalSearch.visible
            readerOrigin: editorOverlay.previousPage
            x: Prefs.liquid ? 12 : 0
            y: x
            RecentPanel {
                id: recentPanel
                searchActive: globalSearch.visible
                editor: editorOverlay
                family: appTheme.body
                compact: sidebar.compact
                y: 232 + sidebar.offset + sidebar.homeSpace
                width: parent.width
                height: Math.max(0, parent.height - y - 112)
            }
            height: parent.height - 2*y
            fontName: appTheme.body
        }
        Item {
            id: contentArea
            objectName: "contentArea"
            // Lay out pages once per toggle. Only the visual transform follows the rail.
            x: sidebar.x + sidebar.width
            width: parent.width - sidebar.x - (sidebar.normalCompact ? 68 : 240)
            transform: Scale {
                xScale: (mainPage.width - contentArea.x) / Math.max(1,contentArea.width)
            }
            layer.enabled: sidebar.moving && sidebar.currentIndex !== 3
            layer.smooth: true
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            RemlysHome {
                id: homePage
                editor: editorOverlay
                navigation: sidebar
                anchors.fill: parent
                visible: sidebar.currentIndex === 4
                fontName: appTheme.body
            }
            Text {
                id: pageTitle
                visible: sidebar.currentIndex === 0
                objectName: "pageTitle"
                x: 40
                y: 34
                text: sidebar.title
                font.family: appTheme.title
                font.italic: false
                font.pixelSize: appTheme.titleSize
                font.weight: Font.Bold
                color: appTheme.ink
            }
            NoteView {
                anchors.fill: parent
                editor: editorOverlay
                visible: sidebar.currentIndex === 6
            }
            DeletedPage {
                anchors.fill: parent
                visible: sidebar.currentIndex === 5
                editor: editorOverlay
            }
            Item {
                id: notesPage
                anchors.fill: parent
                visible: sidebar.currentIndex === 0
                Glass {
                    id: searchContainer
                    festive:true
                    x: 40
                    y: 106
                    width: parent.width - 80
                    height: 46
                    radius: Prefs.liquid?23:10
                    color: Prefs.liquid?Prefs.glass:appTheme.panel
                    border.color: searchField.activeFocus ? "#bbbbbb" : appTheme.outline
                    Image {
                        x: 16
                        y: 14
                        width: 18
                        height: 18
                        source: "assets/icons/searchNeutral.svg"
                        opacity: 0.95
                    }
                    TextField {
                        id: searchField
                        objectName: "searchField"
                        x: 46
                        width: parent.width - 60
                        height: parent.height
                        padding: 0
                        placeholderText: "Поиск заметок..."
                        placeholderTextColor: appTheme.muted
                        color: appTheme.ink
                        font.family: appTheme.body
                        font.pixelSize: appTheme.inputSize
                        font.weight: Font.Normal
                        background: Item {}
                    }
                }

                Rectangle {
                    id: countBadge
                    x: pageTitle.x + pageTitle.width + 14
                    y: pageTitle.y + (pageTitle.height - height) / 2
                    height: 30
                    radius: 15
                    width: notesCount.width + 24
                    color: appTheme.selected
                    Text {
                        id: notesCount
                        objectName: "notesCount"
                        anchors.centerIn: parent
                        text: editorOverlay.noteCount
                        font.family: appTheme.body
                        font.pixelSize: appTheme.inputSize
                        font.bold: true
                        color: appTheme.ink
                    }
                }
            }
            Schedule {
                id: schedule
                anchors.fill: parent
                visible: sidebar.currentIndex === 1
                editor: editorOverlay
                family: appTheme.body
                heading: appTheme.title
            }
            Reminders {
                id: reminders
                anchors.fill: parent
                visible: sidebar.currentIndex === 2
                editor: editorOverlay
                family: appTheme.body
                heading: appTheme.title
            }
            EntryList {
                id: notesList
                objectName: "notesList"
                anchors.fill: parent
                anchors.topMargin: 168
                visible: sidebar.currentIndex === 0
                editor: editorOverlay
                section: sidebar.currentIndex
                query: section === 0 ? searchField.text : ""
                family: appTheme.body
            }
        }
        // Settings has its own rail width. Keep the hidden calendar and notes at their normal size.
        SettingsPage {
            id: preferences
            selected: sidebar.currentIndex === 3
            visible: selected
            x: sidebar.x + sidebar.width
            width: parent.width - sidebar.x - (sidebar.expandedInSettings ? 240 : 68)
            height: parent.height
            transform: Scale {
                xScale: (mainPage.width - preferences.x) / Math.max(1,preferences.width)
            }
            search: globalSearch
            editor: editorOverlay
        }
    }
    FrozenBackdrop {
        id: frozenPage
        anchors.fill: parent
        sourceItem: mainPage
        visible: editorOverlay.visible
    }
    RemlysEditor {
        id: editorOverlay
        reminderPage: reminders
        schedulePage: schedule
        backdrop: frozenPage
        anchors.fill: parent
        home: homePage
        nav: sidebar
        search: searchField
        family: appTheme.body
        heading: appTheme.title
    }

    WelcomeTour {
        rail:sidebar
        home:homePage
        searchTarget:recentPanel
        editor:editorOverlay
    }
    GlobalSearch {
        id: globalSearch
        page: mainPage
        home: homePage
        sidebar: recentPanel
        editor: editorOverlay
        family: appTheme.body
    }
}
