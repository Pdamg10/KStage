import QtQuick
import QtQuick.Window
import org.kde.layershell 1.0 as LayerShell

// Independent transparent Wayland/X11 floating window for full-screen free-roaming KStage pet!
// At rest / walking / hopping: compact click-through window anchored cleanly above the bottom panel.
// While actively dragging or flying from a throw: temporarily expands to a stationary full-screen canvas
// so Wayland pointer coordinates are 100% absolute with ZERO compositor feedback loop or 1-frame teleports.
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

    property string uiFontFamily: ""
    property color textColor: "#f8fafc"
    property color accentColor: "#c4b5fd"

    readonly property bool isWayland: Qt.platform.pluginName.indexOf("wayland") >= 0

    readonly property int padX: 64
    readonly property int padTop: 84
    readonly property int padBottom: 14
    readonly property int clampedPetSize: Math.max(48, Math.min(180, petSize))

    readonly property int availW: Math.max(320, Screen.desktopAvailableWidth > 0 ? Screen.desktopAvailableWidth : Screen.width)
    readonly property int availH: Math.max(240, Screen.desktopAvailableHeight > 0 ? Screen.desktopAvailableHeight : Screen.height)

    readonly property int compactW: clampedPetSize + padX * 2
    readonly property int compactH: clampedPetSize + padTop + padBottom

    // Request full-screen stationary canvas while dragging, flying from a throw, or briefly settling on the floor
    readonly property bool needsFullScreen: petStage.isLifted || petStage.isThrown
    property bool isFullScreenCanvas: false
    // Track the ACTUAL surface size so windowOriginX/Y stays synchronized during Wayland configure frames
    readonly property bool surfaceIsFullScreen: petWin.width >= (availW - 24) && petWin.height >= (availH - 24)

    readonly property int liveCompactOriginX: Math.max(0, Math.min(Math.max(0, availW - compactW), Math.round(petStage.petX) - padX))
    readonly property int compactOriginY: Math.max(0, availH - compactH)

    // Preserve pre-drag compact origin during the 1-frame async transition into fullscreen (eliminates grab flash)
    property int lockedCompactOriginX: 0
    readonly property int activeCompactOriginX: isFullScreenCanvas ? lockedCompactOriginX : liveCompactOriginX

    // Short post-landing grace delay so the settle animation finishes cleanly on the stationary surface
    // BEFORE shrinking the Wayland layer surface back to compact (eliminates landing resize-zoom artifact!)
    Timer {
        id: shrinkDelayTimer
        interval: 220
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
        value: petWin.isFullScreenCanvas ? 0 : petWin.liveCompactOriginX
        when: !petWin.isWayland
    }
    Binding {
        target: petWin
        property: "y"
        value: petWin.isFullScreenCanvas ? 0 : petWin.compactOriginY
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
    LayerShell.Window.margins.left: isFullScreenCanvas ? 0 : liveCompactOriginX
    LayerShell.Window.margins.bottom: 0

    Component.onDestruction: {
        petWin.visible = false
    }

    PetStage {
        id: petStage
        anchors.fill: parent
        freeMode: true
        surfaceIsFullScreen: petWin.surfaceIsFullScreen
        floorMargin: petWin.padBottom
        worldWidth: petWin.availW
        worldHeight: petWin.availH
        // Bind origin to ACTUAL surface state so pet NEVER teleports during Wayland resize frames
        windowOriginX: petWin.surfaceIsFullScreen ? 0 : petWin.activeCompactOriginX
        windowOriginY: petWin.surfaceIsFullScreen ? 0 : petWin.compactOriginY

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
        uiFontFamily: petWin.uiFontFamily
        textColor: petWin.textColor
        accentColor: petWin.accentColor
    }
}
