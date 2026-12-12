import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "../components"
import "../stages/pixelPets.js" as PixelPets

KCM.SimpleKCM {
    id: stagePage

    property string cfg_stageMode: "none"

    // Pet (Kumo) settings
    property alias cfg_petName: petNameField.text
    property string cfg_petAvatarMode: "kumo"
    property alias cfg_petCustomImage: petImageField.text
    property alias cfg_petSize: petSizeSpin.value
    property alias cfg_petAutoWander: petWanderCheck.checked
    property alias cfg_petReactToHealth: petHealthCheck.checked
    property alias cfg_petReactToMusic: petMusicCheck.checked
    property alias cfg_petShowBubbles: petBubblesCheck.checked
    property alias cfg_petFreeRoam: petFreeRoamCheck.checked
    property alias cfg_petAlwaysOnTop: petOnTopCheck.checked

    // Media settings
    property string cfg_mediaSourceType: "file"
    property alias cfg_mediaFilePath: filePathField.text
    property alias cfg_mediaFolderPath: folderPathField.text
    property string cfg_mediaFitMode: "contain"
    property alias cfg_mediaCornerRadius: mediaRadiusSpin.value
    property double cfg_mediaOpacity: 1.0
    property alias cfg_mediaMuted: mediaMutedCheck.checked
    property double cfg_mediaVolume: 0.5
    property alias cfg_mediaPauseOnBattery: pauseBatteryCheck.checked

    readonly property var stageModeOptions: [
        { label: "Solo reloj (0 MB escenario)", value: "none" },
        { label: "Mascota interactiva (Kumo)", value: "pet" },
        { label: "Media (Imagen / GIF / Video)", value: "media" }
    ]

    property string petCategoryFilter: "all"

    readonly property var petCategoryOptions: PixelPets.listCategories()
    readonly property var petAvatarOptions: PixelPets.listPetOptions(petCategoryFilter)

    readonly property var sourceTypeOptions: [
        { label: "Un solo archivo (imagen, GIF o video)", value: "file" },
        { label: "Carpeta completa (cambiar con ⏮ / ⏭)", value: "folder" }
    ]

    readonly property var fitModeOptions: [
        { label: "Ajustar completo (sin recortar)", value: "contain" },
        { label: "Llenar marco (recorte suave)", value: "cover" }
    ]

    function stripFileScheme(urlVal) {
        let s = String(urlVal || "")
        if (s.startsWith("file://")) {
            s = decodeURIComponent(s.slice(7))
        }
        return s
    }

    function indexOfOption(options, val, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === val) return i
        }
        return fallbackIndex
    }

    readonly property bool isPetMode: cfg_stageMode === "pet"
    readonly property bool isMediaMode: cfg_stageMode === "media"
    readonly property bool isPixelPetSelected: cfg_petAvatarMode !== "kumo" && cfg_petAvatarMode !== "custom"

    FileDialog {
        id: petSpriteDialog
        title: "Elegir imagen o GIF para tu mascota"
        nameFilters: [
            "Imágenes y GIF (*.png *.webp *.gif *.svg *.jpg *.jpeg)",
            "Todos los archivos (*)"
        ]
        onAccepted: {
            petImageField.text = stagePage.stripFileScheme(selectedFile)
        }
    }

    FileDialog {
        id: mediaFileDialog
        title: "Elegir imagen, GIF o video"
        nameFilters: [
            "Multimedia (*.png *.jpg *.jpeg *.webp *.gif *.svg *.bmp *.mp4 *.webm *.mkv *.mov *.m4v *.ogv)",
            "Imágenes y GIF (*.png *.jpg *.jpeg *.webp *.gif *.svg *.bmp)",
            "Videos (*.mp4 *.webm *.mkv *.mov *.m4v *.ogv)",
            "Todos los archivos (*)"
        ]
        onAccepted: {
            filePathField.text = stagePage.stripFileScheme(selectedFile)
        }
    }

    FolderDialog {
        id: mediaFolderDialog
        title: "Elegir carpeta de imágenes, GIFs o videos"
        onAccepted: {
            folderPathField.text = stagePage.stripFileScheme(selectedFolder)
        }
    }

    Kirigami.FormLayout {
        wideMode: stagePage.width >= Kirigami.Units.gridUnit * 24

        ComboBox {
            id: stageModeCombo
            Kirigami.FormData.label: "Modo del escenario:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            textRole: "label"
            valueRole: "value"
            model: stagePage.stageModeOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) stagePage.cfg_stageMode = v
            }
            Binding on currentIndex {
                value: stagePage.indexOfOption(stagePage.stageModeOptions, stagePage.cfg_stageMode, 0)
            }
        }

        Label {
            Layout.fillWidth: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 20
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: "Pulsa Aplicar para activar el modo elegido. Solo el modo activo se mantiene en memoria."
        }

        // === PET (KUMO) SECTION ===
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Mascota Interactiva — Kumo & Catálogo Pixel Art"
            visible: stagePage.isPetMode
        }

        TextField {
            id: petNameField
            Kirigami.FormData.label: "Nombre:"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 18
            visible: stagePage.isPetMode
            placeholderText: "Kumo"
        }

        ComboBox {
            id: petCategoryCombo
            Kirigami.FormData.label: "Categoría:"
            visible: stagePage.isPetMode
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            textRole: "label"
            valueRole: "value"
            model: stagePage.petCategoryOptions
            onActivated: function(index) {
                const cat = valueAt(index)
                if (cat === undefined) return
                stagePage.petCategoryFilter = cat
                const opts = stagePage.petAvatarOptions
                let found = false
                for (let i = 0; i < opts.length; i++) {
                    if (opts[i].value === stagePage.cfg_petAvatarMode) {
                        found = true
                        break
                    }
                }
                if (!found && opts.length > 0) {
                    stagePage.cfg_petAvatarMode = opts[0].value
                }
            }
            Binding on currentIndex {
                value: stagePage.indexOfOption(stagePage.petCategoryOptions, stagePage.petCategoryFilter, 0)
            }
        }

        ComboBox {
            id: petAvatarCombo
            Kirigami.FormData.label: "Personaje:"
            visible: stagePage.isPetMode
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            textRole: "label"
            valueRole: "value"
            model: stagePage.petAvatarOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) stagePage.cfg_petAvatarMode = v
            }
            Binding on currentIndex {
                value: stagePage.indexOfOption(stagePage.petAvatarOptions, stagePage.cfg_petAvatarMode, 0)
            }
        }

        // Live Pixel-Art / Avatar Preview inside Config Dialog
        Rectangle {
            Kirigami.FormData.label: "Vista previa:"
            visible: stagePage.isPetMode
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            implicitWidth: 230
            implicitHeight: 84
            radius: 12
            color: Qt.rgba(0.08, 0.09, 0.14, 0.88)
            border.width: 1
            border.color: Qt.rgba(0.77, 0.71, 0.99, 0.35)

            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 12

                Item {
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: 64

                    PixelPetCanvas {
                        anchors.fill: parent
                        visible: stagePage.isPixelPetSelected
                        speciesId: stagePage.isPixelPetSelected ? stagePage.cfg_petAvatarMode : "cat"
                        expression: "idle"
                        accentColor: "#c4b5fd"
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: stagePage.cfg_petAvatarMode === "kumo"
                        text: "☁️"
                        font.pointSize: 28
                    }

                    Image {
                        anchors.fill: parent
                        visible: stagePage.cfg_petAvatarMode === "custom" && petImageField.text.trim().length > 0
                        source: petImageField.text.trim().length > 0 ? ("file://" + petImageField.text.trim()) : ""
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: stagePage.cfg_petAvatarMode === "custom" && petImageField.text.trim().length === 0
                        text: "🖼️"
                        font.pointSize: 24
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: petNameField.text.trim().length > 0 ? petNameField.text : "Kumo"
                        color: "#f8fafc"
                        font.pointSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: {
                            if (stagePage.cfg_petAvatarMode === "kumo") return "Nube nativa (vector)"
                            if (stagePage.cfg_petAvatarMode === "custom") return "Sprite / GIF personalizado"
                            const p = PixelPets.getPetById(stagePage.cfg_petAvatarMode)
                            return p.name + " · " + p.category + " (16×16)"
                        }
                        color: "#c4b5fd"
                        font.pointSize: 9
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: "44 personajes pixel-art · 5 categorías"
                        color: Qt.rgba(0.97, 0.98, 0.99, 0.62)
                        font.pointSize: 8
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Sprite / GIF:"
            visible: stagePage.isPetMode && stagePage.cfg_petAvatarMode === "custom"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            spacing: 6

            TextField {
                id: petImageField
                Layout.fillWidth: true
                placeholderText: "~/Imágenes/mascota.gif"
            }

            Button {
                text: "Elegir..."
                icon.name: "document-open"
                onClicked: petSpriteDialog.open()
            }
        }

        SpinBox {
            id: petSizeSpin
            Kirigami.FormData.label: "Tamaño (px):"
            visible: stagePage.isPetMode
            from: 52
            to: 180
        }

        CheckBox {
            id: petFreeRoamCheck
            Kirigami.FormData.label: "Libertad en pantalla:"
            visible: stagePage.isPetMode
            text: "Mascota libre por toda la pantalla"
        }

        CheckBox {
            id: petOnTopCheck
            visible: stagePage.isPetMode && petFreeRoamCheck.checked
            text: "Mantener siempre visible encima de las ventanas"
        }

        CheckBox {
            id: petWanderCheck
            Kirigami.FormData.label: "Comportamiento:"
            visible: stagePage.isPetMode
            text: "Pasear sola y hacer expresiones aleatorias"
        }

        CheckBox {
            id: petHealthCheck
            visible: stagePage.isPetMode
            text: "Reaccionar a la salud del equipo (calor, batería, carga)"
        }

        CheckBox {
            id: petMusicCheck
            visible: stagePage.isPetMode
            text: "Bailar con música y ver tablet con videos"
        }

        CheckBox {
            id: petBubblesCheck
            visible: stagePage.isPetMode
            text: "Mostrar burbujitas discretas de reacción"
        }

        Label {
            visible: stagePage.isPetMode
            Layout.fillWidth: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 20
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: "Arrastra para levantar y lanzar (gravedad + rebote), clic para reacciones o varios clics seguidos para cosquillas."
        }

        // === MEDIA SECTION ===
        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: "Configuración de Media (Imagen / GIF / Video)"
            visible: stagePage.isMediaMode
        }

        ComboBox {
            id: sourceTypeCombo
            Kirigami.FormData.label: "Origen:"
            visible: stagePage.isMediaMode
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            textRole: "label"
            valueRole: "value"
            model: stagePage.sourceTypeOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) stagePage.cfg_mediaSourceType = v
            }
            Binding on currentIndex {
                value: stagePage.indexOfOption(stagePage.sourceTypeOptions, stagePage.cfg_mediaSourceType, 0)
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Archivo:"
            visible: stagePage.isMediaMode && stagePage.cfg_mediaSourceType !== "folder"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            spacing: 6

            TextField {
                id: filePathField
                Layout.fillWidth: true
                placeholderText: "~/Imágenes/ejemplo.gif"
            }

            Button {
                text: "Elegir..."
                icon.name: "document-open"
                onClicked: mediaFileDialog.open()
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Carpeta:"
            visible: stagePage.isMediaMode && stagePage.cfg_mediaSourceType === "folder"
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            spacing: 6

            TextField {
                id: folderPathField
                Layout.fillWidth: true
                placeholderText: "~/Imágenes"
            }

            Button {
                text: "Elegir..."
                icon.name: "folder-open"
                onClicked: mediaFolderDialog.open()
            }
        }

        ComboBox {
            id: fitModeCombo
            Kirigami.FormData.label: "Encuadre:"
            visible: stagePage.isMediaMode
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            textRole: "label"
            valueRole: "value"
            model: stagePage.fitModeOptions
            onActivated: function(index) {
                const v = valueAt(index)
                if (v !== undefined) stagePage.cfg_mediaFitMode = v
            }
            Binding on currentIndex {
                value: stagePage.indexOfOption(stagePage.fitModeOptions, stagePage.cfg_mediaFitMode, 0)
            }
        }

        SpinBox {
            id: mediaRadiusSpin
            Kirigami.FormData.label: "Bordes redondeados:"
            visible: stagePage.isMediaMode
            from: 0
            to: 48
        }

        RowLayout {
            Kirigami.FormData.label: "Opacidad:"
            visible: stagePage.isMediaMode

            Slider {
                id: mediaOpacitySlider
                from: 0.20
                to: 1.0
                stepSize: 0.05
                value: stagePage.cfg_mediaOpacity
                Layout.preferredWidth: 180
                onMoved: stagePage.cfg_mediaOpacity = Math.round(value * 100) / 100
            }

            Label {
                text: Math.round(stagePage.cfg_mediaOpacity * 100) + "%"
                Layout.minimumWidth: 42
            }
        }

        CheckBox {
            id: pauseBatteryCheck
            Kirigami.FormData.label: "Ahorro de energía:"
            visible: stagePage.isMediaMode
            text: "Pausar GIFs y videos al usar batería"
        }

        CheckBox {
            id: mediaMutedCheck
            Kirigami.FormData.label: "Audio de video:"
            visible: stagePage.isMediaMode
            text: "Silenciar videos por defecto"
        }

        RowLayout {
            Kirigami.FormData.label: "Volumen de video:"
            visible: stagePage.isMediaMode
            enabled: !mediaMutedCheck.checked

            Slider {
                id: mediaVolumeSlider
                from: 0.0
                to: 1.0
                stepSize: 0.05
                value: stagePage.cfg_mediaVolume
                Layout.preferredWidth: 180
                onMoved: stagePage.cfg_mediaVolume = Math.round(value * 100) / 100
            }

            Label {
                text: Math.round(stagePage.cfg_mediaVolume * 100) + "%"
                Layout.minimumWidth: 42
            }
        }
    }
}
