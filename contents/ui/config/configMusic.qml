import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: musicPage

    property string cfg_musicPlayerMode
    property alias cfg_musicPreferredPlayer: preferredPlayerField.text
    property string cfg_musicVisibility
    property alias cfg_musicShowAlbumArt: albumArtCheck.checked

    readonly property var playerModeOptions: [
        { label: "Automático (cualquier reproductor activo: Spotify, navegador, Elisa, VLC...)", value: "any" },
        { label: "Priorizar un reproductor favorito (con respaldo a otros)", value: "custom_priority" },
        { label: "Solo mi reproductor favorito", value: "custom_only" },
        { label: "Desactivado (0% D-Bus / MPRIS)", value: "off" }
    ]

    readonly property var visibilityOptions: [
        { label: "Cuando haya pista cargada (reproduciendo o en pausa)", value: "active" },
        { label: "Solo mientras suena música (y al pasar el mouse si está en pausa)", value: "playing" },
        { label: "Siempre que el reproductor esté abierto", value: "always" }
    ]

    function indexOfOption(options, value, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === value) {
                return i
            }
        }
        return fallbackIndex
    }

    readonly property bool isMusicEnabled: cfg_musicPlayerMode !== "off"
    readonly property bool usesPreferredPlayer: cfg_musicPlayerMode === "custom_priority" || cfg_musicPlayerMode === "custom_only"

    onCfg_musicPlayerModeChanged: playerModeCombo.currentIndex = indexOfOption(playerModeOptions, cfg_musicPlayerMode, 0)
    onCfg_musicVisibilityChanged: visibilityCombo.currentIndex = indexOfOption(visibilityOptions, cfg_musicVisibility, 0)

    Component.onCompleted: {
        playerModeCombo.currentIndex = indexOfOption(playerModeOptions, cfg_musicPlayerMode, 0)
        visibilityCombo.currentIndex = indexOfOption(visibilityOptions, cfg_musicVisibility, 0)
    }

    Kirigami.FormLayout {
        ComboBox {
            id: playerModeCombo
            Kirigami.FormData.label: "Reproductor:"
            Layout.fillWidth: true
            textRole: "label"
            model: musicPage.playerModeOptions
            currentIndex: musicPage.indexOfOption(musicPage.playerModeOptions, musicPage.cfg_musicPlayerMode, 0)
            onActivated: function(index) {
                musicPage.cfg_musicPlayerMode = musicPage.playerModeOptions[index].value
            }
        }

        TextField {
            id: preferredPlayerField
            Kirigami.FormData.label: "Reproductor favorito:"
            visible: musicPage.usesPreferredPlayer
            Layout.fillWidth: true
            placeholderText: "Ej. spotify, elisa, vlc, firefox, custom-music-player"
        }

        ComboBox {
            id: visibilityCombo
            Kirigami.FormData.label: "Mostrar barra:"
            Layout.fillWidth: true
            enabled: musicPage.isMusicEnabled
            textRole: "label"
            model: musicPage.visibilityOptions
            currentIndex: musicPage.indexOfOption(musicPage.visibilityOptions, musicPage.cfg_musicVisibility, 0)
            onActivated: function(index) {
                musicPage.cfg_musicVisibility = musicPage.visibilityOptions[index].value
            }
        }

        CheckBox {
            id: albumArtCheck
            Kirigami.FormData.label: "Portada:"
            text: "Mostrar carátula del álbum (clic para abrir el reproductor)"
            enabled: musicPage.isMusicEnabled
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: "Se conecta por MPRIS2 nativo de KDE por eventos (compatible con Spotify, YouTube/navegador, Elisa, VLC, Rhythmbox y reproductores locales), sin consumo extra en reposo."
        }
    }
}
