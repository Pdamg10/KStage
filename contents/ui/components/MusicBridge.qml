import QtQuick
import org.kde.plasma.private.mpris as Mpris

Item {
    id: bridge

    // "any" | "custom_priority" | "custom_only"
    property string playerMode: "any"
    // Optional preferred player filter (empty keeps backward compatibility with custom-music-player)
    property string preferredPlayer: ""
    // Only poll/advance track progress when the progress bar is actually enabled & visible (Idle = 0 CPU)
    property bool trackProgressEnabled: false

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
    readonly property bool canSeek: hasPlayer ? Boolean(activePlayer.canSeek) : false

    readonly property double length: hasPlayer && activePlayer.length > 0 ? Number(activePlayer.length) : 0
    readonly property double rawPosition: hasPlayer && activePlayer.position >= 0 ? Number(activePlayer.position) : 0
    readonly property double playbackRate: hasPlayer && activePlayer.rate > 0 ? Number(activePlayer.rate) : 1.0

    property double livePosition: 0
    property int syncTickCount: 0
    readonly property real progressRatio: length > 0 ? Math.max(0.0, Math.min(1.0, livePosition / length)) : 0.0

    function syncPositionFromPlayer() {
        if (hasPlayer && activePlayer.updatePosition) {
            activePlayer.updatePosition()
        }
        livePosition = rawPosition
    }

    onRawPositionChanged: livePosition = rawPosition
    onTrackChanged: {
        syncTickCount = 0
        syncPositionFromPlayer()
    }
    onPlaybackStatusChanged: syncPositionFromPlayer()
    onActivePlayerChanged: {
        syncTickCount = 0
        syncPositionFromPlayer()
    }
    onTrackProgressEnabledChanged: {
        if (trackProgressEnabled) {
            syncPositionFromPlayer()
        }
    }

    // Gentle 1s tick ONLY while progress bar is enabled AND track is actively playing (0% CPU at rest)
    Timer {
        id: progressTimer
        interval: 1000
        repeat: true
        running: bridge.trackProgressEnabled && bridge.hasPlayer && bridge.isPlaying && bridge.length > 0
        onTriggered: {
            bridge.livePosition = Math.min(bridge.length, bridge.livePosition + 1000000.0 * bridge.playbackRate)
            bridge.syncTickCount += 1
            if (bridge.syncTickCount >= 5) {
                bridge.syncTickCount = 0
                if (bridge.activePlayer && bridge.activePlayer.updatePosition) {
                    bridge.activePlayer.updatePosition()
                }
            }
        }
    }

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

    function seekToRatio(ratio) {
        if (!hasPlayer || !canSeek || length <= 0) return
        const clamped = Math.max(0.0, Math.min(1.0, ratio))
        const targetUs = Math.round(clamped * length)
        activePlayer.position = targetUs
        livePosition = targetUs
    }

    function adjustVolume(delta) {
        if (!hasPlayer || !activePlayer.changeVolume) return
        activePlayer.changeVolume(delta, true)
    }
}
