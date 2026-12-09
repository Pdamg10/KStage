import QtQuick
import QtQuick.Window
import org.kde.layershell 1.0 as LayerShell

// Independent transparent Wayland/X11 floating window for full-screen free-roaming KStage pet!
// At rest / walking / bouncing: compact click-through window around the pet.
// While actively dragging (isLifted): temporarily expands to a stationary full-screen canvas
// so Wayland pointer coordinates are 100% absolute with ZERO compositor feedback loop or launch spikes.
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

    readonly property int padX: 52
    readonly property int padTop: 58
    readonly property int padBottom: 14
    readonly property int clampedPetSize: Math.max(48, Math.min(180, petSize))

    readonly property int availW: Math.max(320, Screen.desktopAvailableWidth > 0 ? Screen.desktopAvailableWidth : Screen.width)
    readonly property int availH: Math.max(240, Screen.desktopAvailableHeight > 0 ? Screen.desktopAvailableHeight : Screen.height)

    readonly property int compactW: clampedPetSize + padX * 2
    readonly property int compactH: clampedPetSize + padTop + padBottom
    // Full-screen stationary canvas ONLY while dragging or flying from a throw -> zero Wayland jitter
    readonly property bool isFullScreenCanvas: petStage.isLifted || petStage.isThrown

    width: isFullScreenCanvas ? availW : compactW
    height: isFullScreenCanvas ? availH : compactH
    color: "transparent"
    visible: true
    flags: Qt.FramelessWindowHint | Qt.Tool | Qt.WindowDoesNotAcceptFocus

    // Stationary (0,0) while dragging/thrown; while walking/hopping, keep Y pinned to floor so small hops never churn Wayland margins!
    readonly property int targetWinX: isFullScreenCanvas
        ? 0
        : Math.max(0, Math.min(Math.max(0, availW - compactW), Math.round(petStage.petX - padX)))
    readonly property int targetWinY: isFullScreenCanvas
        ? 0
        : Math.max(0, Math.min(Math.max(0, availH - compactH),
            Math.round((petStage.altitude <= padTop - 14 ? petStage.floorY : petStage.petY) - padTop)))

    // X11 fallback positioning (Wayland uses LayerShell.Window.margins below)
    x: targetWinX
    y: targetWinY

    LayerShell.Window.anchors: LayerShell.Window.AnchorTop | LayerShell.Window.AnchorLeft
    LayerShell.Window.layer: petWin.alwaysOnTop ? LayerShell.Window.LayerTop : LayerShell.Window.LayerBottom
    LayerShell.Window.exclusionZone: -1
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.scope: "kstage-free-pet"
    LayerShell.Window.margins.left: targetWinX
    LayerShell.Window.margins.top: targetWinY

    PetStage {
        id: petStage
        anchors.fill: parent
        freeMode: true
        worldWidth: petWin.availW
        worldHeight: petWin.availH
        windowOriginX: petWin.targetWinX
        windowOriginY: petWin.targetWinY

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
