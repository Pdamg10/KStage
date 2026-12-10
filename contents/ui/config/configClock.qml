import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: clockPage

    property alias cfg_showClock: showClockCheck.checked
    property alias cfg_use24Hour: use24HourCheck.checked
    property alias cfg_showSeconds: showSecondsCheck.checked
    property alias cfg_showWeekday: showWeekdayCheck.checked
    property alias cfg_showDate: showDateCheck.checked
    property string cfg_dateFormat: "d 'de' MMMM"
    property string cfg_clockAlignment: "center"
    property string cfg_clockFontFamily: ""
    property alias cfg_clockFontSize: clockSizeSpin.value
    property alias cfg_dateFontSize: dateSizeSpin.value
    property string cfg_fontWeight: "light"
    property alias cfg_greetingText: greetingField.text

    readonly property var datePresets: [
        { label: "9 de diciembre", value: "d 'de' MMMM" },
        { label: "9 de diciembre de 2026", value: "d 'de' MMMM 'de' yyyy" },
        { label: "9 dic 2026", value: "d MMM yyyy" },
        { label: "09/12/2026", value: "dd/MM/yyyy" },
        { label: "2026-12-09", value: "yyyy-MM-dd" }
    ]

    readonly property var alignmentOptions: [
        { label: "Izquierda", value: "left" },
        { label: "Centro", value: "center" },
        { label: "Derecha", value: "right" }
    ]

    readonly property var weightOptions: [
        { label: "Ligera (Light)", value: "light" },
        { label: "Normal", value: "normal" },
        { label: "Semi-negrita", value: "demibold" },
        { label: "Negrita (Bold)", value: "bold" }
    ]

    readonly property var curatedClockFonts: [
        { family: "Outfit", tag: "Minimalista" },
        { family: "Space Grotesk", tag: "Geométrica" },
        { family: "Syne", tag: "Editorial" },
        { family: "Plus Jakarta Sans", tag: "UI limpia" },
        { family: "Cinzel", tag: "Fantasía" },
        { family: "Cormorant Garamond", tag: "Serif fina" },
        { family: "Playfair Display", tag: "Serif clásica" },
        { family: "Quicksand", tag: "Redondeada" },
        { family: "Comfortaa", tag: "Suave" },
        { family: "UnifrakturMaguntia", tag: "Gótica" },
        { family: "Orbitron", tag: "Futurista" },
        { family: "JetBrainsMono Nerd Font", tag: "Mono" },
        { family: "Fira Sans", tag: "Limpia" },
        { family: "Noto Serif Display", tag: "Display serif" },
        { family: "Pixelon", tag: "Pixel / retro" },
        { family: "Electroharmonix", tag: "Cyberpunk" }
    ]

    readonly property var installedFontsSet: {
        const installed = Qt.fontFamilies()
        const map = {}
        for (let i = 0; i < installed.length; i++) {
            map[installed[i]] = true
        }
        return map
    }

    property string customFontEntry: ""

    // Keep ComboBox lightweight (~18 curated fonts + optional custom font) so KDE's Menu popup NEVER lags on 800+ fonts!
    // Never depend directly on cfg_clockFontFamily here so picking a curated font never rebuilds the ComboBox model!
    readonly property var fontOptions: {
        const list = [{ label: "Fuente del sistema", value: "" }]
        const added = { "": true }

        for (let i = 0; i < curatedClockFonts.length; i++) {
            const item = curatedClockFonts[i]
            if (installedFontsSet[item.family] && !added[item.family]) {
                list.push({ label: "★ " + item.family + " — " + item.tag, value: item.family })
                added[item.family] = true
            }
        }

        const extra = (customFontEntry || "").trim()
        if (extra.length > 0 && !added[extra]) {
            list.push({ label: extra + " (personalizada)", value: extra })
        }
        return list
    }

    function syncCustomFontEntry(fam) {
        const clean = (fam || "").trim()
        if (!clean) return
        for (let i = 0; i < curatedClockFonts.length; i++) {
            if (curatedClockFonts[i].family === clean && installedFontsSet[clean]) return
        }
        if (customFontEntry !== clean) {
            customFontEntry = clean
        }
    }

    function indexOfOption(options, val, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === val) return i
        }
        return fallbackIndex
    }

    Component.onCompleted: syncCustomFontEntry(cfg_clockFontFamily)

    FontDialog {
        id: clockFontDialog
        title: "Elegir fuente para el reloj"
        onAccepted: {
            if (selectedFont && selectedFont.family) {
                clockPage.syncCustomFontEntry(selectedFont.family)
                clockPage.cfg_clockFontFamily = selectedFont.family
            }
        }
    }

    Kirigami.FormLayout {
        wideMode: clockPage.width >= Kirigami.Units.gridUnit * 24

        CheckBox {
            id: showClockCheck
            Kirigami.FormData.label: "Visibilidad:"
            text: "Mostrar reloj y fecha"
        }

        CheckBox {
            id: use24HourCheck
            text: "Usar formato de 24 horas"
            enabled: showClockCheck.checked
        }

        CheckBox {
            id: showSecondsCheck
            text: "Mostrar segundos (actualiza cada 1 s)"
            enabled: showClockCheck.checked
        }

        CheckBox {
            id: showWeekdayCheck
            text: "Mostrar día de la semana"
            enabled: showClockCheck.checked
        }

        CheckBox {
            id: showDateCheck
            text: "Mostrar fecha"
            enabled: showClockCheck.checked
        }

        ComboBox {
            id: dateFormatCombo
            Kirigami.FormData.label: "Formato de fecha:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            enabled: showClockCheck.checked && showDateCheck.checked
            textRole: "label"
            valueRole: "value"
            model: clockPage.datePresets
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) clockPage.cfg_dateFormat = v
            }
            Binding on currentIndex {
                value: clockPage.indexOfOption(clockPage.datePresets, clockPage.cfg_dateFormat, 0)
            }
        }

        ComboBox {
            id: alignmentCombo
            Kirigami.FormData.label: "Alineación:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            enabled: showClockCheck.checked
            textRole: "label"
            valueRole: "value"
            model: clockPage.alignmentOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) clockPage.cfg_clockAlignment = v
            }
            Binding on currentIndex {
                value: clockPage.indexOfOption(clockPage.alignmentOptions, clockPage.cfg_clockAlignment, 1)
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Tipografía del Reloj"
        }

        RowLayout {
            Kirigami.FormData.label: "Fuente de la hora:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            enabled: showClockCheck.checked
            spacing: 6

            ComboBox {
                id: clockFontCombo
                Layout.fillWidth: true
                textRole: "label"
                valueRole: "value"
                model: clockPage.fontOptions
                onActivated: function(index) {
                    const v = valueAt(index)
                    if (v !== undefined) clockPage.cfg_clockFontFamily = v
                }
                Binding on currentIndex {
                    value: clockPage.indexOfOption(clockPage.fontOptions, clockPage.cfg_clockFontFamily, 0)
                }
            }

            Button {
                text: "Todas..."
                icon.name: "preferences-desktop-font"
                onClicked: {
                    if (clockPage.cfg_clockFontFamily) {
                        clockFontDialog.selectedFont = Qt.font({ family: clockPage.cfg_clockFontFamily, pointSize: 20 })
                    }
                    clockFontDialog.open()
                }
            }
        }

        Rectangle {
            Kirigami.FormData.label: "Vista previa:"
            visible: showClockCheck.checked
            implicitWidth: 240
            implicitHeight: 54
            radius: 10
            color: Qt.rgba(0.08, 0.09, 0.14, 0.85)
            border.width: 1
            border.color: Qt.rgba(0.77, 0.71, 0.99, 0.35)

            Text {
                anchors.centerIn: parent
                text: use24HourCheck.checked ? "22:45" : "10:45 PM"
                color: "#f8fafc"
                font.family: clockPage.cfg_clockFontFamily
                font.pointSize: 22
                font.weight: {
                    if (clockPage.cfg_fontWeight === "normal") return Font.Normal
                    if (clockPage.cfg_fontWeight === "demibold") return Font.DemiBold
                    if (clockPage.cfg_fontWeight === "bold") return Font.Bold
                    return Font.Light
                }
            }
        }

        SpinBox {
            id: clockSizeSpin
            Kirigami.FormData.label: "Tamaño de hora:"
            from: 18
            to: 140
            editable: true
            enabled: showClockCheck.checked
        }

        SpinBox {
            id: dateSizeSpin
            Kirigami.FormData.label: "Tamaño de fecha:"
            from: 9
            to: 48
            editable: true
            enabled: showClockCheck.checked
        }

        ComboBox {
            id: weightCombo
            Kirigami.FormData.label: "Grosor de hora:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            enabled: showClockCheck.checked
            textRole: "label"
            valueRole: "value"
            model: clockPage.weightOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) clockPage.cfg_fontWeight = v
            }
            Binding on currentIndex {
                value: clockPage.indexOfOption(clockPage.weightOptions, clockPage.cfg_fontWeight, 0)
            }
        }

        TextField {
            id: greetingField
            Kirigami.FormData.label: "Subtítulo opcional:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            placeholderText: "Ej. En foco · KDE Plasma"
            enabled: showClockCheck.checked
        }
    }
}
