import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property var music: null
    property bool hovered: false
    // "playing" | "active" | "always"
    property string visibilityMode: "active"
    property bool showAlbumArt: true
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

    implicitWidth: Math.min(340, card.implicitWidth)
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
            Layout.maximumWidth: Math.max(220, root.width)
            implicitWidth: Math.min(340, contentRow.implicitWidth + 20)
            implicitHeight: 54
            radius: 14
            opacity: root.shouldShow ? 1.0 : 0.0
            visible: opacity > 0.01

            color: Qt.rgba(0.06, 0.07, 0.12, 0.56)
            border.width: 1
            border.color: (root.hasPlayer && root.music.isPlaying)
                ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.44)
                : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.18)

            Behavior on opacity {
                NumberAnimation {
                    duration: 220
                    easing.type: Easing.OutCubic
                }
            }

            RowLayout {
                id: contentRow
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 10

                // Album Cover (clicking raises Custom Music Player)
                Rectangle {
                    visible: root.showAlbumArt
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    Layout.alignment: Qt.AlignVCenter
                    radius: 8
                    clip: true
                    color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.18)
                    border.width: 1
                    border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.30)

                    Image {
                        id: coverImg
                        anchors.fill: parent
                        source: (root.hasPlayer && root.music.artUrl.length > 0) ? root.music.artUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        sourceSize.width: 76
                        sourceSize.height: 76
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: coverImg.status !== Image.Ready
                        text: "♪"
                        color: root.accentColor
                        font.pointSize: 15
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: (root.hasPlayer && root.music.canRaise) ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (root.hasPlayer) root.music.raisePlayer()
                        }
                    }
                }

                // Track & Artist (clicking raises Custom Music Player)
                Item {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 96
                    Layout.preferredHeight: 38
                    Layout.alignment: Qt.AlignVCenter

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: root.hasTrack
                                ? root.music.track
                                : (root.hasPlayer ? root.music.identity : "Música")
                            color: root.textColor
                            font.family: root.uiFontFamily
                            font.pointSize: 10
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: {
                                if (!root.hasPlayer) return ""
                                if (root.music.artist.trim().length > 0) return root.music.artist
                                return root.music.isPlaying ? "Reproduciendo" : "En pausa"
                            }
                            color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.68)
                            font.family: root.uiFontFamily
                            font.pointSize: 8.5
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
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4

                    // Previous
                    Rectangle {
                        width: 26
                        height: 26
                        radius: 13
                        color: prevArea.containsMouse
                            ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.14)
                            : "transparent"
                        opacity: (root.hasPlayer && root.music.canGoPrevious) ? 0.92 : 0.32

                        Text {
                            anchors.centerIn: parent
                            text: "⏮"
                            color: root.textColor
                            font.pointSize: 9.5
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
                        width: 30
                        height: 30
                        radius: 15
                        color: playArea.containsMouse
                            ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.38)
                            : Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.22)
                        border.width: 1
                        border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.45)

                        Text {
                            anchors.centerIn: parent
                            text: (root.hasPlayer && root.music.isPlaying) ? "⏸" : "▶"
                            color: root.textColor
                            font.pointSize: 10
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
                        width: 26
                        height: 26
                        radius: 13
                        color: nextArea.containsMouse
                            ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.14)
                            : "transparent"
                        opacity: (root.hasPlayer && root.music.canGoNext) ? 0.92 : 0.32

                        Text {
                            anchors.centerIn: parent
                            text: "⏭"
                            color: root.textColor
                            font.pointSize: 9.5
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
        }

        Item {
            Layout.fillWidth: root.alignment !== "right"
            visible: root.alignment !== "right"
        }
    }
}
