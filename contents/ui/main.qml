import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import "components"

PlasmoidItem {
    id: root

    // Transparent desktop stage (no Plasma frame unless configured by the user)
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.icon: Plasmoid.file("icons", "kstage.svg") || "org.pham.widget"
    preferredRepresentation: fullRepresentation

    fullRepresentation: Item {
        id: desktopStage

        Layout.minimumWidth: Kirigami.Units.gridUnit * 12
        Layout.minimumHeight: Kirigami.Units.gridUnit * 8
        Layout.preferredWidth: Kirigami.Units.gridUnit * 24
        Layout.preferredHeight: Kirigami.Units.gridUnit * 22

        function safeColor(raw, fallback) {
            const s = (raw || "").trim()
            return /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(s) ? s : fallback
        }

        readonly property string backdropStyle: Plasmoid.configuration.backdropStyle || "none"
        readonly property real backdropOpacity: Plasmoid.configuration.backdropOpacity
        readonly property int cornerRadius: Plasmoid.configuration.cornerRadius
        readonly property color accentColor: safeColor(Plasmoid.configuration.accentColor, "#c4b5fd")
        readonly property color textColor: safeColor(Plasmoid.configuration.textColor, "#f8fafc")
        readonly property color dateColor: safeColor(Plasmoid.configuration.dateColor, textColor.toString())
        readonly property color greetingColor: safeColor(Plasmoid.configuration.greetingColor, accentColor.toString())
        readonly property color healthTextColor: safeColor(Plasmoid.configuration.healthTextColor, textColor.toString())
        readonly property color musicTextColor: safeColor(Plasmoid.configuration.musicTextColor, textColor.toString())
        readonly property bool showQuickBar: Plasmoid.configuration.showQuickBar
        readonly property string clockPosition: Plasmoid.configuration.clockPosition || "top"
        readonly property string uiFontFamily: Plasmoid.configuration.uiFontFamily || ""
        readonly property string stageMode: Plasmoid.configuration.stageMode || "none"
        readonly property bool petFreeRoam: Plasmoid.configuration.petFreeRoam
        readonly property string healthDisplayMode: Plasmoid.configuration.healthDisplayMode || "smart"
        readonly property string musicPlayerMode: Plasmoid.configuration.musicPlayerMode || "any"
        readonly property string musicPreferredPlayer: Plasmoid.configuration.musicPreferredPlayer || ""
        readonly property string musicPosition: Plasmoid.configuration.musicPosition || "below_clock"
        readonly property color musicCardColor: safeColor(Plasmoid.configuration.musicCardColor, "#0f121f")
        readonly property color musicAccentColor: safeColor(Plasmoid.configuration.musicAccentColor, accentColor.toString())

        readonly property url resolvedStageSource: {
            if (stageMode === "pet" && !petFreeRoam) return Qt.resolvedUrl("stages/PetStage.qml")
            if (stageMode === "media") return Qt.resolvedUrl("stages/MediaStage.qml")
            return ""
        }

        // Passive hover tracker (never steals clicks from interactive stages)
        HoverHandler {
            id: stageHover
        }

        // Phase 2: Quiet native laptop telemetry (KSysGuard + KDE BatteryControlModel)
        HealthEngine {
            id: healthEngine
            monitoringEnabled: desktopStage.healthDisplayMode !== "off"
            pollIntervalMs: Math.max(3, Plasmoid.configuration.healthPollSeconds) * 1000
            tempAlertThreshold: Plasmoid.configuration.tempAlertThreshold
            cpuAlertThreshold: Plasmoid.configuration.cpuAlertThreshold
            ramAlertThreshold: Plasmoid.configuration.ramAlertThreshold
            batteryAlertThreshold: Plasmoid.configuration.batteryAlertThreshold
        }

        // Phase 3: Lazy MPRIS2 bridge (0 D-Bus overhead when musicPlayerMode === "off")
        Loader {
            id: musicBridgeLoader
            active: desktopStage.musicPlayerMode !== "off"
            sourceComponent: MusicBridge {
                playerMode: desktopStage.musicPlayerMode
                preferredPlayer: desktopStage.musicPreferredPlayer
                trackProgressEnabled: Plasmoid.configuration.musicShowProgressBar
                    && (musicBarAbove.shouldShow || musicBarBelow.shouldShow || musicBarBottom.shouldShow)
            }
        }

        // Optional clean backdrop card (zero cost when backdropStyle === "none")
        Rectangle {
            id: backdropCard
            anchors.fill: parent
            visible: desktopStage.backdropStyle !== "none"
            radius: desktopStage.cornerRadius
            color: {
                if (desktopStage.backdropStyle === "glass") {
                    return Qt.rgba(0.08, 0.09, 0.14, desktopStage.backdropOpacity)
                }
                return Qt.rgba(0.04, 0.05, 0.08, Math.min(0.85, desktopStage.backdropOpacity + 0.14))
            }
            border.width: desktopStage.backdropStyle === "glass" ? 1 : 0
            border.color: Qt.rgba(
                desktopStage.accentColor.r,
                desktopStage.accentColor.g,
                desktopStage.accentColor.b,
                0.28
            )
        }

        function bindStageItem(loaderItem) {
            if (!loaderItem) return
            if (desktopStage.stageMode === "pet") {
                loaderItem.petName = Qt.binding(() => Plasmoid.configuration.petName || "Kumo")
                loaderItem.avatarMode = Qt.binding(() => Plasmoid.configuration.petAvatarMode || "kumo")
                loaderItem.customImagePath = Qt.binding(() => Plasmoid.configuration.petCustomImage || "")
                loaderItem.petSize = Qt.binding(() => Plasmoid.configuration.petSize)
                loaderItem.autoWander = Qt.binding(() => Plasmoid.configuration.petAutoWander)
                loaderItem.reactToHealth = Qt.binding(() => Plasmoid.configuration.petReactToHealth)
                loaderItem.reactToMusic = Qt.binding(() => Plasmoid.configuration.petReactToMusic)
                loaderItem.showBubbles = Qt.binding(() => Plasmoid.configuration.petShowBubbles)
                loaderItem.healthMood = Qt.binding(() => healthEngine.moodState)
                loaderItem.healthTempC = Qt.binding(() => healthEngine.cpuTempC)
                loaderItem.musicPlaying = Qt.binding(() => Boolean(musicBridgeLoader.item && musicBridgeLoader.item.isMusicPlaying))
                loaderItem.videoPlaying = Qt.binding(() => Boolean(musicBridgeLoader.item && musicBridgeLoader.item.isVideoPlaying))
                loaderItem.uiFontFamily = Qt.binding(() => desktopStage.uiFontFamily)
                loaderItem.textColor = Qt.binding(() => desktopStage.musicTextColor)
                loaderItem.accentColor = Qt.binding(() => desktopStage.accentColor)
                if (loaderItem.hasOwnProperty("alwaysOnTop")) {
                    loaderItem.alwaysOnTop = Qt.binding(() => Plasmoid.configuration.petAlwaysOnTop)
                }
            } else if (desktopStage.stageMode === "media") {
                loaderItem.sourceType = Qt.binding(() => Plasmoid.configuration.mediaSourceType || "file")
                loaderItem.filePath = Qt.binding(() => Plasmoid.configuration.mediaFilePath || "")
                loaderItem.folderPath = Qt.binding(() => Plasmoid.configuration.mediaFolderPath || "")
                loaderItem.fitMode = Qt.binding(() => Plasmoid.configuration.mediaFitMode || "contain")
                loaderItem.cornerRadius = Qt.binding(() => Plasmoid.configuration.mediaCornerRadius)
                loaderItem.mediaOpacity = Qt.binding(() => Plasmoid.configuration.mediaOpacity)
                loaderItem.muted = Qt.binding(() => Plasmoid.configuration.mediaMuted)
                loaderItem.volume = Qt.binding(() => Plasmoid.configuration.mediaVolume)
                loaderItem.pauseOnBattery = Qt.binding(() => Plasmoid.configuration.mediaPauseOnBattery)
                loaderItem.onBattery = Qt.binding(() => healthEngine.hasBattery && !healthEngine.isCharging)
                loaderItem.uiFontFamily = Qt.binding(() => desktopStage.uiFontFamily)
                loaderItem.textColor = Qt.binding(() => desktopStage.musicTextColor)
                loaderItem.accentColor = Qt.binding(() => desktopStage.accentColor)
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: desktopStage.backdropStyle === "none" ? 12 : 20
            spacing: 10

            // Top spacer when clock is centered or placed at bottom without active stage
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: desktopStage.clockPosition !== "top"
                visible: desktopStage.clockPosition !== "top" && !topStageLoader.visible
            }

            // Lazy Stage slot above clock when clockPosition === "bottom"
            Loader {
                id: topStageLoader
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: active ? 96 : 0
                active: desktopStage.clockPosition === "bottom" && desktopStage.resolvedStageSource.toString().length > 0
                visible: active
                source: active ? desktopStage.resolvedStageSource : ""
                onLoaded: desktopStage.bindStageItem(item)
            }

            // Music Bar slot: above clock
            MusicBar {
                id: musicBarAbove
                visible: desktopStage.musicPosition === "above_clock"
                Layout.fillWidth: true
                music: visible ? musicBridgeLoader.item : null
                hovered: stageHover.hovered
                visibilityMode: Plasmoid.configuration.musicVisibility || "active"
                layoutStyle: Plasmoid.configuration.musicLayoutStyle || "card"
                sizePreset: Plasmoid.configuration.musicSizePreset || "normal"
                artShape: Plasmoid.configuration.musicArtShape || "rounded"
                showAlbumArt: Plasmoid.configuration.musicShowAlbumArt
                showArtist: Plasmoid.configuration.musicShowArtist
                showAlbum: Plasmoid.configuration.musicShowAlbum
                showControls: Plasmoid.configuration.musicShowControls
                showProgressBar: Plasmoid.configuration.musicShowProgressBar
                showPlayerBadge: Plasmoid.configuration.musicShowPlayerBadge
                wheelVolume: Plasmoid.configuration.musicWheelVolume
                maxWidth: Plasmoid.configuration.musicMaxWidth
                bgOpacity: Plasmoid.configuration.musicBgOpacity
                cornerRadius: Plasmoid.configuration.musicCornerRadius
                cardColor: desktopStage.musicCardColor
                uiFontFamily: desktopStage.uiFontFamily
                textColor: desktopStage.musicTextColor
                accentColor: desktopStage.musicAccentColor
                alignment: Plasmoid.configuration.clockAlignment
            }

            // Phase 1: Core Clock, Day & Date
            CoreClock {
                id: coreClock
                Layout.fillWidth: true
                showClock: Plasmoid.configuration.showClock
                use24Hour: Plasmoid.configuration.use24Hour
                showSeconds: Plasmoid.configuration.showSeconds
                showWeekday: Plasmoid.configuration.showWeekday
                showDate: Plasmoid.configuration.showDate
                dateFormat: Plasmoid.configuration.dateFormat
                clockAlignment: Plasmoid.configuration.clockAlignment
                fontFamily: Plasmoid.configuration.clockFontFamily
                uiFontFamily: desktopStage.uiFontFamily
                clockFontSize: Plasmoid.configuration.clockFontSize
                dateFontSize: Plasmoid.configuration.dateFontSize
                fontWeightName: Plasmoid.configuration.fontWeight
                textColor: desktopStage.textColor
                dateColor: desktopStage.dateColor
                greetingColor: desktopStage.greetingColor
                accentColor: desktopStage.accentColor
                useTextShadow: Plasmoid.configuration.useTextShadow
                greetingText: Plasmoid.configuration.greetingText
            }

            // Phase 2: Unobtrusive Laptop Health Pill (hidden at rest in smart/hover mode)
            HealthStrip {
                id: healthStrip
                Layout.fillWidth: true
                health: healthEngine
                hovered: stageHover.hovered
                displayMode: desktopStage.healthDisplayMode
                peekIntervalMinutes: Plasmoid.configuration.healthPeekMinutes
                peekDurationSeconds: Plasmoid.configuration.healthPeekSeconds
                showCpu: Plasmoid.configuration.showCpu
                showRam: Plasmoid.configuration.showRam
                showTemp: Plasmoid.configuration.showTemp
                showBattery: Plasmoid.configuration.showBattery
                uiFontFamily: desktopStage.uiFontFamily
                textColor: desktopStage.healthTextColor
                accentColor: desktopStage.accentColor
                alignment: Plasmoid.configuration.clockAlignment
            }

            // Music Bar slot: below clock (default)
            MusicBar {
                id: musicBarBelow
                visible: desktopStage.musicPosition !== "above_clock" && desktopStage.musicPosition !== "bottom"
                Layout.fillWidth: true
                music: visible ? musicBridgeLoader.item : null
                hovered: stageHover.hovered
                visibilityMode: Plasmoid.configuration.musicVisibility || "active"
                layoutStyle: Plasmoid.configuration.musicLayoutStyle || "card"
                sizePreset: Plasmoid.configuration.musicSizePreset || "normal"
                artShape: Plasmoid.configuration.musicArtShape || "rounded"
                showAlbumArt: Plasmoid.configuration.musicShowAlbumArt
                showArtist: Plasmoid.configuration.musicShowArtist
                showAlbum: Plasmoid.configuration.musicShowAlbum
                showControls: Plasmoid.configuration.musicShowControls
                showProgressBar: Plasmoid.configuration.musicShowProgressBar
                showPlayerBadge: Plasmoid.configuration.musicShowPlayerBadge
                wheelVolume: Plasmoid.configuration.musicWheelVolume
                maxWidth: Plasmoid.configuration.musicMaxWidth
                bgOpacity: Plasmoid.configuration.musicBgOpacity
                cornerRadius: Plasmoid.configuration.musicCornerRadius
                cardColor: desktopStage.musicCardColor
                uiFontFamily: desktopStage.uiFontFamily
                textColor: desktopStage.musicTextColor
                accentColor: desktopStage.musicAccentColor
                alignment: Plasmoid.configuration.clockAlignment
            }

            // Lazy Stage slot below clock (Media / Pet)
            // Completely unloaded (0 MB) whenever stageMode === "none"
            Loader {
                id: stageSlot
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: active ? 96 : 0
                active: desktopStage.clockPosition !== "bottom" && desktopStage.resolvedStageSource.toString().length > 0
                visible: active
                source: active ? desktopStage.resolvedStageSource : ""
                onLoaded: desktopStage.bindStageItem(item)
            }

            // Music Bar slot: bottom of widget
            MusicBar {
                id: musicBarBottom
                visible: desktopStage.musicPosition === "bottom"
                Layout.fillWidth: true
                music: visible ? musicBridgeLoader.item : null
                hovered: stageHover.hovered
                visibilityMode: Plasmoid.configuration.musicVisibility || "active"
                layoutStyle: Plasmoid.configuration.musicLayoutStyle || "card"
                sizePreset: Plasmoid.configuration.musicSizePreset || "normal"
                artShape: Plasmoid.configuration.musicArtShape || "rounded"
                showAlbumArt: Plasmoid.configuration.musicShowAlbumArt
                showArtist: Plasmoid.configuration.musicShowArtist
                showAlbum: Plasmoid.configuration.musicShowAlbum
                showControls: Plasmoid.configuration.musicShowControls
                showProgressBar: Plasmoid.configuration.musicShowProgressBar
                showPlayerBadge: Plasmoid.configuration.musicShowPlayerBadge
                wheelVolume: Plasmoid.configuration.musicWheelVolume
                maxWidth: Plasmoid.configuration.musicMaxWidth
                bgOpacity: Plasmoid.configuration.musicBgOpacity
                cornerRadius: Plasmoid.configuration.musicCornerRadius
                cardColor: desktopStage.musicCardColor
                uiFontFamily: desktopStage.uiFontFamily
                textColor: desktopStage.musicTextColor
                accentColor: desktopStage.musicAccentColor
                alignment: Plasmoid.configuration.clockAlignment
            }

            // Bottom spacer when clock is top or centered and no stage is active
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: desktopStage.clockPosition !== "bottom"
                visible: desktopStage.clockPosition !== "bottom" && !stageSlot.visible
            }
        }

        // Independent full-screen free-roaming pet overlay window (0 MB when disabled or in another mode)
        Loader {
            id: freePetLoader
            active: desktopStage.stageMode === "pet" && desktopStage.petFreeRoam
            source: active ? Qt.resolvedUrl("stages/FreePetWindow.qml") : ""
            onLoaded: desktopStage.bindStageItem(item)
        }

        // Phase 6: Discreet hover quick-switcher dock (0 layout shift, 1-click lazy stage swap)
        StageQuickBar {
            id: stageQuickBar
            anchors.top: parent.top
            anchors.topMargin: desktopStage.backdropStyle === "none" ? 4 : 8
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 16
            z: 20
            barEnabled: desktopStage.showQuickBar
            hovered: stageHover.hovered
            activeMode: desktopStage.stageMode
            uiFontFamily: desktopStage.uiFontFamily
            textColor: desktopStage.musicTextColor
            accentColor: desktopStage.accentColor
            onModeSelected: function(nextMode) {
                Plasmoid.configuration.stageMode = nextMode
            }
        }
    }
}
