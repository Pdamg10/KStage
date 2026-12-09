import QtQuick
import org.kde.plasma.private.mpris as Mpris

Item {
    id: bridge

    // "any" | "custom_priority" | "custom_only"
    property string playerMode: "any"
    // Optional preferred player filter (empty keeps backward compatibility with custom-music-player)
    property string preferredPlayer: ""

    property int customRowIndex: -1
    property var customContainer: null

    Mpris.Mpris2Model {
        id: mprisModel
        onRowsInserted: bridge.reselectPlayer()
        onRowsRemoved: bridge.reselectPlayer()
        onModelReset: bridge.reselectPlayer()
        onDataChanged: bridge.reselectPlayer()
    }

    // Track individual player rows without polling
    Instantiator {
        id: playerTracker
        model: mprisModel
        delegate: QtObject {
            required property int index
            required property string identity
            required property string desktopEntry
            required property var container

            readonly property bool isCustom: {
                const de = (desktopEntry || "").toLowerCase()
                const id = (identity || "").toLowerCase()
                const pref = (bridge.preferredPlayer || "").trim().toLowerCase()
                if (pref.length > 0) {
                    return de.indexOf(pref) !== -1 || id.indexOf(pref) !== -1
                }
                return de === "custom-music-player"
                    || id.indexOf("custom music player") !== -1
                    || id.indexOf("custom floating music") !== -1
            }

            onIsCustomChanged: bridge.reselectPlayer()
            Component.onCompleted: bridge.reselectPlayer()
            Component.onDestruction: bridge.reselectPlayer()
        }
    }

    function reselectPlayer() {
        let foundIdx = -1
        let foundContainer = null

        for (let i = 0; i < playerTracker.count; i++) {
            const obj = playerTracker.objectAt(i)
            if (obj && obj.isCustom) {
                // Prefer non-multiplexer individual entry if multiple rows match
                if (foundIdx === -1 || obj.index > 0) {
                    foundIdx = obj.index
                    foundContainer = obj.container
                }
            }
        }

        customRowIndex = foundIdx
        customContainer = foundContainer

        if (playerMode === "custom_priority") {
            if (foundIdx >= 0) {
                if (mprisModel.currentIndex !== foundIdx) {
                    mprisModel.currentIndex = foundIdx
                }
            } else if (mprisModel.currentIndex !== 0) {
                mprisModel.currentIndex = 0
            }
        } else if (playerMode === "any") {
            if (mprisModel.currentIndex !== 0) {
                mprisModel.currentIndex = 0
            }
        }
    }

    onPlayerModeChanged: reselectPlayer()
    onPreferredPlayerChanged: reselectPlayer()

    readonly property var activePlayer: {
        if (playerMode === "custom_only") {
            return customContainer
        }
        if (playerMode === "custom_priority" && customContainer) {
            return customContainer
        }
        return mprisModel.currentPlayer
    }

    readonly property bool hasPlayer: activePlayer !== null && activePlayer !== undefined
    readonly property bool isCustomPlayer: {
        if (!hasPlayer) return false
        const de = (activePlayer.desktopEntry || "").toLowerCase()
        const id = (activePlayer.identity || "").toLowerCase()
        return de === "custom-music-player" || id.indexOf("custom music player") !== -1
    }

    readonly property int playbackStatus: hasPlayer ? activePlayer.playbackStatus : Mpris.PlaybackStatus.Stopped
    readonly property bool isPlaying: playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool isPaused: playbackStatus === Mpris.PlaybackStatus.Paused
    readonly property bool isStopped: !isPlaying && !isPaused

    readonly property string track: hasPlayer && activePlayer.track ? activePlayer.track : ""
    readonly property string artist: hasPlayer && activePlayer.artist ? activePlayer.artist : ""
    readonly property string album: hasPlayer && activePlayer.album ? activePlayer.album : ""
    readonly property string artUrl: hasPlayer && activePlayer.artUrl ? String(activePlayer.artUrl) : ""
    readonly property string identity: hasPlayer && activePlayer.identity ? activePlayer.identity : ""

    readonly property bool canPlay: hasPlayer ? Boolean(activePlayer.canPlay) : false
    readonly property bool canPause: hasPlayer ? Boolean(activePlayer.canPause) : false
    readonly property bool canGoNext: hasPlayer ? Boolean(activePlayer.canGoNext) : false
    readonly property bool canGoPrevious: hasPlayer ? Boolean(activePlayer.canGoPrevious) : false
    readonly property bool canRaise: hasPlayer ? Boolean(activePlayer.canRaise) : false

    function togglePlayPause() {
        if (!hasPlayer) return
        if (isPlaying && canPause) {
            activePlayer.PlayPause()
        } else if (canPlay || canPause) {
            activePlayer.PlayPause()
        }
    }

    function nextTrack() {
        if (hasPlayer && canGoNext) {
            activePlayer.Next()
        }
    }

    function previousTrack() {
        if (hasPlayer && canGoPrevious) {
            activePlayer.Previous()
        }
    }

    function raisePlayer() {
        if (hasPlayer && canRaise) {
            activePlayer.Raise()
        }
    }
}
