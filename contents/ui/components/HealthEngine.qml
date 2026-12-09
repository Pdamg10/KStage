import QtQuick
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.private.battery as Battery

Item {
    id: engine

    property bool monitoringEnabled: true
    property int pollIntervalMs: 6000
    property int tempAlertThreshold: 78
    property int cpuAlertThreshold: 85
    property int ramAlertThreshold: 85
    property int batteryAlertThreshold: 20

    readonly property int cpuPercent: cpuSensor.status === Sensors.Sensor.Ready && !isNaN(Number(cpuSensor.value))
        ? Math.max(0, Math.min(100, Math.round(Number(cpuSensor.value))))
        : -1

    readonly property int ramPercent: ramSensor.status === Sensors.Sensor.Ready && !isNaN(Number(ramSensor.value))
        ? Math.max(0, Math.min(100, Math.round(Number(ramSensor.value))))
        : -1

    readonly property int cpuTempC: tempSensor.status === Sensors.Sensor.Ready && !isNaN(Number(tempSensor.value))
        ? Math.round(Number(tempSensor.value))
        : -1

    readonly property bool hasBattery: batteryModel.hasBatteries
    readonly property int batteryPercent: batteryModel.hasBatteries
        ? Math.max(0, Math.min(100, batteryModel.percent))
        : -1
    readonly property bool isCharging: batteryModel.pluggedIn

    readonly property bool isTempHigh: cpuTempC >= 0 && cpuTempC >= tempAlertThreshold
    readonly property bool isCpuHigh: cpuPercent >= 0 && cpuPercent >= cpuAlertThreshold
    readonly property bool isRamHigh: ramPercent >= 0 && ramPercent >= ramAlertThreshold
    readonly property bool isBatteryLow: hasBattery && !isCharging && batteryPercent >= 0 && batteryPercent <= batteryAlertThreshold

    readonly property bool hasAlert: monitoringEnabled && (isTempHigh || isCpuHigh || isRamHigh || isBatteryLow)

    // Reusable mood signal for Phase 4 (PetStage)
    readonly property string moodState: {
        if (!monitoringEnabled) return "calm"
        if (isTempHigh) return "hot"
        if (isBatteryLow) return "low_battery"
        if (isCpuHigh || isRamHigh) return "heavy"
        if (hasBattery && isCharging) return "charging"
        return "calm"
    }

    readonly property string alertMessage: {
        if (isTempHigh) return "Temperatura alta (" + cpuTempC + "°C)"
        if (isBatteryLow) return "Batería baja (" + batteryPercent + "%)"
        if (isRamHigh) return "RAM alta (" + ramPercent + "%)"
        if (isCpuHigh) return "CPU exigida (" + cpuPercent + "%)"
        return ""
    }

    Sensors.Sensor {
        id: cpuSensor
        sensorId: "cpu/all/usage"
        enabled: engine.monitoringEnabled
        updateRateLimit: engine.pollIntervalMs
    }

    Sensors.Sensor {
        id: ramSensor
        sensorId: "memory/physical/usedPercent"
        enabled: engine.monitoringEnabled
        updateRateLimit: engine.pollIntervalMs
    }

    Sensors.Sensor {
        id: tempSensor
        sensorId: "cpu/all/averageTemperature"
        enabled: engine.monitoringEnabled
        updateRateLimit: engine.pollIntervalMs
    }

    Battery.BatteryControlModel {
        id: batteryModel
    }
}
