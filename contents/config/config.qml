import QtQuick
import org.kde.plasma.configuration 2.0

ConfigModel {
    ConfigCategory {
        name: "Reloj y Fecha"
        icon: "preferences-system-time"
        source: "config/configClock.qml"
    }
    ConfigCategory {
        name: "Apariencia"
        icon: "preferences-desktop-theme"
        source: "config/configAppearance.qml"
    }
    ConfigCategory {
        name: "Salud del Equipo"
        icon: "utilities-system-monitor"
        source: "config/configHealth.qml"
    }
    ConfigCategory {
        name: "Escenario y Media"
        icon: "video-x-generic"
        source: "config/configStage.qml"
    }
    ConfigCategory {
        name: "Música"
        icon: "multimedia-audio-player"
        source: "config/configMusic.qml"
    }
}
