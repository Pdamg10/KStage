"""Native Qt6 tabbed Configuration Dialog for KStage Windows (full parity with KDE Plasma 6)."""

from __future__ import annotations

from typing import Any

from PyQt6.QtCore import Qt, pyqtSignal
from PyQt6.QtGui import QColor, QFontDatabase
from PyQt6.QtWidgets import (
    QCheckBox,
    QColorDialog,
    QComboBox,
    QDialog,
    QDialogButtonBox,
    QFileDialog,
    QFormLayout,
    QGridLayout,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QPushButton,
    QScrollArea,
    QSlider,
    QSpinBox,
    QTabWidget,
    QVBoxLayout,
    QWidget,
)

from config_store import safe_hex
from pets_loader import get_pet_by_id, list_categories, list_pet_options
from pixel_pet_canvas import PetPreviewWidget

_FONT_FAMILIES_CACHE: list[str] | None = None


def _get_font_families() -> list[str]:
    global _FONT_FAMILIES_CACHE
    if _FONT_FAMILIES_CACHE is None:
        _FONT_FAMILIES_CACHE = sorted(QFontDatabase.families())
    return _FONT_FAMILIES_CACHE

COLOR_PRESETS = [
    ("Lavanda", "#f8fafc", "#e9d5ff", "#c4b5fd", "#f1f5f9", "#f8fafc", "#c4b5fd"),
    ("Cian Neón", "#f0f9ff", "#bae6fd", "#67e8f9", "#e0f2fe", "#f0f9ff", "#67e8f9"),
    ("Rosa Sakura", "#fff1f2", "#fecdd3", "#fda4af", "#ffe4e6", "#fff1f2", "#fda4af"),
    ("Ámbar Dorado", "#fffbeb", "#fde68a", "#fcd34d", "#fef3c7", "#fffbeb", "#fcd34d"),
    ("Esmeralda", "#ecfdf5", "#a7f3d0", "#6ee7b7", "#d1fae5", "#ecfdf5", "#6ee7b7"),
    ("Coral Sunset", "#fff7ed", "#fed7aa", "#fb923c", "#ffedd5", "#fff7ed", "#fb923c"),
    ("Cyber Magenta", "#fdf4ff", "#f5d0fe", "#f0abfc", "#fae8ff", "#fdf4ff", "#e879f9"),
    ("Azul Hielo", "#eff6ff", "#bfdbfe", "#93c5fd", "#dbeafe", "#eff6ff", "#60a5fa"),
    ("Menta Pastel", "#f0fdfa", "#99f6e4", "#5eead4", "#ccfbf1", "#f0fdfa", "#2dd4bf"),
    ("Rubí Carmesí", "#fef2f2", "#fecaca", "#fca5a5", "#fee2e2", "#fef2f2", "#f87171"),
    ("Crema Vintage", "#fefce8", "#fde68a", "#f59e0b", "#fef9c3", "#fefce8", "#f59e0b"),
    ("Blanco Puro", "#ffffff", "#e2e8f0", "#cbd5e1", "#f1f5f9", "#ffffff", "#e2e8f0"),
    ("Obsidiana (claros)", "#1e1b2e", "#4c1d95", "#7c3aed", "#312e81", "#1e1b2e", "#7c3aed"),
    ("Tinta Carbón (claros)", "#18181b", "#3f3f46", "#0284c7", "#27272a", "#18181b", "#0284c7"),
]

QUICK_SWATCHES = [
    "#ffffff", "#f8fafc", "#fef3c7", "#fecdd3",
    "#e9d5ff", "#c4b5fd", "#a78bfa", "#f0abfc",
    "#fb7185", "#fb923c", "#fcd34d", "#6ee7b7",
    "#5eead4", "#67e8f9", "#60a5fa", "#1e1b2e",
]


class _FocusLineEdit(QLineEdit):
    focused_in = pyqtSignal()

    def focusInEvent(self, event) -> None:
        self.focused_in.emit()
        super().focusInEvent(event)


class _ColorRow(QWidget):
    changed = pyqtSignal()
    focused = pyqtSignal(str)

    def __init__(self, key: str, fallback: str, placeholder: str, allow_reset: bool = True, parent=None) -> None:
        super().__init__(parent)
        self.key = key
        self.fallback = fallback
        row = QHBoxLayout(self)
        row.setContentsMargins(0, 0, 0, 0)
        row.setSpacing(6)

        self.swatch = QPushButton("", self)
        self.swatch.setFixedSize(26, 24)
        self.swatch.setCursor(Qt.CursorShape.PointingHandCursor)
        self.swatch.clicked.connect(self._pick_color)

        self.edit = _FocusLineEdit(self)
        self.edit.setPlaceholderText(placeholder)
        self.edit.setFixedWidth(120)
        self.edit.textChanged.connect(self._on_text)
        self.edit.focused_in.connect(lambda: self.focused.emit(self.key))

        self.pick_btn = QPushButton("Elegir", self)
        self.pick_btn.clicked.connect(self._pick_color)

        row.addWidget(self.swatch)
        row.addWidget(self.edit)
        row.addWidget(self.pick_btn)

        self.reset_btn = QPushButton("↺", self)
        self.reset_btn.setFixedWidth(28)
        self.reset_btn.setToolTip("Heredar color base")
        self.reset_btn.setVisible(allow_reset)
        self.reset_btn.clicked.connect(lambda: self.edit.setText(""))
        row.addWidget(self.reset_btn)
        row.addStretch(1)
        self._refresh_swatch()

    def value(self) -> str:
        return self.edit.text().strip()

    def set_value(self, val: str) -> None:
        self.edit.setText(val or "")
        self._refresh_swatch()

    def _on_text(self) -> None:
        self.focused.emit(self.key)
        self._refresh_swatch()
        self.changed.emit()

    def _refresh_swatch(self) -> None:
        col = safe_hex(self.edit.text(), self.fallback)
        self.swatch.setStyleSheet(f"background-color: {col}; border: 1px solid #64748b; border-radius: 5px;")

    def _pick_color(self) -> None:
        self.focused.emit(self.key)
        init = QColor(safe_hex(self.edit.text(), self.fallback))
        chosen = QColorDialog.getColor(init, self, "Elegir color")
        if chosen.isValid():
            self.edit.setText(chosen.name())


class ConfigDialog(QDialog):
    config_applied = pyqtSignal(dict)

    def __init__(self, cfg: dict[str, Any], parent: QWidget | None = None) -> None:
        super().__init__(parent)
        self.setWindowTitle("Configurar KStage")
        self.resize(560, 620)
        self._cfg = dict(cfg)
        self._active_color_key = "text"

        main_layout = QVBoxLayout(self)
        self.tabs = QTabWidget(self)
        main_layout.addWidget(self.tabs, 1)

        self._build_clock_tab()
        self._build_appearance_tab()
        self._build_health_tab()
        self._build_stage_tab()
        self._build_music_tab()

        buttons = QDialogButtonBox(
            QDialogButtonBox.StandardButton.Ok
            | QDialogButtonBox.StandardButton.Apply
            | QDialogButtonBox.StandardButton.Cancel,
            self,
        )
        buttons.accepted.connect(self._on_ok)
        buttons.rejected.connect(self.reject)
        apply_btn = buttons.button(QDialogButtonBox.StandardButton.Apply)
        if apply_btn:
            apply_btn.clicked.connect(self._emit_apply)
        main_layout.addWidget(buttons)

        self._load_into_ui()

    def _wrap_scroll(self, inner: QWidget) -> QScrollArea:
        sc = QScrollArea(self)
        sc.setWidgetResizable(True)
        sc.setFrameShape(QScrollArea.Shape.NoFrame)
        sc.setWidget(inner)
        return sc

    def _set_combo_by_data(self, combo: QComboBox, value: Any, fallback: int = 0) -> None:
        idx = combo.findData(value)
        combo.setCurrentIndex(idx if idx >= 0 else fallback)

    # --- TAB 1: CLOCK ---
    def _build_clock_tab(self) -> None:
        w = QWidget()
        form = QFormLayout(w)

        self.show_clock_chk = QCheckBox("Mostrar reloj y fecha")
        self.use_24h_chk = QCheckBox("Usar formato de 24 horas")
        self.show_sec_chk = QCheckBox("Mostrar segundos (actualiza cada 1 s)")
        self.show_weekday_chk = QCheckBox("Mostrar día de la semana")
        self.show_date_chk = QCheckBox("Mostrar fecha")

        self.date_fmt_combo = QComboBox()
        for lbl, val in (
            ("9 de diciembre", "d 'de' MMMM"),
            ("9 de diciembre de 2026", "d 'de' MMMM 'de' yyyy"),
            ("9 dic 2026", "d MMM yyyy"),
            ("09/12/2026", "dd/MM/yyyy"),
            ("2026-12-09", "yyyy-MM-dd"),
        ):
            self.date_fmt_combo.addItem(lbl, val)

        self.align_combo = QComboBox()
        for lbl, val in (("Izquierda", "left"), ("Centro", "center"), ("Derecha", "right")):
            self.align_combo.addItem(lbl, val)

        self.clock_font_combo = QComboBox()
        self.clock_font_combo.addItem("Fuente del sistema (predeterminada)", "")
        for fam in _get_font_families():
            self.clock_font_combo.addItem(fam, fam)

        self.clock_size_spin = QSpinBox()
        self.clock_size_spin.setRange(18, 140)
        self.date_size_spin = QSpinBox()
        self.date_size_spin.setRange(9, 48)

        self.weight_combo = QComboBox()
        for lbl, val in (
            ("Ligera (Light)", "light"),
            ("Normal", "normal"),
            ("Semi-negrita", "demibold"),
            ("Negrita (Bold)", "bold"),
        ):
            self.weight_combo.addItem(lbl, val)

        self.greeting_edit = QLineEdit()
        self.greeting_edit.setPlaceholderText("Ej. En foco · Windows")

        form.addRow("Visibilidad:", self.show_clock_chk)
        form.addRow("", self.use_24h_chk)
        form.addRow("", self.show_sec_chk)
        form.addRow("", self.show_weekday_chk)
        form.addRow("", self.show_date_chk)
        form.addRow("Formato de fecha:", self.date_fmt_combo)
        form.addRow("Alineación:", self.align_combo)
        form.addRow("Fuente de la hora:", self.clock_font_combo)
        form.addRow("Tamaño de hora:", self.clock_size_spin)
        form.addRow("Tamaño de fecha:", self.date_size_spin)
        form.addRow("Grosor de hora:", self.weight_combo)
        form.addRow("Subtítulo opcional:", self.greeting_edit)

        self.tabs.addTab(self._wrap_scroll(w), "Reloj y Fecha")

    # --- TAB 2: APPEARANCE & ALL-TEXT COLORS ---
    def _build_appearance_tab(self) -> None:
        w = QWidget()
        form = QFormLayout(w)

        self.backdrop_combo = QComboBox()
        for lbl, val in (
            ("Transparente (sin fondo)", "none"),
            ("Cristal suave (borde sutil)", "glass"),
            ("Tarjeta oscura", "tinted"),
        ):
            self.backdrop_combo.addItem(lbl, val)

        self.backdrop_opacity_slider = QSlider(Qt.Orientation.Horizontal)
        self.backdrop_opacity_slider.setRange(8, 80)
        self.backdrop_radius_spin = QSpinBox()
        self.backdrop_radius_spin.setRange(0, 48)

        self.clock_pos_combo = QComboBox()
        for lbl, val in (
            ("Arriba (escenario debajo)", "top"),
            ("Centro", "center"),
            ("Abajo (escenario encima)", "bottom"),
        ):
            self.clock_pos_combo.addItem(lbl, val)

        self.quick_bar_chk = QCheckBox("Mostrar barra rápida al pasar el cursor (Reloj · Mascota · Media)")
        self.locked_chk = QCheckBox("Bloquear posición del widget en el escritorio")
        self.bottom_chk = QCheckBox("Mantener detrás de otras ventanas (como widget de escritorio)")
        self.autostart_chk = QCheckBox("Iniciar KStage automáticamente con Windows")

        self.ui_font_combo = QComboBox()
        self.ui_font_combo.addItem("Misma del reloj / sistema", "")
        for fam in _get_font_families():
            self.ui_font_combo.addItem(fam, fam)

        # Palettes grid (14 curated themes)
        pal_box = QWidget()
        pal_grid = QGridLayout(pal_box)
        pal_grid.setContentsMargins(0, 0, 0, 0)
        pal_grid.setSpacing(4)
        for idx, preset in enumerate(COLOR_PRESETS):
            name, t_c, d_c, g_c, h_c, m_c, a_c = preset
            btn = QPushButton(name)
            btn.setCursor(Qt.CursorShape.PointingHandCursor)
            btn.setStyleSheet(f"border-left: 6px solid {a_c}; padding: 3px 6px; text-align: left;")
            btn.clicked.connect(
                lambda _=False, tc=t_c, dc=d_c, gc=g_c, hc=h_c, mc=m_c, ac=a_c: self._apply_palette(tc, dc, gc, hc, mc, ac)
            )
            pal_grid.addWidget(btn, idx // 3, idx % 3)

        # 16 Quick swatches in a clean 2x8 grid (never overflows on 125%/150% Windows DPI!)
        sw_box = QWidget()
        sw_grid = QGridLayout(sw_box)
        sw_grid.setContentsMargins(0, 0, 0, 0)
        sw_grid.setSpacing(4)
        for idx, hx in enumerate(QUICK_SWATCHES):
            sb = QPushButton("")
            sb.setFixedSize(22, 22)
            sb.setCursor(Qt.CursorShape.PointingHandCursor)
            sb.setStyleSheet(f"background-color: {hx}; border: 1px solid #64748b; border-radius: 4px;")
            sb.clicked.connect(lambda _=False, col=hx: self._apply_quick_swatch(col))
            sw_grid.addWidget(sb, idx // 8, idx % 8)
        sw_grid.setColumnStretch(8, 1)

        self.color_rows: dict[str, _ColorRow] = {
            "text": _ColorRow("text", "#f8fafc", "#f8fafc", allow_reset=False),
            "date": _ColorRow("date", "#f8fafc", "Heredar principal"),
            "greeting": _ColorRow("greeting", "#c4b5fd", "Heredar acento"),
            "health": _ColorRow("health", "#f8fafc", "Heredar principal"),
            "music": _ColorRow("music", "#f8fafc", "Heredar principal"),
            "accent": _ColorRow("accent", "#c4b5fd", "#c4b5fd", allow_reset=False),
        }
        for cr in self.color_rows.values():
            cr.focused.connect(self._set_active_color_key)

        self.shadow_chk = QCheckBox("Sombra sutil bajo el texto para mejor legibilidad")

        form.addRow("Fondo del widget:", self.backdrop_combo)
        form.addRow("Opacidad del fondo:", self.backdrop_opacity_slider)
        form.addRow("Redondeo de bordes:", self.backdrop_radius_spin)
        form.addRow("Posición del reloj:", self.clock_pos_combo)
        form.addRow("Cambio rápido:", self.quick_bar_chk)
        form.addRow("Escritorio:", self.locked_chk)
        form.addRow("", self.bottom_chk)
        form.addRow("", self.autostart_chk)
        form.addRow("Fuente secundaria:", self.ui_font_combo)
        form.addRow("Paletas completas:", pal_box)
        form.addRow("Muestras rápidas:", sw_box)
        form.addRow("Hora (principal):", self.color_rows["text"])
        form.addRow("Día y fecha:", self.color_rows["date"])
        form.addRow("Saludo y AM/PM:", self.color_rows["greeting"])
        form.addRow("Texto de Salud:", self.color_rows["health"])
        form.addRow("Música y burbujas:", self.color_rows["music"])
        form.addRow("Acento y notas:", self.color_rows["accent"])
        form.addRow("Legibilidad:", self.shadow_chk)

        self.tabs.addTab(self._wrap_scroll(w), "Apariencia")

    def _set_active_color_key(self, key: str) -> None:
        self._active_color_key = key

    def _apply_quick_swatch(self, hex_col: str) -> None:
        row = self.color_rows.get(self._active_color_key)
        if row:
            row.set_value(hex_col)

    def _apply_palette(self, tc: str, dc: str, gc: str, hc: str, mc: str, ac: str) -> None:
        self.color_rows["text"].set_value(tc)
        self.color_rows["date"].set_value(dc)
        self.color_rows["greeting"].set_value(gc)
        self.color_rows["health"].set_value(hc)
        self.color_rows["music"].set_value(mc)
        self.color_rows["accent"].set_value(ac)

    # --- TAB 3: HEALTH ---
    def _build_health_tab(self) -> None:
        w = QWidget()
        form = QFormLayout(w)

        self.health_mode_combo = QComboBox()
        for lbl, val in (
            ("Inteligente (oculto; asoma periódicamente, en hover o alerta)", "smart"),
            ("Solo al pasar el mouse y alertas", "hover"),
            ("Siempre visible (píldora sutil)", "subtle"),
            ("Desactivado (0% sensores)", "off"),
        ):
            self.health_mode_combo.addItem(lbl, val)

        self.show_cpu_chk = QCheckBox("CPU (%)")
        self.show_ram_chk = QCheckBox("Memoria RAM (%)")
        self.show_temp_chk = QCheckBox("Temperatura CPU (°C)")
        self.show_bat_chk = QCheckBox("Batería y estado de carga (%)")

        self.poll_spin = QSpinBox()
        self.poll_spin.setRange(3, 30)
        self.peek_min_spin = QSpinBox()
        self.peek_min_spin.setRange(1, 60)
        self.peek_sec_spin = QSpinBox()
        self.peek_sec_spin.setRange(3, 25)

        self.temp_alert_spin = QSpinBox()
        self.temp_alert_spin.setRange(55, 100)
        self.cpu_alert_spin = QSpinBox()
        self.cpu_alert_spin.setRange(50, 100)
        self.ram_alert_spin = QSpinBox()
        self.ram_alert_spin.setRange(50, 99)
        self.bat_alert_spin = QSpinBox()
        self.bat_alert_spin.setRange(5, 50)

        form.addRow("Comportamiento:", self.health_mode_combo)
        form.addRow("Sensores:", self.show_cpu_chk)
        form.addRow("", self.show_ram_chk)
        form.addRow("", self.show_temp_chk)
        form.addRow("", self.show_bat_chk)
        form.addRow("Lectura (seg):", self.poll_spin)
        form.addRow("Asomo cada (min):", self.peek_min_spin)
        form.addRow("Duración asomo (seg):", self.peek_sec_spin)
        form.addRow("Alerta temp (°C):", self.temp_alert_spin)
        form.addRow("Alerta CPU (%):", self.cpu_alert_spin)
        form.addRow("Alerta RAM (%):", self.ram_alert_spin)
        form.addRow("Alerta batería (%):", self.bat_alert_spin)

        self.tabs.addTab(self._wrap_scroll(w), "Salud del Equipo")

    # --- TAB 4: STAGE (PET & MEDIA) ---
    def _build_stage_tab(self) -> None:
        w = QWidget()
        form = QFormLayout(w)

        self.stage_mode_combo = QComboBox()
        for lbl, val in (
            ("Solo reloj (0 MB escenario)", "none"),
            ("Mascota interactiva (44 personajes + Kumo)", "pet"),
            ("Media (Imagen / GIF / Video)", "media"),
        ):
            self.stage_mode_combo.addItem(lbl, val)

        self.pet_name_edit = QLineEdit()
        self.pet_cat_combo = QComboBox()
        for lbl, val in list_categories():
            self.pet_cat_combo.addItem(lbl, val)
        self.pet_cat_combo.currentIndexChanged.connect(self._refresh_pet_options)

        self.pet_avatar_combo = QComboBox()
        self.pet_avatar_combo.currentIndexChanged.connect(self._update_pet_preview)

        # Live preview card
        prev_box = QWidget()
        prev_row = QHBoxLayout(prev_box)
        prev_row.setContentsMargins(8, 6, 8, 6)
        self.pet_preview = PetPreviewWidget(prev_box)
        self.pet_preview_label = QLabel("")
        self.pet_preview_label.setWordWrap(True)
        prev_box.setStyleSheet("background: #141624; color: #f8fafc; border-radius: 10px;")
        prev_row.addWidget(self.pet_preview)
        prev_row.addWidget(self.pet_preview_label, 1)

        # Custom pet sprite picker
        pet_file_box = QWidget()
        pf_row = QHBoxLayout(pet_file_box)
        pf_row.setContentsMargins(0, 0, 0, 0)
        self.pet_custom_edit = QLineEdit()
        self.pet_custom_edit.setPlaceholderText("Ruta a tu PNG / GIF / WebP")
        pf_btn = QPushButton("Elegir...")
        pf_btn.clicked.connect(self._pick_pet_file)
        pf_row.addWidget(self.pet_custom_edit, 1)
        pf_row.addWidget(pf_btn)

        self.pet_size_spin = QSpinBox()
        self.pet_size_spin.setRange(52, 180)
        self.pet_free_roam_chk = QCheckBox("Mascota libre por toda la pantalla (sin límite del widget)")
        self.pet_on_top_chk = QCheckBox("Mantener mascota siempre visible encima de las ventanas")
        self.pet_wander_chk = QCheckBox("Pasear sola por la zona y hacer expresiones aleatorias")
        self.pet_health_chk = QCheckBox("Reaccionar a la salud del equipo (calor, batería, carga)")
        self.pet_music_chk = QCheckBox("Bailar con música y ver tablet con videos")
        self.pet_bubbles_chk = QCheckBox("Mostrar burbujitas discretas de reacción")

        # Media controls
        self.media_src_combo = QComboBox()
        self.media_src_combo.addItem("Un solo archivo (imagen, GIF o video)", "file")
        self.media_src_combo.addItem("Carpeta completa (cambiar con ⏮ / ⏭)", "folder")

        media_file_box = QWidget()
        mf_row = QHBoxLayout(media_file_box)
        mf_row.setContentsMargins(0, 0, 0, 0)
        self.media_file_edit = QLineEdit()
        mf_btn = QPushButton("Elegir...")
        mf_btn.clicked.connect(self._pick_media_file)
        mf_row.addWidget(self.media_file_edit, 1)
        mf_row.addWidget(mf_btn)

        media_dir_box = QWidget()
        md_row = QHBoxLayout(media_dir_box)
        md_row.setContentsMargins(0, 0, 0, 0)
        self.media_dir_edit = QLineEdit()
        md_btn = QPushButton("Elegir...")
        md_btn.clicked.connect(self._pick_media_dir)
        md_row.addWidget(self.media_dir_edit, 1)
        md_row.addWidget(md_btn)

        self.media_fit_combo = QComboBox()
        self.media_fit_combo.addItem("Ajustar completo (sin recortar)", "contain")
        self.media_fit_combo.addItem("Llenar marco (recorte suave)", "cover")

        self.media_pause_bat_chk = QCheckBox("Pausar automáticamente GIFs y videos al usar batería")
        self.media_muted_chk = QCheckBox("Silenciar videos por defecto")

        self._stage_form = form
        self._pet_file_box = pet_file_box
        self._prev_box = prev_box
        self._media_file_box = media_file_box
        self._media_dir_box = media_dir_box

        form.addRow("Modo del escenario:", self.stage_mode_combo)
        form.addRow("Nombre mascota:", self.pet_name_edit)
        form.addRow("Categoría:", self.pet_cat_combo)
        form.addRow("Personaje:", self.pet_avatar_combo)
        form.addRow("Vista previa:", prev_box)
        form.addRow("Sprite / GIF:", pet_file_box)
        form.addRow("Tamaño (px):", self.pet_size_spin)
        form.addRow("Libertad en pantalla:", self.pet_free_roam_chk)
        form.addRow("", self.pet_on_top_chk)
        form.addRow("Comportamiento:", self.pet_wander_chk)
        form.addRow("", self.pet_health_chk)
        form.addRow("", self.pet_music_chk)
        form.addRow("", self.pet_bubbles_chk)
        form.addRow("Origen Media:", self.media_src_combo)
        form.addRow("Archivo Media:", media_file_box)
        form.addRow("Carpeta Media:", media_dir_box)
        form.addRow("Encuadre Media:", self.media_fit_combo)
        form.addRow("Energía Media:", self.media_pause_bat_chk)
        form.addRow("Audio Video:", self.media_muted_chk)

        self.stage_mode_combo.currentIndexChanged.connect(self._sync_stage_visibility)
        self.pet_avatar_combo.currentIndexChanged.connect(self._sync_stage_visibility)
        self.pet_free_roam_chk.toggled.connect(self._sync_stage_visibility)
        self.media_src_combo.currentIndexChanged.connect(self._sync_stage_visibility)

        self.tabs.addTab(self._wrap_scroll(w), "Escenario y Media")

    def _sync_stage_visibility(self) -> None:
        if not hasattr(self, "_stage_form"):
            return
        mode = self.stage_mode_combo.currentData() or "none"
        is_pet = mode == "pet"
        is_media = mode == "media"
        is_custom_pet = is_pet and (self.pet_avatar_combo.currentData() == "custom")
        is_free_roam = is_pet and self.pet_free_roam_chk.isChecked()
        is_folder_media = is_media and (self.media_src_combo.currentData() == "folder")

        for w in (
            self.pet_name_edit, self.pet_cat_combo, self.pet_avatar_combo,
            self._prev_box, self.pet_size_spin, self.pet_free_roam_chk,
            self.pet_wander_chk, self.pet_health_chk, self.pet_music_chk, self.pet_bubbles_chk,
        ):
            self._stage_form.setRowVisible(w, is_pet)
        self._stage_form.setRowVisible(self._pet_file_box, is_custom_pet)
        self._stage_form.setRowVisible(self.pet_on_top_chk, is_free_roam)

        for w in (self.media_src_combo, self.media_fit_combo, self.media_pause_bat_chk, self.media_muted_chk):
            self._stage_form.setRowVisible(w, is_media)
        self._stage_form.setRowVisible(self._media_file_box, is_media and not is_folder_media)
        self._stage_form.setRowVisible(self._media_dir_box, is_folder_media)

    def _refresh_pet_options(self) -> None:
        cat = self.pet_cat_combo.currentData() or "all"
        prev_val = self.pet_avatar_combo.currentData() or self._cfg.get("petAvatarMode", "cat")
        self.pet_avatar_combo.blockSignals(True)
        self.pet_avatar_combo.clear()
        for lbl, val in list_pet_options(cat):
            self.pet_avatar_combo.addItem(lbl, val)
        self._set_combo_by_data(self.pet_avatar_combo, prev_val, 0)
        self.pet_avatar_combo.blockSignals(False)
        self._update_pet_preview()

    def _update_pet_preview(self) -> None:
        mode = self.pet_avatar_combo.currentData() or "cat"
        accent = safe_hex(self.color_rows["accent"].value(), "#c4b5fd") if hasattr(self, "color_rows") else "#c4b5fd"
        self.pet_preview.set_avatar(mode, accent)
        if mode == "kumo":
            self.pet_preview_label.setText("<b>Kumo</b><br/>Nube nativa (vector)")
        elif mode == "custom":
            self.pet_preview_label.setText("<b>Personalizado</b><br/>Imagen o GIF propio")
        else:
            p = get_pet_by_id(mode)
            self.pet_preview_label.setText(f"<b>{p['name']}</b><br/>{p['category']} · Pixel Art 1:1")

    def _pick_pet_file(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            self, "Elegir imagen o GIF para tu mascota", "", "Imágenes y GIF (*.png *.webp *.gif *.jpg *.jpeg)"
        )
        if path:
            self.pet_custom_edit.setText(path)

    def _pick_media_file(self) -> None:
        path, _ = QFileDialog.getOpenFileName(
            self,
            "Elegir imagen, GIF o video",
            "",
            "Multimedia (*.png *.jpg *.jpeg *.webp *.gif *.bmp *.mp4 *.webm *.mkv *.mov)",
        )
        if path:
            self.media_file_edit.setText(path)

    def _pick_media_dir(self) -> None:
        path = QFileDialog.getExistingDirectory(self, "Elegir carpeta multimedia")
        if path:
            self.media_dir_edit.setText(path)

    # --- TAB 5: MUSIC ---
    def _build_music_tab(self) -> None:
        w = QWidget()
        form = QFormLayout(w)

        self.music_mode_combo = QComboBox()
        for lbl, val in (
            ("Automático (Spotify, navegador, VLC, Apple Music...)", "any"),
            ("Priorizar un reproductor favorito (con respaldo)", "custom_priority"),
            ("Solo mi reproductor favorito", "custom_only"),
            ("Desactivado (0% polling)", "off"),
        ):
            self.music_mode_combo.addItem(lbl, val)

        self.music_pref_edit = QLineEdit()
        self.music_pref_edit.setPlaceholderText("Ej. spotify, chrome, msedge, vlc")

        self.music_vis_combo = QComboBox()
        for lbl, val in (
            ("Con pista cargada (play o pausa)", "active"),
            ("Solo mientras suena música", "playing"),
            ("Siempre que el reproductor esté abierto", "always"),
        ):
            self.music_vis_combo.addItem(lbl, val)

        self.music_style_combo = QComboBox()
        for lbl, val in (
            ("Tarjeta clásica (glass)", "card"),
            ("Píldora compacta (cápsula)", "pill"),
            ("Flotante sin fondo (transparente)", "transparent"),
            ("Vinilo / Disco", "vinyl"),
        ):
            self.music_style_combo.addItem(lbl, val)

        self.music_size_combo = QComboBox()
        for lbl, val in (("Compacto", "compact"), ("Normal", "normal"), ("Grande", "large")):
            self.music_size_combo.addItem(lbl, val)

        self.music_pos_combo = QComboBox()
        for lbl, val in (
            ("Debajo del reloj y salud", "below_clock"),
            ("Encima del reloj", "above_clock"),
            ("Al fondo del widget", "bottom"),
        ):
            self.music_pos_combo.addItem(lbl, val)

        self.music_art_shape_combo = QComboBox()
        for lbl, val in (("Redondeada", "rounded"), ("Circular", "circle"), ("Cuadrada", "square")):
            self.music_art_shape_combo.addItem(lbl, val)

        self.music_max_w_spin = QSpinBox()
        self.music_max_w_spin.setRange(220, 520)
        self.music_max_w_spin.setSingleStep(10)

        op_box = QWidget()
        op_row = QHBoxLayout(op_box)
        op_row.setContentsMargins(0, 0, 0, 0)
        self.music_op_slider = QSlider(Qt.Orientation.Horizontal)
        self.music_op_slider.setRange(0, 90)
        self.music_op_lbl = QLabel("56%")
        self.music_op_slider.valueChanged.connect(lambda v: self.music_op_lbl.setText(f"{v}%"))
        op_row.addWidget(self.music_op_slider, 1)
        op_row.addWidget(self.music_op_lbl)

        self.music_rad_spin = QSpinBox()
        self.music_rad_spin.setRange(0, 28)

        self.music_card_color_row = _ColorRow("music_card", "#0f121f", "#0f121f (def.)", True)
        self.music_accent_color_row = _ColorRow("music_accent", "#c4b5fd", "Heredar acento", True)

        self.music_art_chk = QCheckBox("Carátula del álbum")
        self.music_artist_chk = QCheckBox("Nombre del artista / estado")
        self.music_album_chk = QCheckBox("Nombre del álbum junto al artista")
        self.music_badge_chk = QCheckBox("Etiqueta del reproductor activo")
        self.music_controls_chk = QCheckBox("Botones de control (⏮ · ▶/⏸ · ⏭)")
        self.music_progress_chk = QCheckBox("Barra de progreso sutil")

        hint = QLabel("En Windows se conecta a los controles multimedia del sistema (SMTC) para leer Spotify, navegadores, VLC y apps modernas.")
        hint.setWordWrap(True)

        form.addRow("Reproductor:", self.music_mode_combo)
        form.addRow("Reproductor favorito:", self.music_pref_edit)
        form.addRow("Mostrar barra:", self.music_vis_combo)
        form.addRow("Estilo visual:", self.music_style_combo)
        form.addRow("Tamaño:", self.music_size_combo)
        form.addRow("Ubicación:", self.music_pos_combo)
        form.addRow("Forma carátula:", self.music_art_shape_combo)
        form.addRow("Ancho máximo (px):", self.music_max_w_spin)
        form.addRow("Opacidad fondo:", op_box)
        form.addRow("Redondeo tarjeta:", self.music_rad_spin)
        form.addRow("Color de tarjeta:", self.music_card_color_row)
        form.addRow("Color de acento:", self.music_accent_color_row)
        form.addRow("Mostrar:", self.music_art_chk)
        form.addRow("", self.music_artist_chk)
        form.addRow("", self.music_album_chk)
        form.addRow("", self.music_badge_chk)
        form.addRow("", self.music_controls_chk)
        form.addRow("", self.music_progress_chk)
        form.addRow("", hint)

        self.tabs.addTab(self._wrap_scroll(w), "Música")

    # --- LOAD / COLLECT ---
    def _load_into_ui(self) -> None:
        c = self._cfg
        self.show_clock_chk.setChecked(bool(c["showClock"]))
        self.use_24h_chk.setChecked(bool(c["use24Hour"]))
        self.show_sec_chk.setChecked(bool(c["showSeconds"]))
        self.show_weekday_chk.setChecked(bool(c["showWeekday"]))
        self.show_date_chk.setChecked(bool(c["showDate"]))
        self._set_combo_by_data(self.date_fmt_combo, c["dateFormat"], 0)
        self._set_combo_by_data(self.align_combo, c["clockAlignment"], 1)
        self._set_combo_by_data(self.clock_font_combo, c["clockFontFamily"], 0)
        self.clock_size_spin.setValue(int(c["clockFontSize"]))
        self.date_size_spin.setValue(int(c["dateFontSize"]))
        self._set_combo_by_data(self.weight_combo, c["fontWeight"], 0)
        self.greeting_edit.setText(c["greetingText"])

        self._set_combo_by_data(self.backdrop_combo, c["backdropStyle"], 0)
        self.backdrop_opacity_slider.setValue(int(round(float(c["backdropOpacity"]) * 100)))
        self.backdrop_radius_spin.setValue(int(c["cornerRadius"]))
        self._set_combo_by_data(self.clock_pos_combo, c["clockPosition"], 0)
        self.quick_bar_chk.setChecked(bool(c["showQuickBar"]))
        self.locked_chk.setChecked(bool(c["locked"]))
        self.bottom_chk.setChecked(bool(c["stayOnBottom"]))
        self.autostart_chk.setChecked(bool(c["startWithWindows"]))
        self._set_combo_by_data(self.ui_font_combo, c["uiFontFamily"], 0)
        self.color_rows["text"].set_value(c["textColor"])
        self.color_rows["date"].set_value(c["dateColor"])
        self.color_rows["greeting"].set_value(c["greetingColor"])
        self.color_rows["health"].set_value(c["healthTextColor"])
        self.color_rows["music"].set_value(c["musicTextColor"])
        self.color_rows["accent"].set_value(c["accentColor"])
        self.shadow_chk.setChecked(bool(c["useTextShadow"]))

        self._set_combo_by_data(self.health_mode_combo, c["healthDisplayMode"], 0)
        self.show_cpu_chk.setChecked(bool(c["showCpu"]))
        self.show_ram_chk.setChecked(bool(c["showRam"]))
        self.show_temp_chk.setChecked(bool(c["showTemp"]))
        self.show_bat_chk.setChecked(bool(c["showBattery"]))
        self.poll_spin.setValue(int(c["healthPollSeconds"]))
        self.peek_min_spin.setValue(int(c["healthPeekMinutes"]))
        self.peek_sec_spin.setValue(int(c["healthPeekSeconds"]))
        self.temp_alert_spin.setValue(int(c["tempAlertThreshold"]))
        self.cpu_alert_spin.setValue(int(c["cpuAlertThreshold"]))
        self.ram_alert_spin.setValue(int(c["ramAlertThreshold"]))
        self.bat_alert_spin.setValue(int(c["batteryAlertThreshold"]))

        self._set_combo_by_data(self.stage_mode_combo, c["stageMode"], 1)
        self.pet_name_edit.setText(c["petName"])
        self._refresh_pet_options()
        self._set_combo_by_data(self.pet_avatar_combo, c["petAvatarMode"], 0)
        self._update_pet_preview()
        self.pet_custom_edit.setText(c["petCustomImage"])
        self.pet_size_spin.setValue(int(c["petSize"]))
        self.pet_free_roam_chk.setChecked(bool(c.get("petFreeRoam", True)))
        self.pet_on_top_chk.setChecked(bool(c.get("petAlwaysOnTop", True)))
        self.pet_wander_chk.setChecked(bool(c["petAutoWander"]))
        self.pet_health_chk.setChecked(bool(c["petReactToHealth"]))
        self.pet_music_chk.setChecked(bool(c["petReactToMusic"]))
        self.pet_bubbles_chk.setChecked(bool(c["petShowBubbles"]))

        self._set_combo_by_data(self.media_src_combo, c["mediaSourceType"], 0)
        self.media_file_edit.setText(c["mediaFilePath"])
        self.media_dir_edit.setText(c["mediaFolderPath"])
        self._set_combo_by_data(self.media_fit_combo, c["mediaFitMode"], 0)
        self.media_pause_bat_chk.setChecked(bool(c["mediaPauseOnBattery"]))
        self.media_muted_chk.setChecked(bool(c["mediaMuted"]))

        self._set_combo_by_data(self.music_mode_combo, c["musicPlayerMode"], 0)
        self.music_pref_edit.setText(c["musicPreferredPlayer"])
        self._set_combo_by_data(self.music_vis_combo, c["musicVisibility"], 0)
        self._set_combo_by_data(self.music_style_combo, c.get("musicLayoutStyle", "card"), 0)
        self._set_combo_by_data(self.music_size_combo, c.get("musicSizePreset", "normal"), 1)
        self._set_combo_by_data(self.music_pos_combo, c.get("musicPosition", "below_clock"), 0)
        self._set_combo_by_data(self.music_art_shape_combo, c.get("musicArtShape", "rounded"), 0)
        self.music_max_w_spin.setValue(int(c.get("musicMaxWidth", 340)))
        self.music_op_slider.setValue(int(round(float(c.get("musicBgOpacity", 0.56)) * 100)))
        self.music_rad_spin.setValue(int(c.get("musicCornerRadius", 14)))
        self.music_card_color_row.set_value(c.get("musicCardColor", ""))
        self.music_accent_color_row.set_value(c.get("musicAccentColor", ""))
        self.music_art_chk.setChecked(bool(c["musicShowAlbumArt"]))
        self.music_artist_chk.setChecked(bool(c.get("musicShowArtist", True)))
        self.music_album_chk.setChecked(bool(c.get("musicShowAlbum", False)))
        self.music_badge_chk.setChecked(bool(c.get("musicShowPlayerBadge", False)))
        self.music_controls_chk.setChecked(bool(c.get("musicShowControls", True)))
        self.music_progress_chk.setChecked(bool(c.get("musicShowProgressBar", True)))
        self._sync_stage_visibility()

    def collect_config(self) -> dict[str, Any]:
        out = dict(self._cfg)
        out.update(
            {
                "showClock": self.show_clock_chk.isChecked(),
                "use24Hour": self.use_24h_chk.isChecked(),
                "showSeconds": self.show_sec_chk.isChecked(),
                "showWeekday": self.show_weekday_chk.isChecked(),
                "showDate": self.show_date_chk.isChecked(),
                "dateFormat": self.date_fmt_combo.currentData(),
                "clockAlignment": self.align_combo.currentData(),
                "clockFontFamily": self.clock_font_combo.currentData() or "",
                "clockFontSize": self.clock_size_spin.value(),
                "dateFontSize": self.date_size_spin.value(),
                "fontWeight": self.weight_combo.currentData(),
                "greetingText": self.greeting_edit.text(),
                "backdropStyle": self.backdrop_combo.currentData(),
                "backdropOpacity": self.backdrop_opacity_slider.value() / 100.0,
                "cornerRadius": self.backdrop_radius_spin.value(),
                "clockPosition": self.clock_pos_combo.currentData(),
                "showQuickBar": self.quick_bar_chk.isChecked(),
                "locked": self.locked_chk.isChecked(),
                "stayOnBottom": self.bottom_chk.isChecked(),
                "startWithWindows": self.autostart_chk.isChecked(),
                "uiFontFamily": self.ui_font_combo.currentData() or "",
                "textColor": safe_hex(self.color_rows["text"].value(), "#f8fafc"),
                "dateColor": self.color_rows["date"].value(),
                "greetingColor": self.color_rows["greeting"].value(),
                "healthTextColor": self.color_rows["health"].value(),
                "musicTextColor": self.color_rows["music"].value(),
                "accentColor": safe_hex(self.color_rows["accent"].value(), "#c4b5fd"),
                "useTextShadow": self.shadow_chk.isChecked(),
                "healthDisplayMode": self.health_mode_combo.currentData(),
                "showCpu": self.show_cpu_chk.isChecked(),
                "showRam": self.show_ram_chk.isChecked(),
                "showTemp": self.show_temp_chk.isChecked(),
                "showBattery": self.show_bat_chk.isChecked(),
                "healthPollSeconds": self.poll_spin.value(),
                "healthPeekMinutes": self.peek_min_spin.value(),
                "healthPeekSeconds": self.peek_sec_spin.value(),
                "tempAlertThreshold": self.temp_alert_spin.value(),
                "cpuAlertThreshold": self.cpu_alert_spin.value(),
                "ramAlertThreshold": self.ram_alert_spin.value(),
                "batteryAlertThreshold": self.bat_alert_spin.value(),
                "stageMode": self.stage_mode_combo.currentData(),
                "petName": self.pet_name_edit.text() or "Kumo",
                "petAvatarMode": self.pet_avatar_combo.currentData() or "cat",
                "petCustomImage": self.pet_custom_edit.text().strip(),
                "petSize": self.pet_size_spin.value(),
                "petFreeRoam": self.pet_free_roam_chk.isChecked(),
                "petAlwaysOnTop": self.pet_on_top_chk.isChecked(),
                "petAutoWander": self.pet_wander_chk.isChecked(),
                "petReactToHealth": self.pet_health_chk.isChecked(),
                "petReactToMusic": self.pet_music_chk.isChecked(),
                "petShowBubbles": self.pet_bubbles_chk.isChecked(),
                "mediaSourceType": self.media_src_combo.currentData(),
                "mediaFilePath": self.media_file_edit.text().strip(),
                "mediaFolderPath": self.media_dir_edit.text().strip(),
                "mediaFitMode": self.media_fit_combo.currentData(),
                "mediaPauseOnBattery": self.media_pause_bat_chk.isChecked(),
                "mediaMuted": self.media_muted_chk.isChecked(),
                "musicPlayerMode": self.music_mode_combo.currentData(),
                "musicPreferredPlayer": self.music_pref_edit.text().strip(),
                "musicVisibility": self.music_vis_combo.currentData(),
                "musicLayoutStyle": self.music_style_combo.currentData(),
                "musicSizePreset": self.music_size_combo.currentData(),
                "musicPosition": self.music_pos_combo.currentData(),
                "musicArtShape": self.music_art_shape_combo.currentData(),
                "musicMaxWidth": self.music_max_w_spin.value(),
                "musicBgOpacity": self.music_op_slider.value() / 100.0,
                "musicCornerRadius": self.music_rad_spin.value(),
                "musicCardColor": self.music_card_color_row.value(),
                "musicAccentColor": self.music_accent_color_row.value(),
                "musicShowAlbumArt": self.music_art_chk.isChecked(),
                "musicShowArtist": self.music_artist_chk.isChecked(),
                "musicShowAlbum": self.music_album_chk.isChecked(),
                "musicShowPlayerBadge": self.music_badge_chk.isChecked(),
                "musicShowControls": self.music_controls_chk.isChecked(),
                "musicShowProgressBar": self.music_progress_chk.isChecked(),
            }
        )
        return out

    def _emit_apply(self) -> None:
        self._cfg = self.collect_config()
        self.config_applied.emit(self._cfg)

    def _on_ok(self) -> None:
        self._emit_apply()
        self.accept()
