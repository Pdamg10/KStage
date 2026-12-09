import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: clockPage

    property alias cfg_showClock: showClockCheck.checked
    property alias cfg_use24Hour: use24HourCheck.checked
    property alias cfg_showSeconds: showSecondsCheck.checked
    property alias cfg_showWeekday: showWeekdayCheck.checked
    property alias cfg_showDate: showDateCheck.checked
    property string cfg_dateFormat
    property string cfg_clockAlignment
    property string cfg_clockFontFamily
    property alias cfg_clockFontSize: clockSizeSpin.value
    property alias cfg_dateFontSize: dateSizeSpin.value
    property string cfg_fontWeight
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
        { family: "Outfit", tag: "Minimalista moderna" },
        { family: "Space Grotesk", tag: "Tech geométrica" },
        { family: "Syne", tag: "Editorial / artística" },
        { family: "Plus Jakarta Sans", tag: "UI ultra limpia" },
        { family: "Cinzel", tag: "Elegante / fantasía" },
        { family: "Cormorant Garamond", tag: "Serif fina" },
        { family: "Playfair Display", tag: "Serif clásica" },
        { family: "Quicksand", tag: "Suave redondeada" },
        { family: "Comfortaa", tag: "Geométrica suave" },
        { family: "UnifrakturMaguntia", tag: "Gótica" },
        { family: "Orbitron", tag: "Futurista / sci-fi" },
        { family: "JetBrainsMono Nerd Font", tag: "Monoespaciada" },
        { family: "Fira Sans", tag: "Limpia" },
        { family: "Noto Serif Display", tag: "Display serif" },
        { family: "Pixelon", tag: "Pixel / retro" },
        { family: "Electroharmonix", tag: "Cyberpunk" }
    ]

    property var fontOptions: []

    function buildFontOptions() {
        const installed = Qt.fontFamilies()
        const installedSet = {}
        for (let i = 0; i < installed.length; i++) {
            installedSet[installed[i]] = true
        }

        const list = [{ label: "Fuente del sistema (predeterminada)", value: "" }]
        const added = { "": true }

        for (let i = 0; i < curatedClockFonts.length; i++) {
            const item = curatedClockFonts[i]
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
        fontOptions = list
    }

    function indexOfOption(options, value, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === value) {
                return i
            }
        }
        return fallbackIndex
    }

    onCfg_dateFormatChanged: dateFormatCombo.currentIndex = indexOfOption(datePresets, cfg_dateFormat, 0)
    onCfg_clockAlignmentChanged: alignmentCombo.currentIndex = indexOfOption(alignmentOptions, cfg_clockAlignment, 1)
    onCfg_clockFontFamilyChanged: clockFontCombo.currentIndex = indexOfOption(fontOptions, cfg_clockFontFamily, 0)
    onCfg_fontWeightChanged: weightCombo.currentIndex = indexOfOption(weightOptions, cfg_fontWeight, 0)

    Component.onCompleted: {
        buildFontOptions()
        dateFormatCombo.currentIndex = indexOfOption(datePresets, cfg_dateFormat, 0)
        alignmentCombo.currentIndex = indexOfOption(alignmentOptions, cfg_clockAlignment, 1)
        clockFontCombo.currentIndex = indexOfOption(fontOptions, cfg_clockFontFamily, 0)
        weightCombo.currentIndex = indexOfOption(weightOptions, cfg_fontWeight, 0)
    }

    Kirigami.FormLayout {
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
            enabled: showClockCheck.checked && showDateCheck.checked
            textRole: "label"
            model: clockPage.datePresets
            currentIndex: clockPage.indexOfOption(clockPage.datePresets, clockPage.cfg_dateFormat, 0)
            onActivated: function(index) {
                clockPage.cfg_dateFormat = clockPage.datePresets[index].value
            }
        }

        ComboBox {
            id: alignmentCombo
            Kirigami.FormData.label: "Alineación:"
            enabled: showClockCheck.checked
            textRole: "label"
            model: clockPage.alignmentOptions
            currentIndex: clockPage.indexOfOption(clockPage.alignmentOptions, clockPage.cfg_clockAlignment, 1)
            onActivated: function(index) {
                clockPage.cfg_clockAlignment = clockPage.alignmentOptions[index].value
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Tipografía del Reloj"
        }

        ComboBox {
            id: clockFontCombo
            Kirigami.FormData.label: "Fuente de la hora:"
            enabled: showClockCheck.checked
            Layout.fillWidth: true
            textRole: "label"
            model: clockPage.fontOptions
            currentIndex: clockPage.indexOfOption(clockPage.fontOptions, clockPage.cfg_clockFontFamily, 0)
            onActivated: function(index) {
                clockPage.cfg_clockFontFamily = clockPage.fontOptions[index].value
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
            enabled: showClockCheck.checked
            textRole: "label"
            model: clockPage.weightOptions
            currentIndex: clockPage.indexOfOption(clockPage.weightOptions, clockPage.cfg_fontWeight, 0)
            onActivated: function(index) {
                clockPage.cfg_fontWeight = clockPage.weightOptions[index].value
            }
        }

        TextField {
            id: greetingField
            Kirigami.FormData.label: "Subtítulo opcional:"
            placeholderText: "Ej. En foco · KDE Plasma"
            enabled: showClockCheck.checked
        }
    }
}
