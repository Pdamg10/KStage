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
    property var playingFallbackContainer: null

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

            readonly property bool isPlaying: container !== null && container !== undefined
                && container.playbackStatus === Mpris.PlaybackStatus.Playing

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
            onIsPlayingChanged: bridge.reselectPlayer()
            Component.onCompleted: bridge.reselectPlayer()
            Component.onDestruction: bridge.reselectPlayer()
        }
    }

    function reselectPlayer() {
        let foundIdx = -1
        let foundContainer = null
        let firstPlaying = null

        for (let i = 0; i < playerTracker.count; i++) {
            const obj = playerTracker.objectAt(i)
            if (!obj) continue
            if (obj.isCustom) {
                // Prefer non-multiplexer individual entry if multiple rows match
                if (foundIdx === -1 || obj.index > 0) {
                    foundIdx = obj.index
                    foundContainer = obj.container
                }
            }
            if (obj.isPlaying && obj.container) {
                // Prefer non-multiplexer individual player row when scanning active playback
                if (!firstPlaying || obj.index > 0) {
                    firstPlaying = obj.container
                }
            }
        }

        customRowIndex = foundIdx
        customContainer = foundContainer
        playingFallbackContainer = firstPlaying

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

    // Active playing source for pet reactions (falls back to any actively playing player when preferred player is paused)
    readonly property var petActivePlayer: {
        if (playerMode === "custom_only") {
            return (customContainer && customContainer.playbackStatus === Mpris.PlaybackStatus.Playing)
                ? customContainer : null
        }
        if (activePlayer && activePlayer.playbackStatus === Mpris.PlaybackStatus.Playing) {
            return activePlayer
        }
        if (mprisModel.currentPlayer && mprisModel.currentPlayer.playbackStatus === Mpris.PlaybackStatus.Playing) {
            return mprisModel.currentPlayer
        }
        if (playingFallbackContainer && playingFallbackContainer.playbackStatus === Mpris.PlaybackStatus.Playing) {
            return playingFallbackContainer
        }
        return null
    }

    function classifyMediaKind(player) {
        if (!player) return "none"
        const de = String(player.desktopEntry || "").toLowerCase()
        const id = String(player.identity || "").toLowerCase()
        const icon = String(player.iconName || "").toLowerCase()
        const trackName = String(player.track || "").toLowerCase()
        const albumName = String(player.album || "").trim()
        const art = String(player.artUrl || "").toLowerCase()
        const mimes = player.supportedMimeTypes || []
        const isFullscreen = Boolean(player.fullscreen)

        // 1. Explicit video / audio file extensions in title
        if (/\.(mp4|mkv|webm|avi|mov|m4v|ogv|flv|wmv|ts|m2ts)(\s|$)/.test(trackName)) {
            return "video"
        }
        if (/\.(mp3|flac|ogg|opus|wav|m4a|aac|wma|alac)(\s|$)/.test(trackName)) {
            return "music"
        }

        // 2. Dedicated music players -> always music
        const musicApps = [
            "custom-music-player", "custom music player", "custom floating music",
            "spotify", "elisa", "rhythmbox", "strawberry", "clementine", "audacious",
            "amberol", "lollypop", "gapless", "g4music", "deadbeef", "cmus", "cantata",
            "quodlibet", "sayonara", "tidal", "youtube-music", "ytmdesktop", "pear-desktop",
            "feishin", "nuclear", "cider", "plexamp", "ncspot", "spotifyd", "harmonoid",
            "fooyin", "tauon", "musicbee", "amarok", "juk"
        ]
        for (let i = 0; i < musicApps.length; i++) {
            const k = musicApps[i]
            if (de.indexOf(k) !== -1 || id.indexOf(k) !== -1 || icon.indexOf(k) !== -1) {
                return "music"
            }
        }

        // 3. Dedicated video players -> video
        const videoApps = [
            "vlc", "mpv", "haruna", "celluloid", "smplayer", "totem", "dragonplayer",
            "dragon player", "kodi", "clapper", "showtime", "kaffeine", "parole",
            "mplayer", "bomi", "freetube", "vacuumtube", "stremio", "jellyfin", "plex",
            "hypnotix", "gnome-mpv", "kmplayer"
        ]
        for (let i = 0; i < videoApps.length; i++) {
            const k = videoApps[i]
            if (de.indexOf(k) !== -1 || id.indexOf(k) !== -1 || icon.indexOf(k) !== -1) {
                return "video"
            }
        }

        // 4. Web browsers (Firefox, Zen, Chromium, Chrome, Brave, Vivaldi, Edge, Opera, Plasma Browser Integration)
        const browsers = [
            "firefox", "zen", "chromium", "chrome", "brave", "vivaldi", "edge",
            "opera", "librewolf", "floorp", "waterfox", "thorium", "helium",
            "plasma-browser", "browser", "epiphany", "falkon", "qutebrowser", "arc"
        ]
        let isBrowser = false
        for (let i = 0; i < browsers.length; i++) {
            const b = browsers[i]
            if (de.indexOf(b) !== -1 || id.indexOf(b) !== -1 || icon.indexOf(b) !== -1) {
                isBrowser = true
                break
            }
        }

        if (isBrowser) {
            if (isFullscreen) return "video"

            // Web music services (Spotify Web, SoundCloud, Bandcamp, Deezer, Apple Music, YouTube Music)
            const musicSites = [
                "scdn.co", "sndcdn.com", "soundcloud", "bcbits.com", "bandcamp",
                "dzcdn.net", "deezer", "mzstatic.com", "googleusercontent.com", "ggpht.com",
                "spotify", "tidal"
            ]
            for (let i = 0; i < musicSites.length; i++) {
                if (art.indexOf(musicSites[i]) !== -1) return "music"
            }
            if (albumName.length > 0 && albumName.toLowerCase() !== "youtube") {
                return "music"
            }

            // Video platforms & default browser video playback (YouTube, Twitch, Netflix, Crunchyroll, anime, HTML5)
            return "video"
        }

        // 5. Fallback via player capabilities (fullscreen / supported MIME types)
        if (isFullscreen || Boolean(player.canSetFullscreen)) {
            return "video"
        }
        let hasVideoMime = false
        let hasAudioMime = false
        for (let i = 0; i < mimes.length; i++) {
            const m = String(mimes[i] || "").toLowerCase()
            if (m.indexOf("video/") === 0) hasVideoMime = true
            if (m.indexOf("audio/") === 0) hasAudioMime = true
        }
        if (hasVideoMime && !hasAudioMime) return "video"
        return "music"
    }

    // Reactive classification: depends directly on PlayerContainer notify signals (0 polling)
    readonly property string petMediaKind: {
        const p = petActivePlayer
        if (!p || p.playbackStatus !== Mpris.PlaybackStatus.Playing) return "none"
        // Touch notify properties so QML re-evaluates immediately on tab/track/fullscreen changes
        const _de = p.desktopEntry
        const _id = p.identity
        const _tr = p.track
        const _al = p.album
        const _ar = p.artUrl
        const _fs = p.fullscreen
        const _mi = p.supportedMimeTypes
        void(_de); void(_id); void(_tr); void(_al); void(_ar); void(_fs); void(_mi)
        return classifyMediaKind(p)
    }

    readonly property bool isMusicPlaying: petMediaKind === "music"
    readonly property bool isVideoPlaying: petMediaKind === "video"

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
