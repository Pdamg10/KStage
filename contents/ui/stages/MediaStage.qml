import QtQuick
import QtQuick.Layouts
import QtMultimedia
import Qt.labs.folderlistmodel

Item {
    id: root

    // "file" | "folder"
    property string sourceType: "file"
    property string filePath: ""
    property string folderPath: ""
    // "contain" | "cover"
    property string fitMode: "contain"
    property int cornerRadius: 16
    property real mediaOpacity: 1.0
    property bool muted: true
    property real volume: 0.5
    property bool pauseOnBattery: true
    property bool onBattery: false
    property string uiFontFamily: ""
    property color textColor: "#f8fafc"
    property color accentColor: "#c4b5fd"

    property int currentFolderIndex: 0
    property bool userPaused: false
    property bool localMuted: muted

    onMutedChanged: localMuted = muted

    function toFileUrl(rawPath) {
        const s = (rawPath || "").trim()
        if (!s) return ""
        if (s.startsWith("file://") || s.startsWith("http://") || s.startsWith("https://")) {
            return s
        }
        return "file://" + s
    }

    function detectKind(urlString) {
        const lower = (urlString || "").toLowerCase().split("?")[0]
        if (!lower) return "empty"
        if (lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv")
            || lower.endsWith(".mov") || lower.endsWith(".m4v") || lower.endsWith(".ogv")
            || lower.endsWith(".avi")) {
            return "video"
        }
        if (lower.endsWith(".gif") || lower.endsWith(".webp")) {
            return "animated"
        }
        return "image"
    }

    FolderListModel {
        id: folderModel
        folder: root.sourceType === "folder" ? root.toFileUrl(root.folderPath) : ""
        nameFilters: [
            "*.png", "*.jpg", "*.jpeg", "*.webp", "*.gif", "*.svg", "*.bmp",
            "*.mp4", "*.webm", "*.mkv", "*.mov", "*.m4v", "*.ogv"
        ]
        showDirs: false
        showDotAndDotDot: false
        sortField: FolderListModel.Name

        onCountChanged: {
            if (count <= 0) {
                root.currentFolderIndex = 0
            } else if (root.currentFolderIndex >= count) {
                root.currentFolderIndex = 0
            }
        }
    }

    readonly property int itemCount: sourceType === "folder" ? folderModel.count : (filePath.trim().length > 0 ? 1 : 0)

    readonly property string activeUrl: {
        if (sourceType === "folder") {
            if (folderModel.count <= 0) return ""
            const idx = Math.max(0, Math.min(currentFolderIndex, folderModel.count - 1))
            const u = folderModel.get(idx, "fileUrl")
            return u ? String(u) : ""
        }
        return toFileUrl(filePath)
    }

    readonly property string activeFileName: {
        if (sourceType === "folder" && folderModel.count > 0) {
            const idx = Math.max(0, Math.min(currentFolderIndex, folderModel.count - 1))
            return String(folderModel.get(idx, "fileName") || "")
        }
        const parts = (filePath || "").split("/")
        return parts.length > 0 ? parts[parts.length - 1] : ""
    }

    readonly property string mediaKind: detectKind(activeUrl)
    readonly property bool isAnimatedOrVideo: mediaKind === "animated" || mediaKind === "video"
    readonly property bool autoBatteryPaused: pauseOnBattery && onBattery && isAnimatedOrVideo
    readonly property bool effectivelyPaused: userPaused || autoBatteryPaused

    function nextItem() {
        if (sourceType !== "folder" || folderModel.count <= 1) return
        currentFolderIndex = (currentFolderIndex + 1) % folderModel.count
    }

    function previousItem() {
        if (sourceType !== "folder" || folderModel.count <= 1) return
        currentFolderIndex = (currentFolderIndex - 1 + folderModel.count) % folderModel.count
    }

    function togglePause() {
        if (!isAnimatedOrVideo) return
        userPaused = !userPaused
    }

    HoverHandler {
        id: mediaHover
    }

    // Visual frame container
    Rectangle {
        id: mediaFrame
        anchors.fill: parent
        radius: root.cornerRadius
        clip: true
        color: root.mediaKind === "empty"
            ? Qt.rgba(0.06, 0.07, 0.12, 0.36)
            : "transparent"
        border.width: root.mediaKind === "empty" ? 1 : 0
        border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.32)

        // 1. Static Image (zero video/animation overhead)
        Loader {
            anchors.fill: parent
            active: root.mediaKind === "image" && root.activeUrl.length > 0
            sourceComponent: Image {
                source: root.activeUrl
                opacity: root.mediaOpacity
                fillMode: root.fitMode === "cover" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
                cache: false
            }
        }

        // 2. Animated GIF / WebP (pausable)
        Loader {
            anchors.fill: parent
            active: root.mediaKind === "animated" && root.activeUrl.length > 0
            sourceComponent: AnimatedImage {
                source: root.activeUrl
                opacity: root.mediaOpacity
                fillMode: root.fitMode === "cover" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                cache: false
                playing: true
                paused: root.effectivelyPaused
            }
        }

        // 3. Local Video (QtMultimedia — instantiated ONLY when playing a video)
        Loader {
            anchors.fill: parent
            active: root.mediaKind === "video" && root.activeUrl.length > 0
            sourceComponent: Item {
                id: videoHost

                function syncPlayback() {
                    if (root.effectivelyPaused) {
                        videoPlayer.pause()
                    } else {
                        videoPlayer.play()
                    }
                }

                MediaPlayer {
                    id: videoPlayer
                    source: root.activeUrl
                    loops: MediaPlayer.Infinite
                    audioOutput: AudioOutput {
                        muted: root.localMuted
                        volume: root.volume
                    }
                    videoOutput: videoSurface
                    onSourceChanged: videoHost.syncPlayback()
                }

                VideoOutput {
                    id: videoSurface
                    anchors.fill: parent
                    opacity: root.mediaOpacity
                    fillMode: root.fitMode === "cover"
                        ? VideoOutput.PreserveAspectCrop
                        : VideoOutput.PreserveAspectFit
                }

                Connections {
                    target: root
                    function onEffectivelyPausedChanged() {
                        videoHost.syncPlayback()
                    }
                }

                Component.onCompleted: syncPlayback()
                Component.onDestruction: videoPlayer.stop()
            }
        }

        // Empty state helper
        ColumnLayout {
            anchors.centerIn: parent
            visible: root.mediaKind === "empty"
            spacing: 6
            width: Math.min(parent.width - 24, 260)

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "🎬 Modo Media listo"
                color: root.accentColor
                font.family: root.uiFontFamily
                font.pointSize: 11
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "Abre Configurar → Escenario y Media para elegir una imagen, GIF, video o carpeta."
                color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.78)
                font.family: root.uiFontFamily
                font.pointSize: 9
            }
        }

        // Click on animated/video toggles pause directly
        MouseArea {
            anchors.fill: parent
            enabled: root.isAnimatedOrVideo
            acceptedButtons: Qt.LeftButton
            cursorShape: root.isAnimatedOrVideo ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.togglePause()
        }

        // Subtle paused badge when paused by battery saver or user
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 8
            visible: root.effectivelyPaused && root.isAnimatedOrVideo
            implicitWidth: pausedLabel.implicitWidth + 14
            implicitHeight: pausedLabel.implicitHeight + 6
            radius: 10
            color: Qt.rgba(0.05, 0.06, 0.10, 0.65)
            border.width: 1
            border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.35)

            Text {
                id: pausedLabel
                anchors.centerIn: parent
                text: root.autoBatteryPaused && !root.userPaused ? "⏸ Ahorro batería" : "⏸ Pausado"
                color: root.textColor
                font.family: root.uiFontFamily
                font.pointSize: 8.5
            }
        }

        // Floating discreet hover control pill (zero visual noise at rest)
        Rectangle {
            id: controlPill
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            implicitWidth: controlsRow.implicitWidth + 16
            implicitHeight: 32
            radius: 16
            color: Qt.rgba(0.05, 0.06, 0.11, 0.72)
            border.width: 1
            border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.36)

            readonly property bool hasControls: root.isAnimatedOrVideo || root.itemCount > 1
            opacity: (hasControls && mediaHover.hovered) ? 1.0 : 0.0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: 180
                    easing.type: Easing.OutCubic
                }
            }

            RowLayout {
                id: controlsRow
                anchors.centerIn: parent
                spacing: 6

                // Previous file in folder
                Rectangle {
                    visible: root.itemCount > 1
                    width: 24
                    height: 24
                    radius: 12
                    color: prevFileArea.containsMouse
                        ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.16)
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "⏮"
                        color: root.textColor
                        font.pointSize: 9
                    }

                    MouseArea {
                        id: prevFileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.previousItem()
                    }
                }

                // Play / Pause for GIF/WebP/Video
                Rectangle {
                    visible: root.isAnimatedOrVideo
                    width: 26
                    height: 26
                    radius: 13
                    color: pauseMediaArea.containsMouse
                        ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.40)
                        : Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.24)

                    Text {
                        anchors.centerIn: parent
                        text: root.effectivelyPaused ? "▶" : "⏸"
                        color: root.textColor
                        font.pointSize: 9.5
                    }

                    MouseArea {
                        id: pauseMediaArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.togglePause()
                    }
                }

                // Mute / Unmute for Video
                Rectangle {
                    visible: root.mediaKind === "video"
                    width: 24
                    height: 24
                    radius: 12
                    color: muteArea.containsMouse
                        ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.16)
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: root.localMuted ? "🔇" : "🔊"
                        color: root.textColor
                        font.pointSize: 9
                    }

                    MouseArea {
                        id: muteArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.localMuted = !root.localMuted
                    }
                }

                // Next file in folder
                Rectangle {
                    visible: root.itemCount > 1
                    width: 24
                    height: 24
                    radius: 12
                    color: nextFileArea.containsMouse
                        ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.16)
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "⏭"
                        color: root.textColor
                        font.pointSize: 9
                    }

                    MouseArea {
                        id: nextFileArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.nextItem()
                    }
                }

                // Index indicator when browsing a folder
                Text {
                    visible: root.itemCount > 1
                    text: (root.currentFolderIndex + 1) + "/" + root.itemCount
                    color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.72)
                    font.family: root.uiFontFamily
                    font.pointSize: 8.5
                    leftPadding: 2
                    rightPadding: 2
                }
            }
        }
    }
}
