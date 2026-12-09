import QtQuick
import QtQuick.Layouts

Item {
    id: root

    required property var health
    property bool hovered: false
    property string displayMode: "smart" // "smart" | "hover" | "subtle" | "off"
    property int peekIntervalMinutes: 10
    property int peekDurationSeconds: 8
    property bool showCpu: true
    property bool showRam: true
    property bool showTemp: true
    property bool showBattery: true
    property string uiFontFamily: ""
    property color textColor: "#f8fafc"
    property color accentColor: "#c4b5fd"
    property string alignment: "center"

    property bool periodicPeeking: false

    readonly property bool hasAnyMetricEnabled: showCpu || showRam || showTemp || (showBattery && health.hasBattery)
    readonly property bool shouldShow: {
        if (displayMode === "off" || !health.monitoringEnabled || !hasAnyMetricEnabled) {
            return false
        }
        if (displayMode === "subtle") {
            return true
        }
        if (health.hasAlert || hovered) {
            return true
        }
        if (displayMode === "smart" && periodicPeeking) {
            return true
        }
        return false
    }

    readonly property int resolvedAlignment: {
        if (alignment === "left") return Qt.AlignLeft
        if (alignment === "right") return Qt.AlignRight
        return Qt.AlignHCenter
    }

    readonly property color alertColor: "#fca5a5"
    readonly property color chargingColor: "#86efac"

    implicitWidth: pillRow.implicitWidth + 24
    implicitHeight: shouldShow ? (pillCard.implicitHeight + 4) : 0
    clip: true

    Behavior on implicitHeight {
        NumberAnimation {
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    function triggerPeek(durationMs) {
        if (displayMode !== "smart" || !health.monitoringEnabled) {
            return
        }
        periodicPeeking = true
        peekHideTimer.interval = Math.max(3000, durationMs)
        peekHideTimer.restart()
    }

    // Periodic gentle peek timer (active ONLY in "smart" mode)
    Timer {
        id: peekIntervalTimer
        interval: Math.max(1, root.peekIntervalMinutes) * 60000
        repeat: true
        running: root.displayMode === "smart" && root.health.monitoringEnabled && root.peekIntervalMinutes > 0
        onTriggered: root.triggerPeek(Math.max(3, root.peekDurationSeconds) * 1000)
    }

    Timer {
        id: peekHideTimer
        interval: Math.max(3, root.peekDurationSeconds) * 1000
        repeat: false
        onTriggered: root.periodicPeeking = false
    }

    // Brief startup peek so the user sees live vitals immediately upon loading
    Timer {
        id: startupPeekTimer
        interval: 900
        repeat: false
        running: root.displayMode === "smart" && root.health.monitoringEnabled
        onTriggered: root.triggerPeek(6000)
    }

    onDisplayModeChanged: {
        if (displayMode === "smart") {
            triggerPeek(6000)
        } else {
            periodicPeeking = false
            peekHideTimer.stop()
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: root.alignment !== "left"
            visible: root.alignment !== "left"
        }

        Rectangle {
            id: pillCard
            implicitWidth: pillRow.implicitWidth + 22
            implicitHeight: pillRow.implicitHeight + 12
            radius: Math.round(implicitHeight / 2)
            opacity: root.shouldShow ? 1.0 : 0.0
            visible: opacity > 0.01

            color: root.health.hasAlert
                ? Qt.rgba(0.24, 0.08, 0.11, 0.62)
                : Qt.rgba(0.06, 0.07, 0.12, 0.50)
            border.width: 1
            border.color: root.health.hasAlert
                ? Qt.rgba(root.alertColor.r, root.alertColor.g, root.alertColor.b, 0.55)
                : Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.28)

            Behavior on opacity {
                NumberAnimation {
                    duration: 240
                    easing.type: Easing.OutCubic
                }
            }

            RowLayout {
                id: pillRow
                anchors.centerIn: parent
                spacing: 12

                // Alert status dot
                Rectangle {
                    visible: root.health.hasAlert
                    width: 6
                    height: 6
                    radius: 3
                    color: root.alertColor
                }

                // CPU Metric
                RowLayout {
                    visible: root.showCpu && root.health.cpuPercent >= 0
                    spacing: 4

                    Text {
                        text: "CPU"
                        color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.62)
                        font.family: root.uiFontFamily
                        font.pointSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }

                    Text {
                        text: root.health.cpuPercent + "%"
                        color: root.health.isCpuHigh ? root.alertColor : root.textColor
                        font.family: root.uiFontFamily
                        font.pointSize: 10
                        font.weight: root.health.isCpuHigh ? Font.Bold : Font.Medium
                    }
                }

                // RAM Metric
                RowLayout {
                    visible: root.showRam && root.health.ramPercent >= 0
                    spacing: 4

                    Text {
                        text: "RAM"
                        color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.62)
                        font.family: root.uiFontFamily
                        font.pointSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }

                    Text {
                        text: root.health.ramPercent + "%"
                        color: root.health.isRamHigh ? root.alertColor : root.textColor
                        font.family: root.uiFontFamily
                        font.pointSize: 10
                        font.weight: root.health.isRamHigh ? Font.Bold : Font.Medium
                    }
                }

                // Temperature Metric
                RowLayout {
                    visible: root.showTemp && root.health.cpuTempC >= 0
                    spacing: 4

                    Text {
                        text: "TEMP"
                        color: Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.62)
                        font.family: root.uiFontFamily
                        font.pointSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }

                    Text {
                        text: root.health.cpuTempC + "°C"
                        color: root.health.isTempHigh ? root.alertColor : root.textColor
                        font.family: root.uiFontFamily
                        font.pointSize: 10
                        font.weight: root.health.isTempHigh ? Font.Bold : Font.Medium
                    }
                }

                // Battery Metric
                RowLayout {
                    visible: root.showBattery && root.health.hasBattery && root.health.batteryPercent >= 0
                    spacing: 4

                    Text {
                        text: root.health.isCharging ? "BAT⚡" : "BAT"
                        color: root.health.isCharging
                            ? root.chargingColor
                            : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.62)
                        font.family: root.uiFontFamily
                        font.pointSize: 9
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }

                    Text {
                        text: root.health.batteryPercent + "%"
                        color: root.health.isBatteryLow
                            ? root.alertColor
                            : (root.health.isCharging ? root.chargingColor : root.textColor)
                        font.family: root.uiFontFamily
                        font.pointSize: 10
                        font.weight: root.health.isBatteryLow ? Font.Bold : Font.Medium
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: root.alignment !== "right"
            visible: root.alignment !== "right"
        }
    }
}
