import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: healthPage

    property string cfg_healthDisplayMode: "smart"
    property alias cfg_healthPollSeconds: pollSpin.value
    property alias cfg_healthPeekMinutes: peekIntervalSpin.value
    property alias cfg_healthPeekSeconds: peekDurationSpin.value
    property alias cfg_showCpu: showCpuCheck.checked
    property alias cfg_showRam: showRamCheck.checked
    property alias cfg_showTemp: showTempCheck.checked
    property alias cfg_showBattery: showBatteryCheck.checked
    property alias cfg_tempAlertThreshold: tempAlertSpin.value
    property alias cfg_cpuAlertThreshold: cpuAlertSpin.value
    property alias cfg_ramAlertThreshold: ramAlertSpin.value
    property alias cfg_batteryAlertThreshold: batteryAlertSpin.value

    readonly property var displayModeOptions: [
        { label: "Inteligente (asomo periódico, hover y alertas)", value: "smart" },
        { label: "Solo al pasar el cursor y alertas", value: "hover" },
        { label: "Siempre visible (píldora sutil)", value: "subtle" },
        { label: "Desactivado (0% sensores)", value: "off" }
    ]

    readonly property bool isActive: cfg_healthDisplayMode !== "off"

    function indexOfOption(options, val, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === val) return i
        }
        return fallbackIndex
    }

    Kirigami.FormLayout {
        wideMode: healthPage.width >= Kirigami.Units.gridUnit * 24

        ComboBox {
            id: modeCombo
            Kirigami.FormData.label: "Comportamiento:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            textRole: "label"
            valueRole: "value"
            model: healthPage.displayModeOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) healthPage.cfg_healthDisplayMode = v
            }
            Binding on currentIndex {
                value: healthPage.indexOfOption(healthPage.displayModeOptions, healthPage.cfg_healthDisplayMode, 0)
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Métricas a mostrar"
        }

        CheckBox {
            id: showCpuCheck
            Kirigami.FormData.label: "Sensores:"
            text: "CPU (%)"
            enabled: healthPage.isActive
        }

        CheckBox {
            id: showRamCheck
            text: "Memoria RAM (%)"
            enabled: healthPage.isActive
        }

        CheckBox {
            id: showTempCheck
            text: "Temperatura CPU (°C)"
            enabled: healthPage.isActive
        }

        CheckBox {
            id: showBatteryCheck
            text: "Batería y estado de carga (%)"
            enabled: healthPage.isActive
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Frecuencia y Asomo Discreto"
        }

        SpinBox {
            id: pollSpin
            Kirigami.FormData.label: "Lectura de sensores (seg):"
            from: 3
            to: 30
            enabled: healthPage.isActive
        }

        SpinBox {
            id: peekIntervalSpin
            Kirigami.FormData.label: "Asomo automático cada (min):"
            from: 1
            to: 60
            enabled: healthPage.cfg_healthDisplayMode === "smart"
        }

        SpinBox {
            id: peekDurationSpin
            Kirigami.FormData.label: "Duración del asomo (seg):"
            from: 3
            to: 25
            enabled: healthPage.cfg_healthDisplayMode === "smart"
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Umbrales de Alerta Silenciosa"
        }

        SpinBox {
            id: tempAlertSpin
            Kirigami.FormData.label: "Alerta temperatura (°C):"
            from: 55
            to: 100
            enabled: healthPage.isActive
        }

        SpinBox {
            id: cpuAlertSpin
            Kirigami.FormData.label: "Alerta CPU (%):"
            from: 50
            to: 100
            enabled: healthPage.isActive
        }

        SpinBox {
            id: ramAlertSpin
            Kirigami.FormData.label: "Alerta RAM (%):"
            from: 50
            to: 99
            enabled: healthPage.isActive
        }

        SpinBox {
            id: batteryAlertSpin
            Kirigami.FormData.label: "Alerta batería baja (%):"
            from: 5
            to: 50
            enabled: healthPage.isActive
        }
    }
}
