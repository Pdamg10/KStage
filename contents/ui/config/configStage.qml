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

    property string cfg_stageMode

    // Pet (Kumo) settings
    property alias cfg_petName: petNameField.text
    property string cfg_petAvatarMode
    property alias cfg_petCustomImage: petImageField.text
    property alias cfg_petSize: petSizeSpin.value
    property alias cfg_petAutoWander: petWanderCheck.checked
    property alias cfg_petReactToHealth: petHealthCheck.checked
    property alias cfg_petReactToMusic: petMusicCheck.checked
    property alias cfg_petShowBubbles: petBubblesCheck.checked
    property alias cfg_petFreeRoam: petFreeRoamCheck.checked
    property alias cfg_petAlwaysOnTop: petOnTopCheck.checked

    // Media settings
    property string cfg_mediaSourceType
    property alias cfg_mediaFilePath: filePathField.text
    property alias cfg_mediaFolderPath: folderPathField.text
    property string cfg_mediaFitMode
    property alias cfg_mediaCornerRadius: mediaRadiusSpin.value
    property alias cfg_mediaOpacity: mediaOpacitySlider.value
    property alias cfg_mediaMuted: mediaMutedCheck.checked
    property alias cfg_mediaVolume: mediaVolumeSlider.value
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

    function indexOfOption(options, value, fallbackIndex) {
        for (let i = 0; i < options.length; i++) {
            if (options[i].value === value) {
                return i
            }
        }
        return fallbackIndex
    }

    function stripFileScheme(urlVal) {
        let s = String(urlVal || "")
        if (s.startsWith("file://")) {
            s = decodeURIComponent(s.slice(7))
        }
        return s
    }

    readonly property bool isPetMode: cfg_stageMode === "pet"
    readonly property bool isMediaMode: cfg_stageMode === "media"
    readonly property bool isPixelPetSelected: cfg_petAvatarMode !== "kumo" && cfg_petAvatarMode !== "custom"

    onCfg_stageModeChanged: {
        if (stageModeCombo) stageModeCombo.currentIndex = indexOfOption(stageModeOptions, cfg_stageMode, 0)
    }
    onCfg_petAvatarModeChanged: {
        if (petAvatarCombo) petAvatarCombo.currentIndex = indexOfOption(petAvatarOptions, cfg_petAvatarMode, 0)
    }
    onCfg_mediaSourceTypeChanged: {
        if (sourceTypeCombo) sourceTypeCombo.currentIndex = indexOfOption(sourceTypeOptions, cfg_mediaSourceType, 0)
    }
    onCfg_mediaFitModeChanged: {
        if (fitModeCombo) fitModeCombo.currentIndex = indexOfOption(fitModeOptions, cfg_mediaFitMode, 0)
    }

    Component.onCompleted: {
        stageModeCombo.currentIndex = indexOfOption(stageModeOptions, cfg_stageMode, 0)
        petAvatarCombo.currentIndex = indexOfOption(petAvatarOptions, cfg_petAvatarMode, 0)
        sourceTypeCombo.currentIndex = indexOfOption(sourceTypeOptions, cfg_mediaSourceType, 0)
        fitModeCombo.currentIndex = indexOfOption(fitModeOptions, cfg_mediaFitMode, 0)
    }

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
        ComboBox {
            id: stageModeCombo
            Kirigami.FormData.label: "Modo del escenario:"
            Layout.fillWidth: true
            textRole: "label"
            model: stagePage.stageModeOptions
            onActivated: function(index) {
                stagePage.cfg_stageMode = stagePage.stageModeOptions[index].value
            }
        }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: "Recuerda pulsar Aplicar después de elegir el modo. Solo el modo activo vive en memoria."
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
            visible: stagePage.isPetMode
            placeholderText: "Kumo"
        }

        ComboBox {
            id: petCategoryCombo
            Kirigami.FormData.label: "Categoría:"
            visible: stagePage.isPetMode
            Layout.fillWidth: true
            textRole: "label"
            model: stagePage.petCategoryOptions
            onActivated: function(index) {
                stagePage.petCategoryFilter = stagePage.petCategoryOptions[index].value
                const opts = stagePage.petAvatarOptions
                const foundIdx = stagePage.indexOfOption(opts, stagePage.cfg_petAvatarMode, -1)
                if (foundIdx >= 0) {
                    petAvatarCombo.currentIndex = foundIdx
                } else if (opts.length > 0) {
                    petAvatarCombo.currentIndex = 0
                    stagePage.cfg_petAvatarMode = opts[0].value
                }
            }
        }

        ComboBox {
            id: petAvatarCombo
            Kirigami.FormData.label: "Tipo de mascota:"
            visible: stagePage.isPetMode
            Layout.fillWidth: true
            textRole: "label"
            model: stagePage.petAvatarOptions
            onActivated: function(index) {
                stagePage.cfg_petAvatarMode = stagePage.petAvatarOptions[index].value
            }
        }

        // Live Pixel-Art / Avatar Preview inside Config Dialog
        Rectangle {
            Kirigami.FormData.label: "Vista previa:"
            visible: stagePage.isPetMode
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
            text: "Mascota libre por toda la pantalla (sin límite del tamaño del widget)"
        }

        CheckBox {
            id: petOnTopCheck
            visible: stagePage.isPetMode && petFreeRoamCheck.checked
            text: "Mantener mascota siempre visible encima de las ventanas"
        }

        CheckBox {
            id: petWanderCheck
            Kirigami.FormData.label: "Comportamiento:"
            visible: stagePage.isPetMode
            text: "Pasear sola por la zona y hacer expresiones/acciones aleatorias"
        }

        CheckBox {
            id: petHealthCheck
            visible: stagePage.isPetMode
            text: "Reaccionar a la salud del equipo (calor, batería baja, carga alta)"
        }

        CheckBox {
            id: petMusicCheck
            visible: stagePage.isPetMode
            text: "Bailar / ponerse audífonos cuando suena tu reproductor de música"
        }

        CheckBox {
            id: petBubblesCheck
            visible: stagePage.isPetMode
            text: "Mostrar burbujitas discretas de reacción"
        }

        Label {
            visible: stagePage.isPetMode
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            opacity: 0.72
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            text: "Interacciones: arrastra para levantar y lanzar (gravedad + rebote), clic para reacciones variadas, o varios clics seguidos para cosquillas. Si tu widget es muy bajito, estíralo un poco hacia abajo en Modo Edición."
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
            textRole: "label"
            model: stagePage.sourceTypeOptions
            onActivated: function(index) {
                stagePage.cfg_mediaSourceType = stagePage.sourceTypeOptions[index].value
            }
        }

        RowLayout {
            Kirigami.FormData.label: "Archivo:"
            visible: stagePage.isMediaMode && stagePage.cfg_mediaSourceType !== "folder"
            Layout.fillWidth: true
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
            textRole: "label"
            model: stagePage.fitModeOptions
            onActivated: function(index) {
                stagePage.cfg_mediaFitMode = stagePage.fitModeOptions[index].value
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
                Layout.preferredWidth: 180
            }

            Label {
                text: Math.round(mediaOpacitySlider.value * 100) + "%"
                Layout.minimumWidth: 42
            }
        }

        CheckBox {
            id: pauseBatteryCheck
            Kirigami.FormData.label: "Ahorro de energía:"
            visible: stagePage.isMediaMode
            text: "Pausar automáticamente GIFs y videos al usar batería"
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
                Layout.preferredWidth: 180
            }

            Label {
                text: Math.round(mediaVolumeSlider.value * 100) + "%"
                Layout.minimumWidth: 42
            }
        }
    }
}
