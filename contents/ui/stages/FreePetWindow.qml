import QtQuick
import QtQuick.Window
import org.kde.layershell 1.0 as LayerShell

// Independent transparent Wayland/X11 floating window for full-screen free-roaming KStage pet!
// At rest / walking / hopping: interactive window is EXACTLY the pet's size (zero invisible margin blocking pages/windows!).
// Speech bubbles and floating musical notes render in a sibling 100% click-through overlay (Qt.WindowTransparentForInput).
// While actively dragging or flying from a throw: temporarily expands to a stationary full-screen canvas
// so Wayland pointer coordinates are 100% absolute with ZERO compositor feedback loop or flicker.
Window {
    id: petWin

    property string petName: "Kumo"
    property string avatarMode: "cat"
    property string customImagePath: ""
    property int petSize: 88
    property bool autoWander: true
    property bool reactToHealth: true
    property bool reactToMusic: true
    property bool showBubbles: true
    property bool alwaysOnTop: true

    property string healthMood: "calm"
    property int healthTempC: -1
    property bool musicPlaying: false
    property bool videoPlaying: false

    property string uiFontFamily: ""
    property color textColor: "#f8fafc"
    property color accentColor: "#c4b5fd"

    readonly property bool isWayland: Qt.platform.pluginName.indexOf("wayland") >= 0

    readonly property int clampedPetSize: Math.max(48, Math.min(180, petSize))

    readonly property int availW: Math.max(320, Screen.desktopAvailableWidth > 0 ? Screen.desktopAvailableWidth : Screen.width)
    readonly property int availH: Math.max(240, Screen.desktopAvailableHeight > 0 ? Screen.desktopAvailableHeight : Screen.height)

    // Exact pet-sized compact hitbox: ZERO extra invisible padding blocking clicks on underlying windows/pages!
    readonly property int compactW: clampedPetSize
    readonly property int compactH: clampedPetSize

    // Keep the stationary full-screen surface alive across drags, throws, mid-air catches, and rapid re-grabs
    // so consecutive throws NEVER trigger compact<->fullscreen Wayland resize flickers!
    readonly property bool needsFullScreen: petStage.isLifted
        || petStage.isThrown
        || (isFullScreenCanvas && (petStage.isGrabbed || petStage.isAirborne))
    property bool isFullScreenCanvas: false
    // Panel-safe full-screen surface check (never breaks regardless of KDE panel height or Wayland fractional scaling!)
    readonly property bool surfaceIsFullScreen: petWin.width > (compactW + 80) && petWin.height > (compactH + 80)

    readonly property int liveCompactOriginX: Math.max(0, Math.min(Math.max(0, availW - compactW), Math.round(petStage.petX)))
    readonly property int liveCompactOriginY: Math.max(0, Math.min(Math.max(0, availH - compactH), Math.round(petStage.petY)))
    readonly property int liveCompactMarginBottom: Math.max(0, Math.min(Math.max(0, availH - compactH), Math.round(petStage.altitude)))

    // Preserve pre-drag compact origin during the async transition into fullscreen (eliminates grab flash)
    property int lockedCompactOriginX: 0
    property int lockedCompactOriginY: 0
    property int lockedCompactMarginBottom: 0
    readonly property int activeCompactOriginX: isFullScreenCanvas ? lockedCompactOriginX : liveCompactOriginX
    readonly property int activeCompactOriginY: isFullScreenCanvas ? lockedCompactOriginY : liveCompactOriginY
    readonly property int activeCompactMarginBottom: isFullScreenCanvas ? lockedCompactMarginBottom : liveCompactMarginBottom

    // Post-landing grace delay so settle animations AND rapid consecutive throws stay on the exact same
    // stationary surface with ZERO Wayland resize flicker before shrinking back to exact pet hitbox
    Timer {
        id: shrinkDelayTimer
        interval: 700
        repeat: false
        onTriggered: {
            if (!petWin.needsFullScreen) {
                petWin.isFullScreenCanvas = false
            }
        }
    }

    onNeedsFullScreenChanged: {
        if (needsFullScreen) {
            shrinkDelayTimer.stop()
            if (!isFullScreenCanvas) {
                lockedCompactOriginX = liveCompactOriginX
                lockedCompactOriginY = liveCompactOriginY
                lockedCompactMarginBottom = liveCompactMarginBottom
                isFullScreenCanvas = true
            }
        } else if (isFullScreenCanvas) {
            shrinkDelayTimer.restart()
        }
    }

    width: isFullScreenCanvas ? availW : compactW
    height: isFullScreenCanvas ? availH : compactH
    color: "transparent"
    visible: petStage.initializedPos
    // On Wayland, omit Qt.Tool (which marks window.utility=true and triggers KWin/HyprKwin/AnimatedTiling resize-zoom effects!)
    flags: petWin.isWayland
        ? (Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus)
        : (Qt.FramelessWindowHint | Qt.Tool | Qt.WindowDoesNotAcceptFocus)

    // X11-only positioning (NEVER bind Window.x/y on Wayland so Qt doesn't fight LayerShell margins)
    Binding {
        target: petWin
        property: "x"
        value: petWin.isFullScreenCanvas ? 0 : petWin.activeCompactOriginX
        when: !petWin.isWayland
    }
    Binding {
        target: petWin
        property: "y"
        value: petWin.isFullScreenCanvas ? 0 : petWin.activeCompactOriginY
        when: !petWin.isWayland
    }

    // AnchorBottom + exclusionZone: 0 sits flush above bottom panels and respects top/side panels automatically!
    LayerShell.Window.anchors: LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft
    LayerShell.Window.layer: petWin.alwaysOnTop ? LayerShell.Window.LayerTop : LayerShell.Window.LayerBottom
    LayerShell.Window.exclusionZone: 0
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false
    // Use KWin-recognized non-managed scopes so KWin/AnimatedTiling/HyprKwin NEVER stretch-zoom the surface on resize!
    LayerShell.Window.scope: petWin.alwaysOnTop ? "on-screen-display" : "desktop"
    LayerShell.Window.margins.left: isFullScreenCanvas ? 0 : activeCompactOriginX
    LayerShell.Window.margins.bottom: isFullScreenCanvas ? 0 : activeCompactMarginBottom

    Component.onDestruction: {
        effectsWin.visible = false
        petWin.visible = false
    }

    PetStage {
        id: petStage
        anchors.fill: parent
        freeMode: true
        renderFloatingEffects: false
        surfaceIsFullScreen: petWin.surfaceIsFullScreen
        floorMargin: 0
        worldWidth: petWin.availW
        worldHeight: petWin.availH
        // Bind origin to ACTUAL surface state so pet NEVER teleports during Wayland resize frames
        windowOriginX: petWin.surfaceIsFullScreen ? 0 : petWin.activeCompactOriginX
        windowOriginY: petWin.surfaceIsFullScreen ? 0 : petWin.activeCompactOriginY

        petName: petWin.petName
        avatarMode: petWin.avatarMode
        customImagePath: petWin.customImagePath
        petSize: petWin.clampedPetSize
        autoWander: petWin.autoWander
        reactToHealth: petWin.reactToHealth
        reactToMusic: petWin.reactToMusic
        showBubbles: petWin.showBubbles
        healthMood: petWin.healthMood
        healthTempC: petWin.healthTempC
        musicPlaying: petWin.musicPlaying
        videoPlaying: petWin.videoPlaying
        uiFontFamily: petWin.uiFontFamily
        textColor: petWin.textColor
        accentColor: petWin.accentColor
    }

    // 100% Click-Through Floating Effects Overlay (word bubbles + floating music notes)
    // Uses Qt.WindowTransparentForInput so clicks ALWAYS pass straight through to underlying pages and windows!
    Window {
        id: effectsWin

        readonly property bool hasBubble: petWin.showBubbles && petStage.bubbleText.length > 0
        readonly property bool hasNotes: petStage.showMusicNotes
        readonly property int overlayW: Math.max(180, petWin.clampedPetSize + 88)
        readonly property int overlayH: 76

        readonly property int targetLeft: Math.max(0, Math.min(Math.max(0, petWin.availW - overlayW),
            Math.round(petStage.petX + (petWin.clampedPetSize - overlayW) / 2)))
        readonly property int targetBottom: Math.max(0, Math.min(Math.max(0, petWin.availH - overlayH),
            Math.round(petStage.altitude + petWin.clampedPetSize - 10)))
        readonly property real petCenterX: Math.max(24, Math.min(overlayW - 24,
            petStage.petX + petWin.clampedPetSize / 2 - targetLeft))

        width: overlayW
        height: overlayH
        color: "transparent"
        visible: petStage.initializedPos && !petWin.isFullScreenCanvas && !petWin.surfaceIsFullScreen && !petStage.isLifted && !petStage.isThrown && (hasBubble || overlayBubble.opacity > 0.01 || hasNotes)
        flags: petWin.isWayland
            ? (Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput)
            : (Qt.FramelessWindowHint | Qt.Tool | Qt.WindowDoesNotAcceptFocus | Qt.WindowTransparentForInput)

        Binding {
            target: effectsWin
            property: "x"
            value: effectsWin.targetLeft
            when: !petWin.isWayland
        }
        Binding {
            target: effectsWin
            property: "y"
            value: Math.max(0, petWin.availH - effectsWin.targetBottom - effectsWin.overlayH)
            when: !petWin.isWayland
        }

        LayerShell.Window.anchors: LayerShell.Window.AnchorBottom | LayerShell.Window.AnchorLeft
        LayerShell.Window.layer: petWin.alwaysOnTop ? LayerShell.Window.LayerTop : LayerShell.Window.LayerBottom
        LayerShell.Window.exclusionZone: 0
        LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
        LayerShell.Window.activateOnShow: false
        LayerShell.Window.scope: petWin.alwaysOnTop ? "on-screen-display" : "desktop"
        LayerShell.Window.margins.left: targetLeft
        LayerShell.Window.margins.bottom: targetBottom

        // Floating word bubble above pet (strictly click-through)
        Rectangle {
            id: overlayBubble
            visible: opacity > 0.01
            opacity: effectsWin.hasBubble ? 1.0 : 0.0
            implicitWidth: overlayBubbleLabel.implicitWidth + 16
            implicitHeight: overlayBubbleLabel.implicitHeight + 8
            radius: petStage.isPixelAvatar ? 3 : Math.round(implicitHeight / 2)
            x: Math.max(4, Math.min(effectsWin.width - width - 4, Math.round(effectsWin.petCenterX - width / 2)))
            y: Math.max(2, effectsWin.height - height - 14 + petStage.grooveOffsetY + petStage.walkBobY)
            z: 10
            color: Qt.rgba(0.06, 0.07, 0.13, petStage.isPixelAvatar ? 0.88 : 0.78)
            border.width: petStage.isPixelAvatar ? 2 : 1
            border.color: Qt.rgba(petWin.accentColor.r, petWin.accentColor.g, petWin.accentColor.b, petStage.isPixelAvatar ? 0.72 : 0.48)

            Behavior on opacity {
                NumberAnimation {
                    duration: 60
                    easing.type: Easing.OutQuad
                }
            }

            Text {
                id: overlayBubbleLabel
                anchors.centerIn: parent
                text: petStage.bubbleText
                color: petWin.textColor
                font.family: petStage.isPixelAvatar ? "monospace" : petWin.uiFontFamily
                font.pointSize: petStage.isPixelAvatar ? 8.5 : 9
                font.weight: Font.Bold
            }
        }

        // Floating musical notes rising above pet while listening to music (0 FPS when idle, 100% click-through)
        Repeater {
            id: overlayMusicNotes
            model: 4

            Text {
                id: noteItem
                required property int index

                readonly property var glyphs: ["♪", "♫", "♬", "♩"]
                readonly property real sideSign: (index % 2 === 0) ? 1 : -1

                property real progress: 0
                property real spawnOffsetX: sideSign * 22
                property real targetDriftX: sideSign * 14
                property real targetDriftY: -36
                property real swayAmp: sideSign * 6
                property real noteTilt: sideSign * 11
                property string noteGlyph: glyphs[index % glyphs.length]

                readonly property real easedRise: 1.0 - Math.pow(1.0 - progress, 2.4)
                readonly property real noteOpacity: {
                    if (!effectsWin.hasNotes || progress <= 0.001 || progress >= 0.999) return 0
                    if (progress < 0.22) return (progress / 0.22) * 0.94
                    if (progress < 0.56) return 0.94
                    return Math.max(0, ((1.0 - progress) / 0.44) * 0.94)
                }
                readonly property real noteScale: {
                    if (progress < 0.26) return 0.62 + (progress / 0.26) * 0.46
                    return 1.08 - ((progress - 0.26) / 0.74) * 0.26
                }

                visible: noteOpacity > 0.01
                text: noteGlyph
                color: (index % 2 === 0) ? petWin.accentColor : Qt.tint(petWin.textColor, Qt.rgba(petWin.accentColor.r, petWin.accentColor.g, petWin.accentColor.b, 0.45))
                font.pointSize: (index % 2 === 0) ? 12 : 10.5
                font.weight: Font.Bold
                opacity: noteOpacity
                scale: noteScale
                rotation: -noteTilt * 0.55 + noteTilt * 1.55 * progress
                z: 9

                x: Math.max(4, Math.min(effectsWin.width - width - 4,
                    effectsWin.petCenterX + spawnOffsetX
                    + targetDriftX * progress
                    + Math.sin(progress * Math.PI * 1.6) * swayAmp))
                y: Math.max(2, effectsWin.height - height - 8 + petStage.grooveOffsetY + petStage.walkBobY + targetDriftY * easedRise)

                SequentialAnimation {
                    id: overlayNoteAnim
                    running: effectsWin.hasNotes
                    loops: Animation.Infinite

                    PauseAnimation {
                        duration: noteItem.index * 680
                    }

                    ScriptAction {
                        script: {
                            const halfPet = petWin.clampedPetSize * 0.34
                            noteItem.spawnOffsetX = noteItem.sideSign * (halfPet * (0.45 + Math.random() * 0.65))
                            noteItem.targetDriftX = noteItem.sideSign * (10 + Math.random() * 14)
                            noteItem.targetDriftY = -(28 + Math.random() * 18)
                            noteItem.swayAmp = noteItem.sideSign * (4 + Math.random() * 5)
                            noteItem.noteTilt = noteItem.sideSign * (7 + Math.random() * 10)
                            noteItem.noteGlyph = noteItem.glyphs[Math.floor(Math.random() * noteItem.glyphs.length)]
                        }
                    }

                    NumberAnimation {
                        target: noteItem
                        property: "progress"
                        from: 0.0
                        to: 1.0
                        duration: 1600
                        easing.type: Easing.Linear
                    }

                    PropertyAction {
                        target: noteItem
                        property: "progress"
                        value: 0.0
                    }

                    PauseAnimation {
                        duration: (3 - noteItem.index) * 680
                    }

                    onRunningChanged: {
                        if (!running) {
                            noteItem.progress = 0.0
                        }
                    }
                }
            }
        }
    }
}
