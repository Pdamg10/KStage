import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: root

    property var music: null
    property bool hovered: false
    // "playing" | "active" | "always"
    property string visibilityMode: "active"
    // "card" | "pill" | "transparent" | "vinyl"
    property string layoutStyle: "card"
    // "compact" | "normal" | "large"
    property string sizePreset: "normal"
    // "rounded" | "circle" | "square"
    property string artShape: "rounded"
    property bool showAlbumArt: true
    property bool showArtist: true
    property bool showAlbum: false
    property bool showControls: true
    property bool showProgressBar: true
    property bool showPlayerBadge: false
    property bool wheelVolume: true
    property int maxWidth: 340
    property real bgOpacity: 0.56
    property int cornerRadius: 14
    property color cardColor: "#0f121f"
    property string uiFontFamily: ""
    property color textColor: "#f8fafc"
    property color accentColor: "#c4b5fd"
    property string alignment: "center"

    readonly property bool hasPlayer: music !== null && music !== undefined && music.hasPlayer
    readonly property bool hasTrack: hasPlayer && music.track.trim().length > 0

    readonly property bool shouldShow: {
        if (!hasPlayer) return false
        if (visibilityMode === "always") return true
        if (visibilityMode === "active") return hasTrack || music.isPlaying || music.isPaused
        // "playing": show when playing, or briefly on hover if paused with a track
        return music.isPlaying || (hovered && music.isPaused && hasTrack)
    }

    readonly property bool isPill: layoutStyle === "pill"
    readonly property bool isTransparent: layoutStyle === "transparent"
    readonly property bool isVinyl: layoutStyle === "vinyl"
    readonly property bool isCompact: sizePreset === "compact"
    readonly property bool isLarge: sizePreset === "large"

    readonly property int cardHeight: {
        if (isCompact) return isPill ? 40 : 44
        if (isLarge) return isPill ? 56 : 64
        return isPill ? 46 : 54
    }
    readonly property int coverSize: {
        if (isCompact) return isPill ? 28 : 30
        if (isLarge) return isPill ? 40 : 46
        return isPill ? 32 : 38
    }
    readonly property real coverRadius: {
        if (isVinyl || artShape === "circle") return coverSize / 2
        if (artShape === "square") return 2
        return isCompact ? 6 : 8
    }
    readonly property real resolvedCardRadius: isPill ? Math.round(cardHeight / 2) : Math.min(Math.round(cardHeight / 2), Math.max(0, cornerRadius))
    readonly property int btnSmall: isCompact ? 22 : (isLarge ? 30 : 26)
    readonly property int btnPlay: isCompact ? 26 : (isLarge ? 34 : 30)
    readonly property real titlePt: isCompact ? 9 : (isLarge ? 11 : 10)
    readonly property real subPt: isCompact ? 7.8 : (isLarge ? 9.2 : 8.5)
    readonly property int effectiveMaxWidth: Math.max(220, Math.min(520, maxWidth))
    readonly property bool progressVisible: showProgressBar && hasPlayer && music.length > 0

    readonly property string subtitleText: {
        if (!hasPlayer) return ""
        const parts = []
        const art = (music.artist || "").trim()
        const alb = (music.album || "").trim()
        const idn = (music.identity || "").trim()
        if (art.length > 0) {
            parts.push(art)
        } else {
            parts.push(music.isPlaying ? "Reproduciendo" : "En pausa")
        }
        if (showAlbum && alb.length > 0 && alb !== art) {
            parts.push(alb)
        }
        if (showPlayerBadge && idn.length > 0) {
            parts.push(idn)
        }
        return parts.join(" · ")
    }

    implicitWidth: Math.min(effectiveMaxWidth, card.implicitWidth)
    implicitHeight: shouldShow ? (card.implicitHeight + 4) : 0
    clip: true

    Behavior on implicitHeight {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: root.alignment !== "left"
            visible: root.alignment !== "left"
        }

        Rectangle {
            id: card
            Layout.maximumWidth: Math.max(200, Math.min(root.effectiveMaxWidth, root.width))
            implicitWidth: Math.min(root.effectiveMaxWidth, contentRow.implicitWidth + (root.isPill ? 24 : 20))
            implicitHeight: root.cardHeight
            radius: root.resolvedCardRadius
            opacity: root.shouldShow ? 1.0 : 0.0
            visible: opacity > 0.01
            clip: true

            color: root.isTransparent
                ? "transparent"
                : Qt.rgba(root.cardColor.r, root.cardColor.g, root.cardColor.b, Math.max(0.0, Math.min(0.92, root.bgOpacity)))
            border.width: root.isTransparent ? 0 : 1
            border.color: (root.hasPlayer && root.music.isPlaying)
                ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.48)
                : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.18)

            Behavior on opacity {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }

            // Optional wheel-to-volume control over the card (zero background overhead)
            WheelHandler {
                enabled: root.wheelVolume && root.hasPlayer
                onWheel: function(event) {
                    const step = event.angleDelta.y > 0 ? 0.05 : -0.05
                    if (root.hasPlayer && root.music.adjustVolume) {
                        root.music.adjustVolume(step)
                    }
                }
            }

            RowLayout {
                id: contentRow
                anchors.fill: parent
                anchors.leftMargin: root.isPill ? 12 : 10
                anchors.rightMargin: root.isPill ? 12 : 10
                anchors.bottomMargin: root.progressVisible ? 3 : 0
                spacing: root.isCompact ? 8 : 10

                // Album Cover (clicking raises active player; vinyl style spins smoothly ONLY while playing!)
                Item {
                    id: coverFrame
                    visible: root.showAlbumArt
                    Layout.preferredWidth: root.coverSize
                    Layout.preferredHeight: root.coverSize
                    Layout.alignment: Qt.AlignVCenter

                    RotationAnimator on rotation {
                        running: root.isVinyl && root.hasPlayer && root.music.isPlaying && root.shouldShow
                        from: coverFrame.rotation
                        to: coverFrame.rotation + 360
                        duration: 9000
                        loops: Animation.Infinite
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: root.coverRadius
                        color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.18)
                        border.width: 1
                        border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.34)
                    }

                    Kirigami.ShadowedImage {
                        id: coverImg
                        anchors.fill: parent
                        source: (root.hasPlayer && root.music.artUrl.length > 0) ? root.music.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 96
                        sourceSize.height: 96
                        radius: root.coverRadius
                        visible: status === Image.Ready
                        border.width: 1
                        border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.34)
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: coverImg.status !== Image.Ready
                        text: "♪"
                        color: root.accentColor
                        font.pointSize: root.isCompact ? 12 : (root.isLarge ? 17 : 15)
                    }

                    // Vinyl spindle dot when layoutStyle === "vinyl"
                    Rectangle {
                        visible: root.isVinyl
                        anchors.centerIn: parent
                        width: Math.max(7, Math.round(root.coverSize * 0.24))
                        height: width
                        radius: width / 2
                        color: Qt.rgba(0.06, 0.07, 0.12, 0.92)
                        border.width: 1.5
                        border.color: root.accentColor
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: (root.hasPlayer && root.music.canRaise) ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (root.hasPlayer) root.music.raisePlayer()
                        }
                    }
                }

                // Track & Artist/Album/Player Badge (clicking raises active player)
                Item {
                    Layout.fillWidth: true
                    Layout.minimumWidth: root.showControls ? 86 : 120
                    Layout.preferredHeight: root.coverSize
                    Layout.alignment: Qt.AlignVCenter

                    ColumnLayout {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        spacing: root.isCompact ? 0 : 1

                        Text {
                            Layout.fillWidth: true
                            text: root.hasTrack
                                ? root.music.track
                                : (root.hasPlayer ? root.music.identity : "Música")
                            color: root.textColor
                            font.family: root.uiFontFamily
                            font.pointSize: root.titlePt
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: root.showArtist || root.showPlayerBadge
                            Layout.fillWidth: true
                            text: root.subtitleText
                            color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.70)
                            font.family: root.uiFontFamily
                            font.pointSize: root.subPt
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: (root.hasPlayer && root.music.canRaise) ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (root.hasPlayer) root.music.raisePlayer()
                        }
                    }
                }

                // Playback Controls
                RowLayout {
                    visible: root.showControls
                    Layout.alignment: Qt.AlignVCenter
                    spacing: root.isCompact ? 2 : 4

                    // Previous
                    Rectangle {
                        width: root.btnSmall
                        height: root.btnSmall
                        radius: width / 2
                        color: prevArea.containsMouse
                            ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.14)
                            : "transparent"
                        opacity: (root.hasPlayer && root.music.canGoPrevious) ? 0.92 : 0.32

                        Text {
                            anchors.centerIn: parent
                            text: "⏮"
                            color: root.textColor
                            font.pointSize: root.isCompact ? 8.5 : 9.5
                        }

                        MouseArea {
                            id: prevArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.hasPlayer) root.music.previousTrack()
                            }
                        }
                    }

                    // Play / Pause
                    Rectangle {
                        width: root.btnPlay
                        height: root.btnPlay
                        radius: width / 2
                        color: playArea.containsMouse
                            ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.38)
                            : Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.22)
                        border.width: 1
                        border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.48)

                        Text {
                            anchors.centerIn: parent
                            text: (root.hasPlayer && root.music.isPlaying) ? "⏸" : "▶"
                            color: root.textColor
                            font.pointSize: root.isCompact ? 9 : 10
                        }

                        MouseArea {
                            id: playArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.hasPlayer) root.music.togglePlayPause()
                            }
                        }
                    }

                    // Next
                    Rectangle {
                        width: root.btnSmall
                        height: root.btnSmall
                        radius: width / 2
                        color: nextArea.containsMouse
                            ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.14)
                            : "transparent"
                        opacity: (root.hasPlayer && root.music.canGoNext) ? 0.92 : 0.32

                        Text {
                            anchors.centerIn: parent
                            text: "⏭"
                            color: root.textColor
                            font.pointSize: root.isCompact ? 8.5 : 9.5
                        }

                        MouseArea {
                            id: nextArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.hasPlayer) root.music.nextTrack()
                            }
                        }
                    }
                }
            }

            // Discreet interactive progress bar along bottom edge (click to seek when canSeek)
            Item {
                id: progressTrack
                visible: root.progressVisible
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: root.isPill ? Math.round(root.resolvedCardRadius * 0.65) : 0
                anchors.rightMargin: root.isPill ? Math.round(root.resolvedCardRadius * 0.65) : 0
                height: progressMouse.containsMouse ? 6 : 3

                Behavior on height {
                    NumberAnimation { duration: 120; easing.type: Easing.OutQuad }
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.14)
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Math.max(0, Math.min(parent.width, parent.width * (root.hasPlayer ? root.music.progressRatio : 0)))
                    color: root.accentColor

                    Behavior on width {
                        NumberAnimation { duration: 280; easing.type: Easing.OutQuad }
                    }
                }

                MouseArea {
                    id: progressMouse
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 10
                    hoverEnabled: true
                    cursorShape: (root.hasPlayer && root.music.canSeek) ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: function(mouse) {
                        if (root.hasPlayer && root.music.canSeek && width > 0) {
                            root.music.seekToRatio(mouse.x / width)
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: root.alignment !== "right"
            visible: root.alignment !== "right"
        }
    }
}
