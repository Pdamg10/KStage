import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: appearancePage

    property string cfg_backdropStyle
    property alias cfg_backdropOpacity: opacitySlider.value
    property alias cfg_cornerRadius: radiusSpin.value
    property alias cfg_textColor: textColorRow.colorText
    property alias cfg_dateColor: dateColorRow.colorText
    property alias cfg_greetingColor: greetingColorRow.colorText
    property alias cfg_healthTextColor: healthColorRow.colorText
    property alias cfg_musicTextColor: musicColorRow.colorText
    property alias cfg_accentColor: accentColorRow.colorText
    property alias cfg_useTextShadow: shadowCheck.checked
    property alias cfg_showQuickBar: quickBarCheck.checked
    property string cfg_clockPosition
    property string cfg_uiFontFamily

    property string activePickerTarget: "text"

    readonly property var backdropOptions: [
        { label: "Transparente (sin fondo)", value: "none" },
        { label: "Cristal suave (borde sutil)", value: "glass" },
        { label: "Tarjeta oscura", value: "tinted" }
    ]

    readonly property var positionOptions: [
        { label: "Arriba (escenario debajo)", value: "top" },
        { label: "Centro", value: "center" },
        { label: "Abajo (escenario encima)", value: "bottom" }
    ]

    // 14 curated palettes (light-on-dark + dark-ink-for-light-wallpapers)
    readonly property var colorPresets: [
        { name: "Lavanda", text: "#f8fafc", date: "#e9d5ff", greeting: "#c4b5fd", health: "#f1f5f9", music: "#f8fafc", accent: "#c4b5fd" },
        { name: "Cian Neón", text: "#f0f9ff", date: "#bae6fd", greeting: "#67e8f9", health: "#e0f2fe", music: "#f0f9ff", accent: "#67e8f9" },
        { name: "Rosa Sakura", text: "#fff1f2", date: "#fecdd3", greeting: "#fda4af", health: "#ffe4e6", music: "#fff1f2", accent: "#fda4af" },
        { name: "Ámbar Dorado", text: "#fffbeb", date: "#fde68a", greeting: "#fcd34d", health: "#fef3c7", music: "#fffbeb", accent: "#fcd34d" },
        { name: "Esmeralda", text: "#ecfdf5", date: "#a7f3d0", greeting: "#6ee7b7", health: "#d1fae5", music: "#ecfdf5", accent: "#6ee7b7" },
        { name: "Coral Sunset", text: "#fff7ed", date: "#fed7aa", greeting: "#fb923c", health: "#ffedd5", music: "#fff7ed", accent: "#fb923c" },
        { name: "Cyber Magenta", text: "#fdf4ff", date: "#f5d0fe", greeting: "#f0abfc", health: "#fae8ff", music: "#fdf4ff", accent: "#e879f9" },
        { name: "Azul Hielo", text: "#eff6ff", date: "#bfdbfe", greeting: "#93c5fd", health: "#dbeafe", music: "#eff6ff", accent: "#60a5fa" },
        { name: "Menta Pastel", text: "#f0fdfa", date: "#99f6e4", greeting: "#5eead4", health: "#ccfbf1", music: "#f0fdfa", accent: "#2dd4bf" },
        { name: "Rubí Carmesí", text: "#fef2f2", date: "#fecaca", greeting: "#fca5a5", health: "#fee2e2", music: "#fef2f2", accent: "#f87171" },
        { name: "Crema Vintage", text: "#fefce8", date: "#fde68a", greeting: "#f59e0b", health: "#fef9c3", music: "#fefce8", accent: "#f59e0b" },
        { name: "Blanco Puro", text: "#ffffff", date: "#e2e8f0", greeting: "#cbd5e1", health: "#f1f5f9", music: "#ffffff", accent: "#e2e8f0" },
        { name: "Obsidiana (fondos claros)", text: "#1e1b2e", date: "#4c1d95", greeting: "#7c3aed", health: "#312e81", music: "#1e1b2e", accent: "#7c3aed" },
        { name: "Tinta Carbón (fondos claros)", text: "#18181b", date: "#3f3f46", greeting: "#0284c7", health: "#27272a", music: "#18181b", accent: "#0284c7" }
    ]

    // Quick individual letter-color swatches (applies to whichever color field was last focused or clicked)
    readonly property var quickSwatches: [
        "#ffffff", "#f8fafc", "#fef3c7", "#fecdd3",
        "#e9d5ff", "#c4b5fd", "#a78bfa", "#f0abfc",
        "#fb7185", "#fb923c", "#fcd34d", "#6ee7b7",
        "#5eead4", "#67e8f9", "#60a5fa", "#1e1b2e"
    ]

    readonly property var curatedUiFonts: [
        { family: "Plus Jakarta Sans", tag: "UI moderna y nítida" },
        { family: "Outfit", tag: "Minimalista limpia" },
        { family: "Space Grotesk", tag: "Tech geométrica" },
        { family: "Quicksand", tag: "Suave y amigable" },
        { family: "Comfortaa", tag: "Redondeada" },
        { family: "JetBrainsMono Nerd Font", tag: "Monoespaciada (datos)" },
        { family: "CaskaydiaCove Nerd Font", tag: "Mono estilizada" },
        { family: "Fira Sans", tag: "Legible y neutra" },
        { family: "Cormorant Garamond", tag: "Editorial elegante" },
        { family: "Playfair Display", tag: "Serif clásica" },
        { family: "Cinzel", tag: "Fantasía / títulos" },
        { family: "Adwaita Sans", tag: "Sistema moderna" }
    ]

    property var uiFontOptions: []

    function buildUiFontOptions() {
        const installed = Qt.fontFamilies()
        const installedSet = {}
        for (let i = 0; i < installed.length; i++) {
            installedSet[installed[i]] = true
        }

        const list = [{ label: "Misma del reloj / sistema", value: "" }]
        const added = { "": true }

        for (let i = 0; i < curatedUiFonts.length; i++) {
            const item = curatedUiFonts[i]
            if (installedSet[item.family] && !added[item.family]) {
                list.push({ label: "★ " + item.family + " — " + item.tag, value: item.family })
                added[item.family] = true
            }
        }

        for (let i = 0; i < installed.length; i++) {
            const fam = installed[i]
            if (!added[fam] && !fam.endsWith(".pcf")) {
                list.push({ label: fam, value: fam })
                added[fam] = true
            }
        }
        uiFontOptions = list
    }

    function indexOfOption(options, value, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === value) {
                return i
            }
        }
        return fallbackIndex
    }

    function safePreviewColor(raw, fallback) {
        const s = (raw || "").trim()
        return /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(s) ? s : fallback
    }

    function colorToHex(c) {
        const r = Math.max(0, Math.min(255, Math.round(c.r * 255))).toString(16).padStart(2, "0")
        const g = Math.max(0, Math.min(255, Math.round(c.g * 255))).toString(16).padStart(2, "0")
        const b = Math.max(0, Math.min(255, Math.round(c.b * 255))).toString(16).padStart(2, "0")
        return "#" + r + g + b
    }

    function isDarkColor(hexStr) {
        const c = Qt.color(safePreviewColor(hexStr, "#f8fafc"))
        const lum = 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
        return lum < 0.42
    }

    function openColorPicker(targetKey, currentHex) {
        activePickerTarget = targetKey
        nativeColorDialog.selectedColor = Qt.color(safePreviewColor(currentHex, "#f8fafc"))
        nativeColorDialog.open()
    }

    function applyColorToTarget(targetKey, hexVal) {
        if (targetKey === "text") textColorRow.colorText = hexVal
        else if (targetKey === "date") dateColorRow.colorText = hexVal
        else if (targetKey === "greeting") greetingColorRow.colorText = hexVal
        else if (targetKey === "health") healthColorRow.colorText = hexVal
        else if (targetKey === "music") musicColorRow.colorText = hexVal
        else if (targetKey === "accent") accentColorRow.colorText = hexVal
    }

    readonly property color resolvedTextPreview: safePreviewColor(textColorRow.colorText, "#f8fafc")
    readonly property color resolvedAccentPreview: safePreviewColor(accentColorRow.colorText, "#c4b5fd")
    readonly property color resolvedDatePreview: safePreviewColor(dateColorRow.colorText, resolvedTextPreview.toString())
    readonly property color resolvedGreetingPreview: safePreviewColor(greetingColorRow.colorText, resolvedAccentPreview.toString())
    readonly property color resolvedHealthPreview: safePreviewColor(healthColorRow.colorText, resolvedTextPreview.toString())
    readonly property color resolvedMusicPreview: safePreviewColor(musicColorRow.colorText, resolvedTextPreview.toString())

    onCfg_backdropStyleChanged: backdropCombo.currentIndex = indexOfOption(backdropOptions, cfg_backdropStyle, 0)
    onCfg_clockPositionChanged: positionCombo.currentIndex = indexOfOption(positionOptions, cfg_clockPosition, 0)
    onCfg_uiFontFamilyChanged: uiFontCombo.currentIndex = indexOfOption(uiFontOptions, cfg_uiFontFamily, 0)

    Component.onCompleted: {
        buildUiFontOptions()
        backdropCombo.currentIndex = indexOfOption(backdropOptions, cfg_backdropStyle, 0)
        positionCombo.currentIndex = indexOfOption(positionOptions, cfg_clockPosition, 0)
        uiFontCombo.currentIndex = indexOfOption(uiFontOptions, cfg_uiFontFamily, 0)
    }

    ColorDialog {
        id: nativeColorDialog
        title: "Elegir color"
        onAccepted: {
            appearancePage.applyColorToTarget(
                appearancePage.activePickerTarget,
                appearancePage.colorToHex(selectedColor)
            )
        }
    }

    component ColorPickerRow: RowLayout {
        id: pickerRow
        property string targetKey: "text"
        property alias colorText: hexField.text
        property string fallbackHex: "#f8fafc"
        property string placeholder: "#f8fafc"
        property bool allowReset: true

        spacing: 6

        Rectangle {
            width: 24
            height: 24
            radius: 6
            color: appearancePage.safePreviewColor(pickerRow.colorText, pickerRow.fallbackHex)
            border.width: appearancePage.activePickerTarget === pickerRow.targetKey ? 2 : 1
            border.color: appearancePage.activePickerTarget === pickerRow.targetKey
                ? Kirigami.Theme.highlightColor
                : Kirigami.Theme.disabledTextColor

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: appearancePage.openColorPicker(
                    pickerRow.targetKey,
                    appearancePage.safePreviewColor(pickerRow.colorText, pickerRow.fallbackHex)
                )
            }
        }

        TextField {
            id: hexField
            placeholderText: pickerRow.placeholder
            Layout.preferredWidth: 112
            onActiveFocusChanged: {
                if (activeFocus) {
                    appearancePage.activePickerTarget = pickerRow.targetKey
                }
            }
        }

        Button {
            text: "Elegir"
            icon.name: "color-picker"
            onClicked: appearancePage.openColorPicker(
                pickerRow.targetKey,
                appearancePage.safePreviewColor(pickerRow.colorText, pickerRow.fallbackHex)
            )
        }

        ToolButton {
            visible: pickerRow.allowReset && pickerRow.colorText.trim().length > 0
            icon.name: "edit-clear"
            ToolTip.visible: hovered
            ToolTip.text: "Heredar color base"
            onClicked: pickerRow.colorText = ""
        }
    }

    Kirigami.FormLayout {
        ComboBox {
            id: backdropCombo
            Kirigami.FormData.label: "Fondo del widget:"
            textRole: "label"
            model: appearancePage.backdropOptions
            currentIndex: appearancePage.indexOfOption(appearancePage.backdropOptions, appearancePage.cfg_backdropStyle, 0)
            onActivated: function(index) {
                appearancePage.cfg_backdropStyle = appearancePage.backdropOptions[index].value
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Opacidad del fondo:"
            enabled: appearancePage.cfg_backdropStyle !== "none"

            Slider {
                id: opacitySlider
                from: 0.08
                to: 0.80
                stepSize: 0.02
                Layout.preferredWidth: 180
            }

            Label {
                text: Math.round(opacitySlider.value * 100) + "%"
                Layout.minimumWidth: 42
            }
        }

        SpinBox {
            id: radiusSpin
            Kirigami.FormData.label: "Redondeo de bordes:"
            from: 0
            to: 48
            enabled: appearancePage.cfg_backdropStyle !== "none"
        }

        ComboBox {
            id: positionCombo
            Kirigami.FormData.label: "Posición del reloj:"
            textRole: "label"
            model: appearancePage.positionOptions
            currentIndex: appearancePage.indexOfOption(appearancePage.positionOptions, appearancePage.cfg_clockPosition, 0)
            onActivated: function(index) {
                appearancePage.cfg_clockPosition = appearancePage.positionOptions[index].value
            }
        }

        CheckBox {
            id: quickBarCheck
            Kirigami.FormData.label: "Cambio rápido:"
            text: "Mostrar barra flotante al pasar el cursor (Reloj · Mascota · Media)"
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Tipografía General (Fecha, Salud, Música y Módulos)"
        }

        ComboBox {
            id: uiFontCombo
            Kirigami.FormData.label: "Fuente secundaria:"
            Layout.fillWidth: true
            textRole: "label"
            model: appearancePage.uiFontOptions
            currentIndex: appearancePage.indexOfOption(appearancePage.uiFontOptions, appearancePage.cfg_uiFontFamily, 0)
            onActivated: function(index) {
                appearancePage.cfg_uiFontFamily = appearancePage.uiFontOptions[index].value
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Colores de Todas las Letras y Temas"
        }

        // Live multi-element typography & color preview
        Rectangle {
            Kirigami.FormData.label: "Vista previa:"
            Layout.fillWidth: true
            implicitWidth: 340
            implicitHeight: previewCol.implicitHeight + 20
            radius: 12
            color: appearancePage.isDarkColor(appearancePage.resolvedTextPreview.toString())
                ? Qt.rgba(0.93, 0.94, 0.97, 0.94)
                : Qt.rgba(0.08, 0.09, 0.14, 0.90)
            border.width: 1
            border.color: Qt.rgba(
                appearancePage.resolvedAccentPreview.r,
                appearancePage.resolvedAccentPreview.g,
                appearancePage.resolvedAccentPreview.b,
                0.55
            )

            ColumnLayout {
                id: previewCol
                anchors.centerIn: parent
                spacing: 3

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 4

                    Text {
                        text: "10:42"
                        color: appearancePage.resolvedTextPreview
                        font.pointSize: 22
                        font.weight: Font.Light
                    }
                    Text {
                        text: "AM"
                        color: appearancePage.resolvedGreetingPreview
                        font.pointSize: 9
                        font.weight: Font.DemiBold
                        Layout.alignment: Qt.AlignBaseline
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Miércoles · 9 de diciembre"
                    color: appearancePage.resolvedDatePreview
                    font.family: appearancePage.cfg_uiFontFamily
                    font.pointSize: 10
                    font.weight: Font.Medium
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "✦ Saludo / subtítulo personalizado"
                    color: appearancePage.resolvedGreetingPreview
                    font.family: appearancePage.cfg_uiFontFamily
                    font.pointSize: 8.5
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "CPU 18% · RAM 42% · 51°C · BAT 88%"
                    color: appearancePage.resolvedHealthPreview
                    font.family: appearancePage.cfg_uiFontFamily
                    font.pointSize: 8.5
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "♪ Música activa · Burbujas de mascota"
                    color: appearancePage.resolvedMusicPreview
                    font.family: appearancePage.cfg_uiFontFamily
                    font.pointSize: 8.5
                }
            }
        }

        // 14 Full-Theme Curated Palettes
        Flow {
            Kirigami.FormData.label: "Paletas completas:"
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: appearancePage.colorPresets
                delegate: Button {
                    required property var modelData
                    implicitHeight: 28
                    onClicked: {
                        textColorRow.colorText = modelData.text
                        dateColorRow.colorText = modelData.date
                        greetingColorRow.colorText = modelData.greeting
                        healthColorRow.colorText = modelData.health
                        musicColorRow.colorText = modelData.music
                        accentColorRow.colorText = modelData.accent
                    }

                    contentItem: RowLayout {
                        spacing: 5
                        Rectangle {
                            width: 10
                            height: 10
                            radius: 5
                            color: modelData.text
                            border.width: 1
                            border.color: Qt.rgba(0, 0, 0, 0.35)
                        }
                        Rectangle {
                            width: 10
                            height: 10
                            radius: 5
                            color: modelData.accent
                            border.width: 1
                            border.color: Qt.rgba(0, 0, 0, 0.35)
                        }
                        Label {
                            text: modelData.name
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                        }
                    }
                }
            }
        }

        // 16 Quick Swatch Chips (applies to active selected row)
        ColumnLayout {
            Kirigami.FormData.label: "Muestras rápidas:"
            Layout.fillWidth: true
            spacing: 4

            Flow {
                Layout.fillWidth: true
                spacing: 5

                Repeater {
                    model: appearancePage.quickSwatches
                    delegate: Rectangle {
                        required property string modelData
                        width: 20
                        height: 20
                        radius: 6
                        color: modelData
                        border.width: swatchMouse.containsMouse ? 2 : 1
                        border.color: swatchMouse.containsMouse
                            ? Kirigami.Theme.highlightColor
                            : Qt.rgba(0.5, 0.5, 0.5, 0.45)

                        MouseArea {
                            id: swatchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: appearancePage.applyColorToTarget(appearancePage.activePickerTarget, modelData)
                        }
                    }
                }
            }

            Label {
                opacity: 0.68
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                text: "Haz clic en un campo de color abajo y luego toca cualquier muestra (o pulsa Elegir para el selector libre)."
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        ColorPickerRow {
            id: textColorRow
            Kirigami.FormData.label: "Hora (principal):"
            targetKey: "text"
            fallbackHex: "#f8fafc"
            placeholder: "#f8fafc"
            allowReset: false
        }

        ColorPickerRow {
            id: dateColorRow
            Kirigami.FormData.label: "Día y fecha:"
            targetKey: "date"
            fallbackHex: appearancePage.resolvedTextPreview.toString()
            placeholder: "Heredar principal"
        }

        ColorPickerRow {
            id: greetingColorRow
            Kirigami.FormData.label: "Saludo y AM/PM:"
            targetKey: "greeting"
            fallbackHex: appearancePage.resolvedAccentPreview.toString()
            placeholder: "Heredar acento"
        }

        ColorPickerRow {
            id: healthColorRow
            Kirigami.FormData.label: "Texto de Salud:"
            targetKey: "health"
            fallbackHex: appearancePage.resolvedTextPreview.toString()
            placeholder: "Heredar principal"
        }

        ColorPickerRow {
            id: musicColorRow
            Kirigami.FormData.label: "Música y burbujas:"
            targetKey: "music"
            fallbackHex: appearancePage.resolvedTextPreview.toString()
            placeholder: "Heredar principal"
        }

        ColorPickerRow {
            id: accentColorRow
            Kirigami.FormData.label: "Acento y notas:"
            targetKey: "accent"
            fallbackHex: "#c4b5fd"
            placeholder: "#c4b5fd"
            allowReset: false
        }

        CheckBox {
            id: shadowCheck
            Kirigami.FormData.label: "Legibilidad:"
            text: "Sombra sutil bajo el texto (bajo consumo GPU)"
        }
    }
}
