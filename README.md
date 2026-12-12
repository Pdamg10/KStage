# KStage — Interactive Desktop Widget (KDE Plasma 6 & Windows)

**KStage** (`org.pham.widget`) es un widget de escritorio transparente, modular y ultra-ligero disponible para **KDE Plasma 6 (Wayland & X11)** y **Windows 10/11 (PyQt6)**. Combina reloj y fecha totalmente personalizables, telemetría discreta del equipo, controles nativos de música (MPRIS2 en Linux / SMTC en Windows) y un escenario interactivo *lazy-loaded* que alterna en 1 clic entre una **mascota pixel-art interactiva (44 personajes)** o un **reproductor multimedia (imágenes, GIFs, WebP y videos)**.

Diseñado bajo el principio **`Idle = 0 FPS`**: solo el módulo activo vive en memoria (`Loader`), y cuando nada se mueve el consumo de CPU/GPU tiende a cero.

---

## Características principales

### Reloj, Fecha y Personalización Total
- Formato 12h/24h, segundos opcionales (cuando están desactivados, el temporizador se alinea al minuto exacto para despertar solo 1 vez/minuto), día de la semana, múltiples formatos de fecha y subtítulo opcional.
- **Tipografía dual:** selector independiente para la fuente del reloj y la fuente secundaria de interfaz usando todas las fuentes instaladas en el sistema.
- **Colores independientes para TODAS las letras:** 6 capas configurables (hora, día/fecha, saludo y AM/PM, texto de salud, música/burbujas y acento) con **14 paletas completas** (incluyendo temas oscuros para fondos claros), **16 muestras rápidas**, selector nativo `ColorDialog` y vista previa en vivo.
- Fondo transparente sin marco (`NoBackground`), cristal suave o tarjeta oscura con opacidad y bordes redondeados ajustables.

### Mascota Interactiva (44 personajes Pixel-Art + Kumo + Sprites personalizados)
- **Catálogo extensible 100% offline** con filtro por categoría y vista previa en vivo:
  - **Animales (14):** Gato, Gato Negro, Perrito Shiba, Zorro, Conejo, Panda, Rana, Pingüino, Búho, Dragón, Hámster, Patito, Murciélago, Ajolote.
  - **Anime (8):** Susuwatari, Kitsune Blanco, Totoro, Calcifer, Pochita, Hatsune Miku, Nezuko, Sin Cara (Kaonashi).
  - **Gaming (8):** The Knight (Hollow Knight), Kirby, Pikachu, Sans (Undertale), Creeper (Minecraft), Sonic, Super Champiñón (Mario), Fresa Alada (Celeste).
  - **Fantasía (8):** Gatito Bruja, Slime Mágico (hereda tu color de acento), Fénix Bebé, Fantasmita, Vivi (Mago Negro), Unicornio Bebé, Hadita Luminosa, Cofre Mímico.
  - **Cine y Series (6):** Grogu (Baby Yoda), Stitch, WALL·E, Tripulante (Among Us), Chimuelo (Toothless), Baymax.
  - Además: **Kumo** (espíritu nube vectorial nativo) o cualquier **imagen/GIF/WebP personalizado**.
- **Libertad total en toda la pantalla (KDE Wayland/X11 & Windows):** la mascota vive en su propia ventana transparente independiente (`org.kde.layershell` en Plasma 6 / overlay frameless en Windows) para que puedas agarrarla, lanzarla y verla pasear por **todo tu monitor** (rebotando en los bordes reales y aterrizando sobre tu barra de tareas) sin tener que agrandar el widget del reloj. Opcionalmente puedes elegir si va siempre encima de ventanas o volver a meterla dentro de la caja del widget.
- **Física e interacción (`Idle = 0 FPS`):** arrastra para levantar y lanzar con gravedad, rebote y burbuja **`"¡plop!"` instantánea** al primer contacto con el piso; clic para **12 reacciones variadas**, clics rápidos para cosquillas, y paseo autónomo por toda la pantalla con salticos y **13 acciones espontáneas**.
- **Baile pixel-art 1:1 con música:** al reproducir música, tu mascota se pone audífonos con **4 notas musicales flotantes** y combina paseos y expresiones aleatorias con **ráfagas de baile en pixel-art puro** de 4 pasos distintos (*side-step shuffle*, giro con saltito, *disco paw wave* y doble salto).
- **Modo Video con tablet pixel-art:** al detectar un video por MPRIS2 (YouTube, Twitch, Netflix, anime en navegador, VLC, mpv, Haruna, etc.), la mascota se sienta tranquila sosteniendo una **tablet pixel-art `1:1`** con patitas de su propio color mientras reproduce **3 mini-animaciones 8-bit** (plataformas, cohete espacial y atardecer en el mar).
- **19 estados y expresiones en pixel-art 1:1 puro** (cero *mixels*, contraste automático de ojos, burbuja retro): feliz, enamorada (`♥`), guiño (`;)`), lengüita (`:P`), gafas (`B)`), estrellitas, curiosa (`?`), sorprendida (`!?`), tímida (`///`), enojada, presumida, mareada, sueño (`zZz`), calor, carga alta, modo baile con audífonos y modo tablet viendo video.

### Salud Discreta del Equipo
- Sensores nativos de KDE (`org.kde.ksysguard.sensors` + `org.kde.plasma.private.battery`): **CPU**, **RAM**, **Temperatura CPU** y **Batería** (compatible con laptops y PCs de escritorio).
- **Cero ruido visual:** oculta en reposo por defecto (`smart`); asoma brevemente al pasar el cursor, de forma periódica o si se cruza un umbral de alerta (y hace reaccionar a tu mascota si lo activas).

### Barra de Música MPRIS2 / SMTC + Escenario Multimedia
- **MPRIS2 por eventos (Linux) / SMTC (Windows):** compatible con Spotify, YouTube/navegador, Elisa, VLC, mpv, Haruna, Rhythmbox o cualquier reproductor favorito configurable, con **detección automática música vs. video** en KDE Plasma 6 para alternar entre baile y tablet en la mascota.
- **Personalización completa del reproductor:** 4 estilos visuales (**Tarjeta clásica**, **Píldora compacta**, **Flotante transparente** y **Vinilo giratorio**), 3 tamaños (`compact` / `normal` / `large`), 3 ubicaciones (`above_clock` / `below_clock` / `bottom`), 3 formas de carátula (`rounded` / `circle` / `square`), ancho máximo, opacidad, redondeo, colores propios de tarjeta y acento, barra de progreso interactiva (clic para adelantar en Linux), rueda de volumen y toggles granulares (carátula, artista, álbum, etiqueta del reproductor y controles).
- **Modo Media (`Image`, `AnimatedImage`, `QtMultimedia`):** archivo único o carpeta completa con botones `⏮ ⏯ 🔇 ⏭` al pasar el cursor y **pausa automática al usar batería**.
- **Barra flotante de cambio rápido:** pasa el cursor por el widget para alternar en 1 clic entre `🕒 Reloj · 🐾 Mascota · 🎬 Media` descargando instantáneamente los módulos inactivos.

---

## Requisitos

- **KDE Plasma 6.0+** (Wayland o X11)
- **Qt 6** (`qt6-declarative`, `qt6-multimedia`)
- **KDE System Monitor sensors** (`libksysguard`, `ksystemstats` — incluidos por defecto en Plasma 6)

> No requiere `QtWebEngine`, Electron ni procesos en segundo plano.

---

## Instalación en KDE Plasma 6 (Linux)

### Opción 1 — Instalación en 1 comando (desde el repositorio)
```bash
./install.sh
```

### Opción 2 — Desde un archivo `.plasmoid` descargado
```bash
kpackagetool6 -t Plasma/Applet -i org.pham.widget-v0.9.3.plasmoid
```
*(Si ya tenías una versión anterior, usa `-u` en lugar de `-i`.)*

### Opción 3 — Desde la interfaz de KDE Plasma 6
1. Clic derecho en el escritorio → **Entrar en modo de edición** → **Añadir o gestionar elementos gráficos**.
2. Pulsa **Obtener nuevos… → Instalar elemento gráfico desde archivo local…** y selecciona el archivo `.plasmoid`.
3. Arrastra **KStage** a tu escritorio y ajústalo al tamaño que quieras.

---

## Instalación en Windows 10 / 11

### Opción 1 — Ejecutable directo (sin instalar Python)
1. Descarga **`KStage-Windows.exe`** desde la sección [**Releases**](https://github.com/Pdamg10/KStage/releases).
2. Haz doble clic en `KStage-Windows.exe`: aparece transparente en tu escritorio y con un icono en la bandeja del sistema (System Tray).
3. Haz **clic derecho** sobre el widget o el icono de la bandeja para **Configurar**, **Bloquear posición** o activar **Iniciar con Windows**.

### Opción 2 — Ejecutar o compilar desde el código fuente
```bat
cd windows
pip install -r requirements.txt
python main.py
```
Para compilar tu propio `.exe` local en Windows:
```bat
windows\build.bat
```
*(El ejecutable se compila también automáticamente en GitHub Actions mediante `.github/workflows/build-windows.yml` en cada release `v*`.)*

### Probar aislado antes de añadirlo al escritorio
```bash
plasmawindowed org.pham.widget
```

### Desinstalar
```bash
kpackagetool6 -t Plasma/Applet -r org.pham.widget
```

---

## Empaquetar para distribución (KDE Store / GitHub Releases)

```bash
./scripts/build-plasmoid.sh
```
Esto valida todos los archivos QML con `qmllint` y genera un paquete limpio en `dist/org.pham.widget-v*.plasmoid` listo para subir a **KDE Store / Pling** o **GitHub Releases**.

---

## Estructura aislada (Linux vs. Windows)

Para evitar colisiones y asegurar que modificar una plataforma nunca rompa la otra, ambas ediciones están **100% desacopladas**:
- **KDE Plasma 6 (Linux):** `metadata.json`, `contents/`, `install.sh` y `scripts/build-plasmoid.sh`.
- **Windows 10/11 (PyQt6):** completamente autocontenido dentro de [`windows/`](windows/) con su propio catálogo independiente [`windows/pets_catalog.json`](windows/pets_catalog.json), [`windows/build.bat`](windows/build.bat) y workflow [`.github/workflows/build-windows.yml`](.github/workflows/build-windows.yml) (cero dependencias cruzadas hacia `contents/`).

---

## Contribuir nuevos personajes Pixel-Art

El catálogo de KDE Plasma 6 vive en [`contents/ui/stages/pixelPets.js`](contents/ui/stages/pixelPets.js) y el catálogo independiente de Windows vive en [`windows/pets_catalog.json`](windows/pets_catalog.json). Para añadir un personaje nuevo, agrega un objeto con:
- `id` único, `name`, `category` (`"Animales"`, `"Anime"`, `"Gaming"`, `"Fantasía"` o `"Cine y Series"`).
- `palette`: mapa de caracteres a colores hex (`"ACCENT"` hereda el color de acento del widget).
- `eyes`: coordenadas `[x, y]` exactas sobre los píxeles `'e'` del sprite.
- `blush`: coordenadas `[x, y]` de las mejillas.
- `grid`: 16 filas exactas de 16 caracteres.

---

## Licencia

Distribuido bajo licencia [MIT](LICENSE) — © 2026 Pham (`Pdamg10`).
