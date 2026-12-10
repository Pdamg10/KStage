import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: musicPage

    property string cfg_musicPlayerMode: "any"
    property alias cfg_musicPreferredPlayer: preferredPlayerField.text
    property string cfg_musicVisibility: "active"
    property string cfg_musicLayoutStyle: "card"
    property string cfg_musicSizePreset: "normal"
    property string cfg_musicPosition: "below_clock"
    property alias cfg_musicShowAlbumArt: albumArtCheck.checked
    property string cfg_musicArtShape: "rounded"
    property alias cfg_musicShowArtist: showArtistCheck.checked
    property alias cfg_musicShowAlbum: showAlbumCheck.checked
    property alias cfg_musicShowControls: showControlsCheck.checked
    property alias cfg_musicShowProgressBar: showProgressCheck.checked
    property alias cfg_musicShowPlayerBadge: showBadgeCheck.checked
    property alias cfg_musicWheelVolume: wheelVolumeCheck.checked
    property alias cfg_musicMaxWidth: maxWidthSpin.value
    property double cfg_musicBgOpacity: 0.56
    property alias cfg_musicCornerRadius: cornerRadiusSpin.value
    property alias cfg_musicCardColor: cardColorField.text
    property alias cfg_musicAccentColor: accentColorField.text

    property string activeColorTarget: "card"

    readonly property var playerModeOptions: [
        { label: "Automático (cualquier reproductor)", value: "any" },
        { label: "Priorizar reproductor favorito", value: "custom_priority" },
        { label: "Solo mi reproductor favorito", value: "custom_only" },
        { label: "Desactivado (0% MPRIS)", value: "off" }
    ]

    readonly property var visibilityOptions: [
        { label: "Con pista cargada (play o pausa)", value: "active" },
        { label: "Solo al reproducir (y hover en pausa)", value: "playing" },
        { label: "Siempre que el reproductor esté abierto", value: "always" }
    ]

    readonly property var layoutStyleOptions: [
        { label: "Tarjeta clásica (glass)", value: "card" },
        { label: "Píldora compacta (cápsula)", value: "pill" },
        { label: "Flotante sin fondo (transparente)", value: "transparent" },
        { label: "Vinilo giratorio (disco)", value: "vinyl" }
    ]

    readonly property var sizePresetOptions: [
        { label: "Compacto", value: "compact" },
        { label: "Normal", value: "normal" },
        { label: "Grande", value: "large" }
    ]

    readonly property var positionOptions: [
        { label: "Debajo del reloj y salud", value: "below_clock" },
        { label: "Encima del reloj", value: "above_clock" },
        { label: "Al fondo del widget", value: "bottom" }
    ]

    readonly property var artShapeOptions: [
        { label: "Redondeada", value: "rounded" },
        { label: "Circular", value: "circle" },
        { label: "Cuadrada", value: "square" }
    ]

    readonly property bool isMusicEnabled: cfg_musicPlayerMode !== "off"
    readonly property bool usesPreferredPlayer: cfg_musicPlayerMode === "custom_priority" || cfg_musicPlayerMode === "custom_only"

    function safeColor(raw, fallback) {
        const s = (raw || "").trim()
        return /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(s) ? s : fallback
    }

    function indexOfOption(options, val, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === val) return i
        }
        return fallbackIndex
    }

    function colorToHex(c) {
        const r = Math.max(0, Math.min(255, Math.round(c.r * 255))).toString(16).padStart(2, "0")
        const g = Math.max(0, Math.min(255, Math.round(c.g * 255))).toString(16).padStart(2, "0")
        const b = Math.max(0, Math.min(255, Math.round(c.b * 255))).toString(16).padStart(2, "0")
        return "#" + r + g + b
    }

    readonly property color previewCardColor: safeColor(cfg_musicCardColor, "#0f121f")
    readonly property color previewAccentColor: safeColor(cfg_musicAccentColor, "#c4b5fd")

    ColorDialog {
        id: musicColorDialog
        title: "Elegir color del reproductor"
        onAccepted: {
            const hex = musicPage.colorToHex(selectedColor)
            if (musicPage.activeColorTarget === "card") {
                cardColorField.text = hex
            } else {
                accentColorField.text = hex
            }
        }
    }

    Kirigami.FormLayout {
        wideMode: musicPage.width >= Kirigami.Units.gridUnit * 24

        ComboBox {
            id: playerModeCombo
            Kirigami.FormData.label: "Reproductor:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            textRole: "label"
            valueRole: "value"
            model: musicPage.playerModeOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) musicPage.cfg_musicPlayerMode = v
            }
            Binding on currentIndex {
                value: musicPage.indexOfOption(musicPage.playerModeOptions, musicPage.cfg_musicPlayerMode, 0)
            }
        }

        TextField {
            id: preferredPlayerField
            Kirigami.FormData.label: "Reproductor favorito:"
            visible: musicPage.usesPreferredPlayer
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            placeholderText: "Ej. spotify, elisa, vlc, firefox, custom-music-player"
        }

        ComboBox {
            id: visibilityCombo
            Kirigami.FormData.label: "Mostrar barra:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            enabled: musicPage.isMusicEnabled
            textRole: "label"
            valueRole: "value"
            model: musicPage.visibilityOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) musicPage.cfg_musicVisibility = v
            }
            Binding on currentIndex {
                value: musicPage.indexOfOption(musicPage.visibilityOptions, musicPage.cfg_musicVisibility, 0)
            }
        }

        // === LIVE PREVIEW ===
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Estilo y Diseño del Reproductor"
            visible: musicPage.isMusicEnabled
        }

        Rectangle {
            Kirigami.FormData.label: "Vista previa:"
            visible: musicPage.isMusicEnabled
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            implicitWidth: 300
            implicitHeight: previewCard.implicitHeight + 22
            radius: 12
            color: Qt.rgba(0.11, 0.13, 0.20, 0.72)

            Rectangle {
                id: previewCard
                anchors.centerIn: parent
                readonly property bool isPill: musicPage.cfg_musicLayoutStyle === "pill"
                readonly property bool isTransparent: musicPage.cfg_musicLayoutStyle === "transparent"
                readonly property bool isVinyl: musicPage.cfg_musicLayoutStyle === "vinyl"
                readonly property bool isCompact: musicPage.cfg_musicSizePreset === "compact"
                readonly property bool isLarge: musicPage.cfg_musicSizePreset === "large"
                readonly property int cardH: isCompact ? (isPill ? 40 : 44) : (isLarge ? (isPill ? 56 : 62) : (isPill ? 46 : 54))
                readonly property int coverS: isCompact ? 28 : (isLarge ? 42 : 36)

                width: Math.min(parent.width - 20, Math.max(210, Math.min(320, musicPage.cfg_musicMaxWidth)))
                implicitHeight: cardH
                height: cardH
                clip: true
                radius: isPill ? Math.round(cardH / 2) : Math.min(Math.round(cardH / 2), musicPage.cfg_musicCornerRadius)
                color: isTransparent
                    ? "transparent"
                    : Qt.rgba(musicPage.previewCardColor.r, musicPage.previewCardColor.g, musicPage.previewCardColor.b, musicPage.cfg_musicBgOpacity)
                border.width: isTransparent ? 0 : 1
                border.color: Qt.rgba(musicPage.previewAccentColor.r, musicPage.previewAccentColor.g, musicPage.previewAccentColor.b, 0.5)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    anchors.bottomMargin: showProgressCheck.checked ? 3 : 0
                    spacing: 8

                    Rectangle {
                        visible: albumArtCheck.checked
                        Layout.preferredWidth: previewCard.coverS
                        Layout.preferredHeight: previewCard.coverS
                        radius: (previewCard.isVinyl || musicPage.cfg_musicArtShape === "circle")
                            ? (previewCard.coverS / 2)
                            : (musicPage.cfg_musicArtShape === "square" ? 2 : 7)
                        color: Qt.rgba(musicPage.previewAccentColor.r, musicPage.previewAccentColor.g, musicPage.previewAccentColor.b, 0.28)
                        border.width: 1
                        border.color: musicPage.previewAccentColor

                        Text {
                            anchors.centerIn: parent
                            text: "♪"
                            color: "#f8fafc"
                            font.pointSize: previewCard.isCompact ? 11 : 13
                        }

                        Rectangle {
                            visible: previewCard.isVinyl
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            radius: 4
                            color: "#0f121f"
                            border.width: 1.5
                            border.color: musicPage.previewAccentColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        Text {
                            Layout.fillWidth: true
                            text: "Rosemary"
                            color: "#f8fafc"
                            font.pointSize: previewCard.isCompact ? 9 : (previewCard.isLarge ? 10.5 : 9.5)
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: showArtistCheck.checked || showBadgeCheck.checked
                            Layout.fillWidth: true
                            text: {
                                const parts = ["Deftones"]
                                if (showAlbumCheck.checked) parts.push("Koi No Yokan")
                                if (showBadgeCheck.checked) parts.push("Player")
                                return parts.join(" · ")
                            }
                            color: Qt.rgba(0.97, 0.98, 0.99, 0.70)
                            font.pointSize: previewCard.isCompact ? 7.5 : 8.2
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        visible: showControlsCheck.checked
                        spacing: 4

                        Text { text: "⏮"; color: "#f8fafc"; font.pointSize: 9 }
                        Rectangle {
                            width: previewCard.isCompact ? 24 : 28
                            height: width
                            radius: width / 2
                            color: Qt.rgba(musicPage.previewAccentColor.r, musicPage.previewAccentColor.g, musicPage.previewAccentColor.b, 0.28)
                            border.width: 1
                            border.color: musicPage.previewAccentColor
                            Text { anchors.centerIn: parent; text: "⏸"; color: "#f8fafc"; font.pointSize: 9 }
                        }
                        Text { text: "⏭"; color: "#f8fafc"; font.pointSize: 9 }
                    }
                }

                Rectangle {
                    visible: showProgressCheck.checked
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 3
                    color: Qt.rgba(1, 1, 1, 0.14)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * 0.62
                        color: musicPage.previewAccentColor
                    }
                }
            }
        }

        ComboBox {
            id: layoutStyleCombo
            Kirigami.FormData.label: "Estilo visual:"
            visible: musicPage.isMusicEnabled
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            textRole: "label"
            valueRole: "value"
            model: musicPage.layoutStyleOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) musicPage.cfg_musicLayoutStyle = v
            }
            Binding on currentIndex {
                value: musicPage.indexOfOption(musicPage.layoutStyleOptions, musicPage.cfg_musicLayoutStyle, 0)
            }
        }

        ComboBox {
            id: sizePresetCombo
            Kirigami.FormData.label: "Tamaño:"
            visible: musicPage.isMusicEnabled
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            textRole: "label"
            valueRole: "value"
            model: musicPage.sizePresetOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) musicPage.cfg_musicSizePreset = v
            }
            Binding on currentIndex {
                value: musicPage.indexOfOption(musicPage.sizePresetOptions, musicPage.cfg_musicSizePreset, 1)
            }
        }

        ComboBox {
            id: positionCombo
            Kirigami.FormData.label: "Ubicación:"
            visible: musicPage.isMusicEnabled
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            textRole: "label"
            valueRole: "value"
            model: musicPage.positionOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) musicPage.cfg_musicPosition = v
            }
            Binding on currentIndex {
                value: musicPage.indexOfOption(musicPage.positionOptions, musicPage.cfg_musicPosition, 0)
            }
        }

        ComboBox {
            id: artShapeCombo
            Kirigami.FormData.label: "Forma de carátula:"
            visible: musicPage.isMusicEnabled && albumArtCheck.checked && musicPage.cfg_musicLayoutStyle !== "vinyl"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            textRole: "label"
            valueRole: "value"
            model: musicPage.artShapeOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) musicPage.cfg_musicArtShape = v
            }
            Binding on currentIndex {
                value: musicPage.indexOfOption(musicPage.artShapeOptions, musicPage.cfg_musicArtShape, 0)
            }
        }

        SpinBox {
            id: maxWidthSpin
            Kirigami.FormData.label: "Ancho máximo (px):"
            visible: musicPage.isMusicEnabled
            from: 220
            to: 520
            stepSize: 10
            editable: true
        }

        RowLayout {
            Kirigami.FormData.label: "Opacidad del fondo:"
            visible: musicPage.isMusicEnabled && musicPage.cfg_musicLayoutStyle !== "transparent"

            Slider {
                id: bgOpacitySlider
                from: 0.0
                to: 0.90
                stepSize: 0.02
                value: musicPage.cfg_musicBgOpacity
                Layout.preferredWidth: 180
                onMoved: musicPage.cfg_musicBgOpacity = Math.round(value * 100) / 100
            }

            Label {
                text: Math.round(musicPage.cfg_musicBgOpacity * 100) + "%"
                Layout.minimumWidth: 42
            }
        }

        SpinBox {
            id: cornerRadiusSpin
            Kirigami.FormData.label: "Redondeo de tarjeta:"
            visible: musicPage.isMusicEnabled && musicPage.cfg_musicLayoutStyle !== "pill" && musicPage.cfg_musicLayoutStyle !== "transparent"
            from: 0
            to: 28
        }

        RowLayout {
            Kirigami.FormData.label: "Color de tarjeta:"
            visible: musicPage.isMusicEnabled && musicPage.cfg_musicLayoutStyle !== "transparent"
            spacing: 6

            Rectangle {
                width: 24
                height: 24
                radius: 6
                color: musicPage.previewCardColor
                border.width: 1
                border.color: Kirigami.Theme.disabledTextColor

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        musicPage.activeColorTarget = "card"
                        musicColorDialog.selectedColor = musicPage.previewCardColor
                        musicColorDialog.open()
                    }
                }
            }

            TextField {
                id: cardColorField
                Layout.preferredWidth: 112
                placeholderText: "#0f121f (def.)"
            }

            Button {
                text: "Elegir"
                icon.name: "color-picker"
                onClicked: {
                    musicPage.activeColorTarget = "card"
                    musicColorDialog.selectedColor = musicPage.previewCardColor
                    musicColorDialog.open()
                }
            }

            ToolButton {
                visible: cardColorField.text.trim().length > 0
                icon.name: "edit-clear"
                ToolTip.visible: hovered
                ToolTip.text: "Restaurar color predeterminado"
                onClicked: cardColorField.text = ""
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Color de acento:"
            visible: musicPage.isMusicEnabled
            spacing: 6

            Rectangle {
                width: 24
                height: 24
                radius: 6
                color: musicPage.previewAccentColor
                border.width: 1
                border.color: Kirigami.Theme.disabledTextColor

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        musicPage.activeColorTarget = "accent"
                        musicColorDialog.selectedColor = musicPage.previewAccentColor
                        musicColorDialog.open()
                    }
                }
            }

            TextField {
                id: accentColorField
                Layout.preferredWidth: 112
                placeholderText: "Heredar acento"
            }

            Button {
                text: "Elegir"
                icon.name: "color-picker"
                onClicked: {
                    musicPage.activeColorTarget = "accent"
                    musicColorDialog.selectedColor = musicPage.previewAccentColor
                    musicColorDialog.open()
                }
            }

            ToolButton {
                visible: accentColorField.text.trim().length > 0
                icon.name: "edit-clear"
                ToolTip.visible: hovered
                ToolTip.text: "Heredar acento del widget"
                onClicked: accentColorField.text = ""
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Elementos e Interacción"
            visible: musicPage.isMusicEnabled
        }

        CheckBox {
            id: albumArtCheck
            Kirigami.FormData.label: "Mostrar:"
            visible: musicPage.isMusicEnabled
            text: "Carátula del álbum (clic abre el reproductor)"
        }

        CheckBox {
            id: showArtistCheck
            visible: musicPage.isMusicEnabled
            text: "Nombre del artista / estado"
        }

        CheckBox {
            id: showAlbumCheck
            visible: musicPage.isMusicEnabled
            enabled: showArtistCheck.checked
            text: "Nombre del álbum junto al artista"
        }

        CheckBox {
            id: showBadgeCheck
            visible: musicPage.isMusicEnabled
            text: "Etiqueta del reproductor activo (Spotify, Firefox...)"
        }

        CheckBox {
            id: showControlsCheck
            visible: musicPage.isMusicEnabled
            text: "Botones de control (⏮ · ▶/⏸ · ⏭)"
        }

        CheckBox {
            id: showProgressCheck
            visible: musicPage.isMusicEnabled
            text: "Barra de progreso interactiva (clic para adelantar)"
        }

        CheckBox {
            id: wheelVolumeCheck
            Kirigami.FormData.label: "Rueda del mouse:"
            visible: musicPage.isMusicEnabled
            text: "Subir o bajar volumen girando la rueda sobre la barra"
        }

        Label {
            Layout.fillWidth: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 20
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: "Se conecta por MPRIS2 nativo de KDE por eventos (Spotify, navegador, Elisa, VLC y reproductores locales), con 0% consumo en reposo."
        }
    }
}
