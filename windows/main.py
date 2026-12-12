"""KStage for Windows — Lightweight transparent desktop widget (PyQt6).

Full parity with KStage KDE Plasma 6: customizable clock/date, all-text color
theming, quiet system vitals, Windows SMTC music bar, hover quick-switcher,
lazy-loaded Media stage, and 44 pixel-art interactive desktop pets (Idle = 0 FPS).
"""

from __future__ import annotations

import datetime
import sys
from pathlib import Path
from typing import Any

from PyQt6.QtCore import QPoint, QRect, QRectF, Qt, QTimer
from PyQt6.QtGui import QAction, QColor, QFont, QFontMetrics, QIcon, QPainter, QPainterPath, QPen, QPixmap
from PyQt6.QtWidgets import (
    QApplication,
    QHBoxLayout,
    QLabel,
    QMenu,
    QProgressBar,
    QPushButton,
    QSizeGrip,
    QSizePolicy,
    QSystemTrayIcon,
    QVBoxLayout,
    QWidget,
)

from config_store import load_config, safe_hex, save_config, set_windows_autostart
from health_monitor import HealthMonitor
from music_bridge import MusicBridge

WEEKDAYS_ES = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]
MONTHS_ES = [
    "enero", "febrero", "marzo", "abril", "mayo", "junio",
    "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre",
]
MONTHS_SHORT_ES = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]


def _format_es_date(dt: datetime.datetime, fmt: str) -> str:
    if fmt == "d 'de' MMMM":
        return f"{dt.day} de {MONTHS_ES[dt.month - 1]}"
    if fmt == "d 'de' MMMM 'de' yyyy":
        return f"{dt.day} de {MONTHS_ES[dt.month - 1]} de {dt.year}"
    if fmt == "d MMM yyyy":
        return f"{dt.day} {MONTHS_SHORT_ES[dt.month - 1]} {dt.year}"
    if fmt == "dd/MM/yyyy":
        return dt.strftime("%d/%m/%Y")
    if fmt == "yyyy-MM-dd":
        return dt.strftime("%Y-%m-%d")
    return f"{dt.day} de {MONTHS_ES[dt.month - 1]}"


def _round_pixmap(src: QPixmap, size: int, radius: float, vinyl: bool = False, accent_hex: str = "#c4b5fd") -> QPixmap:
    scaled = src.scaled(
        size, size,
        Qt.AspectRatioMode.KeepAspectRatioByExpanding,
        Qt.TransformationMode.SmoothTransformation,
    )
    x0 = max(0, (scaled.width() - size) // 2)
    y0 = max(0, (scaled.height() - size) // 2)
    cropped = scaled.copy(x0, y0, size, size)

    out = QPixmap(size, size)
    out.fill(Qt.GlobalColor.transparent)
    p = QPainter(out)
    p.setRenderHint(QPainter.RenderHint.Antialiasing, True)
    path = QPainterPath()
    path.addRoundedRect(QRectF(0, 0, size, size), radius, radius)
    p.setClipPath(path)
    p.drawPixmap(0, 0, cropped)
    p.setClipping(False)
    if vinyl:
        sp = max(7, int(round(size * 0.24)))
        cx = (size - sp) / 2.0
        p.setPen(QPen(QColor(accent_hex), 1.5))
        p.setBrush(QColor(15, 18, 31, 235))
        p.drawEllipse(QRectF(cx, cx, sp, sp))
    p.end()
    return out


_APP_ICON_CACHE: QIcon | None = None


def _resolve_asset_path(filename: str) -> Path | None:
    candidates: list[Path] = []
    if getattr(sys, "frozen", False):
        if hasattr(sys, "_MEIPASS"):
            candidates.append(Path(getattr(sys, "_MEIPASS")) / "assets" / filename)
        exe_dir = Path(sys.executable).resolve().parent
        candidates.append(exe_dir / "_internal" / "assets" / filename)
        candidates.append(exe_dir / "assets" / filename)
    here = Path(__file__).resolve().parent
    candidates.append(here / "assets" / filename)
    for p in candidates:
        if p.is_file():
            return p
    return None


def _load_app_icon(accent_hex: str = "#c4b5fd") -> QIcon:
    """Load KStage's crisp multi-resolution icon (ICO/PNG) with safe procedural fallback."""
    global _APP_ICON_CACHE
    if _APP_ICON_CACHE is not None and not _APP_ICON_CACHE.isNull():
        return _APP_ICON_CACHE
    for name in ("kstage.ico", "kstage.png"):
        p = _resolve_asset_path(name)
        if p is not None:
            ic = QIcon(str(p))
            if not ic.isNull():
                _APP_ICON_CACHE = ic
                return ic
    from pixel_pet_canvas import draw_pixel_pet

    pm = QPixmap(64, 64)
    pm.fill(Qt.GlobalColor.transparent)
    p = QPainter(pm)
    draw_pixel_pet(p, QRectF(4, 4, 56, 56), "cat", "happy", False, True, 0, accent_hex)
    p.end()
    _APP_ICON_CACHE = QIcon(pm)
    return _APP_ICON_CACHE


class _ShadowLabel(QLabel):
    """Fast direct-painted drop-shadow label (avoids QGraphicsDropShadowEffect CPU blur on Win32 layered windows)."""

    def __init__(self, text: str = "", parent: QWidget | None = None, bottom_pad: int = 0) -> None:
        super().__init__(text, parent)
        self._text_color: QColor = QColor("#f8fafc")
        self._shadow_enabled: bool = True
        if bottom_pad > 0:
            self.setContentsMargins(0, 0, 0, bottom_pad)

    def set_appearance(self, color_hex: str, shadow_enabled: bool) -> None:
        col = QColor(color_hex)
        sh = bool(shadow_enabled)
        if col != self._text_color or sh != self._shadow_enabled:
            self._text_color = col
            self._shadow_enabled = sh
            self.update()

    def paintEvent(self, _event) -> None:
        txt = self.text()
        if not txt:
            return
        painter = QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.TextAntialiasing, True)
        painter.setFont(self.font())
        rect = self.contentsRect()
        align = self.alignment()
        if self._shadow_enabled:
            painter.setPen(QColor(0, 0, 0, 140))
            painter.drawText(rect.translated(0, 2), align, txt)
            painter.setPen(QColor(0, 0, 0, 55))
            painter.drawText(rect.translated(1, 1), align, txt)
        painter.setPen(self._text_color)
        painter.drawText(rect, align, txt)
        painter.end()


class KStageWindow(QWidget):
    def __init__(self) -> None:
        super().__init__()
        self.cfg: dict[str, Any] = load_config()
        self._hovered: bool = False
        self._dragging_window: bool = False
        self._drag_offset: QPoint = QPoint()
        self._periodic_peeking: bool = False
        self._stage_widget: QWidget | None = None
        self._free_pet_window: Any = None
        self._active_stage_mode: str = ""
        self._settings_dialog: Any = None
        self._tray: QSystemTrayIcon | None = None
        self._startup_finished: bool = False

        # Stylesheet / pixmap caches (prevent full Win32 layered repaints on redundant updates!)
        self._last_tray_accent: str = ""
        self._last_tray_menu_key: tuple | None = None
        self._last_health_css_key: tuple | None = None
        self._last_health_text: str = ""
        self._last_music_css_key: tuple | None = None
        self._last_music_font_key: tuple | None = None
        self._last_cover_render_key: tuple | None = None
        self._last_quickbar_key: tuple | None = None

        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WidgetAttribute.WA_ShowWithoutActivating, True)
        self.setMinimumSize(260, 180)
        self.setMouseTracking(True)
        self._apply_window_flags(initial=True)

        # Core engines (lightweight init; heavy threads/WinRT/psutil start AFTER first show!)
        self.health = HealthMonitor(self)
        self.health.updated.connect(self._on_health_updated)
        self.music = MusicBridge(self)
        self.music.changed.connect(self._on_music_updated)
        self.music.progress_changed.connect(self._on_music_progress)

        # Layout
        self._root_layout = QVBoxLayout(self)
        self._root_layout.setContentsMargins(14, 14, 14, 12)
        self._root_layout.setSpacing(6)

        # Floating hover-only quick-switcher overlay (NOT in _root_layout -> ZERO layout shift / hover flicker!)
        self._quick_bar = QWidget(self)
        self._quick_bar.setVisible(False)
        qb_row = QHBoxLayout(self._quick_bar)
        qb_row.setContentsMargins(6, 2, 6, 2)
        qb_row.setSpacing(4)
        self._qb_buttons: dict[str, QPushButton] = {}
        qb_row.addStretch(1)
        for val, lbl in (("none", "🕒 Reloj"), ("pet", "🐾 Mascota"), ("media", "🎬 Media")):
            b = QPushButton(lbl, self._quick_bar)
            b.setCursor(Qt.CursorShape.PointingHandCursor)
            b.clicked.connect(lambda _=False, m=val: self._switch_stage_mode(m))
            self._qb_buttons[val] = b
            qb_row.addWidget(b)
        cfg_mini = QPushButton("⚙", self._quick_bar)
        cfg_mini.setFixedWidth(26)
        cfg_mini.setToolTip("Configurar KStage")
        cfg_mini.setCursor(Qt.CursorShape.PointingHandCursor)
        cfg_mini.clicked.connect(self.open_settings)
        self._qb_cfg_btn = cfg_mini
        qb_row.addWidget(cfg_mini)
        qb_row.addStretch(1)

        # Top vertical spacer (used when clockPosition is "center" or "bottom" without embedded stage)
        self._top_spacer = QWidget(self)
        self._top_spacer.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents, True)
        self._top_spacer.setSizePolicy(QSizePolicy.Policy.Ignored, QSizePolicy.Policy.Expanding)
        self._root_layout.addWidget(self._top_spacer, 0)

        # Top stage slot (used when clockPosition == "bottom")
        self._top_slot = QVBoxLayout()
        self._top_slot.setContentsMargins(0, 0, 0, 0)
        self._root_layout.addLayout(self._top_slot, 0)

        # Music bar slot: above clock
        self._music_slot_above = QVBoxLayout()
        self._music_slot_above.setContentsMargins(0, 0, 0, 0)
        self._root_layout.addLayout(self._music_slot_above)

        # Clock block
        self._clock_box = QWidget(self)
        clk_col = QVBoxLayout(self._clock_box)
        clk_col.setContentsMargins(0, 0, 0, 0)
        clk_col.setSpacing(2)

        self._time_row = QHBoxLayout()
        self._time_row.setContentsMargins(0, 0, 0, 0)
        self._time_row.setSpacing(5)
        self._time_label = _ShadowLabel("12:00", self._clock_box)
        self._meridiem_label = _ShadowLabel("", self._clock_box, bottom_pad=6)
        self._time_row.addWidget(self._time_label)
        self._time_row.addWidget(self._meridiem_label, 0, Qt.AlignmentFlag.AlignBottom)
        clk_col.addLayout(self._time_row)

        self._date_label = _ShadowLabel("", self._clock_box)
        self._greeting_label = _ShadowLabel("", self._clock_box)
        clk_col.addWidget(self._date_label)
        clk_col.addWidget(self._greeting_label)
        self._root_layout.addWidget(self._clock_box, 0)

        # Quiet Health pill
        self._health_pill = QLabel("", self)
        self._health_pill.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self._health_pill.setVisible(False)
        self._root_layout.addWidget(self._health_pill, 0, Qt.AlignmentFlag.AlignHCenter)

        # Music bar slot: below clock (default)
        self._music_slot_below = QVBoxLayout()
        self._music_slot_below.setContentsMargins(0, 0, 0, 0)
        self._root_layout.addLayout(self._music_slot_below)

        # Mini Music Bar (customizable: card / pill / transparent / vinyl, 3 sizes, 3 positions, progress bar)
        self._music_bar = QWidget(self)
        self._music_bar.setObjectName("musicCard")
        self._music_bar.setVisible(False)
        mb_outer = QVBoxLayout(self._music_bar)
        mb_outer.setContentsMargins(0, 0, 0, 0)
        mb_outer.setSpacing(0)

        mb_row = QHBoxLayout()
        mb_row.setContentsMargins(10, 6, 10, 6)
        mb_row.setSpacing(8)
        self._music_row = mb_row

        self._cover_label = QLabel("♪", self._music_bar)
        self._cover_label.setFixedSize(36, 36)
        self._cover_label.setAlignment(Qt.AlignmentFlag.AlignCenter)

        mb_text_col = QVBoxLayout()
        mb_text_col.setContentsMargins(0, 0, 0, 0)
        mb_text_col.setSpacing(1)
        self._track_label = QLabel("", self._music_bar)
        self._track_label.setSizePolicy(QSizePolicy.Policy.Ignored, QSizePolicy.Policy.Preferred)
        self._artist_label = QLabel("", self._music_bar)
        self._artist_label.setSizePolicy(QSizePolicy.Policy.Ignored, QSizePolicy.Policy.Preferred)
        mb_text_col.addWidget(self._track_label)
        mb_text_col.addWidget(self._artist_label)

        self._controls_box = QWidget(self._music_bar)
        ctrl_row = QHBoxLayout(self._controls_box)
        ctrl_row.setContentsMargins(0, 0, 0, 0)
        ctrl_row.setSpacing(4)
        self._prev_trk_btn = QPushButton("⏮", self._controls_box)
        self._play_trk_btn = QPushButton("⏯", self._controls_box)
        self._next_trk_btn = QPushButton("⏭", self._controls_box)
        for b in (self._prev_trk_btn, self._play_trk_btn, self._next_trk_btn):
            b.setFixedSize(26, 26)
            b.setCursor(Qt.CursorShape.PointingHandCursor)
            ctrl_row.addWidget(b)
        self._prev_trk_btn.clicked.connect(self.music.previous_track)
        self._play_trk_btn.clicked.connect(self.music.toggle_play_pause)
        self._next_trk_btn.clicked.connect(self.music.next_track)

        mb_row.addWidget(self._cover_label)
        mb_row.addLayout(mb_text_col, 1)
        mb_row.addWidget(self._controls_box)
        mb_outer.addLayout(mb_row)

        self._music_progress = QProgressBar(self._music_bar)
        self._music_progress.setRange(0, 1000)
        self._music_progress.setValue(0)
        self._music_progress.setTextVisible(False)
        self._music_progress.setFixedHeight(3)
        self._music_progress.setVisible(False)
        mb_outer.addWidget(self._music_progress)

        self._music_slot_below.addWidget(self._music_bar, 0, Qt.AlignmentFlag.AlignHCenter)

        # Bottom stage slot (default when clockPosition != "bottom")
        self._bottom_slot = QVBoxLayout()
        self._bottom_slot.setContentsMargins(0, 0, 0, 0)
        self._root_layout.addLayout(self._bottom_slot, 0)

        # Music bar slot: bottom of widget
        self._music_slot_bottom = QVBoxLayout()
        self._music_slot_bottom.setContentsMargins(0, 0, 0, 0)
        self._root_layout.addLayout(self._music_slot_bottom, 0)

        # Bottom vertical spacer (used when clockPosition is "top" or "center" without embedded stage)
        self._bottom_spacer = QWidget(self)
        self._bottom_spacer.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents, True)
        self._bottom_spacer.setSizePolicy(QSizePolicy.Policy.Ignored, QSizePolicy.Policy.Expanding)
        self._root_layout.addWidget(self._bottom_spacer, 0)

        # Subtle bottom-right resize grip (visible ONLY when hovered & unlocked)
        self._size_grip = QSizeGrip(self)
        self._size_grip.setFixedSize(14, 14)
        self._size_grip.setVisible(False)

        # Smart minute-aligned clock timer
        self._clock_timer = QTimer(self)
        self._clock_timer.setSingleShot(True)
        self._clock_timer.timeout.connect(self._tick_clock)

        # Periodic health peek timers
        self._peek_interval_timer = QTimer(self)
        self._peek_interval_timer.timeout.connect(self._trigger_health_peek)
        self._peek_hide_timer = QTimer(self)
        self._peek_hide_timer.setSingleShot(True)
        self._peek_hide_timer.timeout.connect(self._hide_health_peek)

        # Debounced resize timer so music label eliding doesn't run on every resize pixel
        self._resize_music_timer = QTimer(self)
        self._resize_music_timer.setSingleShot(True)
        self._resize_music_timer.setInterval(60)
        self._resize_music_timer.timeout.connect(self._refresh_music_ui)

        # Restore saved geometry & paint clock IMMEDIATELY so win.show() appears right away!
        self.resize(max(260, int(self.cfg["winWidth"])), max(180, int(self.cfg["winHeight"])))
        saved_x = int(self.cfg["winX"])
        saved_y = int(self.cfg["winY"])
        if saved_x >= 0 and saved_y >= 0:
            self._restore_position_safely(saved_x, saved_y)

        cols = self._colors()
        self._style_clock(cols)
        self._tick_clock()

        # Defer tray, HealthMonitor, SMTC MusicBridge, QuickBar CSS, and Pet/Media stage until
        # the event loop paints the initial clock frame (eliminates startup blank wait!).
        QTimer.singleShot(0, self._finish_startup)

    def _finish_startup(self) -> None:
        if self._startup_finished:
            return
        self._startup_finished = True
        cols = self._colors()

        # System Tray (official multi-res KStage icon, built ONCE!)
        self._tray = QSystemTrayIcon(_load_app_icon(cols["accent"]), self)
        self._last_tray_accent = cols["accent"]
        self._tray.setToolTip("KStage — Desktop Widget")
        self._rebuild_tray_menu()
        self._tray.show()

        self._style_quick_bar(cols)
        self._configure_engines_and_stage(cols, initial=True)
        QTimer.singleShot(900, lambda: self._trigger_health_peek(6000))

    def _restore_position_safely(self, x: int, y: int) -> None:
        win_rect = QRect(x, y, self.width(), self.height())
        for sc in QApplication.screens():
            if sc.availableGeometry().intersects(win_rect):
                self.move(x, y)
                return
        prim = QApplication.primaryScreen()
        if prim is not None:
            avail = prim.availableGeometry()
            cx = max(avail.left(), min(avail.right() - self.width(), avail.left() + 40))
            cy = max(avail.top(), min(avail.bottom() - self.height(), avail.top() + 40))
            self.move(cx, cy)

    def _apply_window_flags(self, initial: bool = False) -> None:
        flags = Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool
        if self.cfg.get("stayOnBottom", True):
            flags |= Qt.WindowType.WindowStaysOnBottomHint
        self.setWindowFlags(flags)
        if not initial:
            self.show()

    def _rebuild_tray_menu(self) -> None:
        if self._tray is None:
            return
        menu_key = (self.cfg.get("stageMode"), bool(self.cfg.get("locked", False)))
        if menu_key == self._last_tray_menu_key:
            return
        self._last_tray_menu_key = menu_key
        menu = QMenu()
        act_cfg = QAction("⚙ Configurar KStage...", self)
        act_cfg.triggered.connect(self.open_settings)
        menu.addAction(act_cfg)

        mode_menu = menu.addMenu("Modo del escenario")
        for val, lbl in (("none", "🕒 Solo reloj"), ("pet", "🐾 Mascota interactiva"), ("media", "🎬 Media")):
            a = QAction(lbl, self)
            a.setCheckable(True)
            a.setChecked(self.cfg.get("stageMode") == val)
            a.triggered.connect(lambda _=False, m=val: self._switch_stage_mode(m))
            mode_menu.addAction(a)

        act_lock = QAction("Bloquear posición", self)
        act_lock.setCheckable(True)
        act_lock.setChecked(bool(self.cfg.get("locked", False)))
        act_lock.triggered.connect(self._toggle_lock)
        menu.addAction(act_lock)

        menu.addSeparator()
        act_quit = QAction("Salir de KStage", self)
        act_quit.triggered.connect(self._quit_app)
        menu.addAction(act_quit)
        self._tray.setContextMenu(menu)

    def _toggle_lock(self, checked: bool) -> None:
        self.cfg["locked"] = bool(checked)
        save_config(self.cfg)
        self._size_grip.setVisible(self._hovered and not self.cfg["locked"])
        self._rebuild_tray_menu()

    def _switch_stage_mode(self, mode: str) -> None:
        self.cfg["stageMode"] = mode
        self.apply_config(self.cfg, persist=True)

    def _colors(self) -> dict[str, str]:
        text = safe_hex(self.cfg.get("textColor", "#f8fafc"), "#f8fafc")
        accent = safe_hex(self.cfg.get("accentColor", "#c4b5fd"), "#c4b5fd")
        return {
            "text": text,
            "accent": accent,
            "date": safe_hex(self.cfg.get("dateColor", ""), text),
            "greeting": safe_hex(self.cfg.get("greetingColor", ""), accent),
            "health": safe_hex(self.cfg.get("healthTextColor", ""), text),
            "music": safe_hex(self.cfg.get("musicTextColor", ""), text),
        }

    def apply_config(self, new_cfg: dict[str, Any], persist: bool = True) -> None:
        prev_bottom = bool(self.cfg.get("stayOnBottom", True))
        prev_autostart = bool(self.cfg.get("startWithWindows", False))
        self.cfg = dict(new_cfg)
        if persist:
            save_config(self.cfg)
        if bool(self.cfg.get("stayOnBottom", True)) != prev_bottom:
            self._apply_window_flags(initial=False)
        if bool(self.cfg.get("startWithWindows", False)) != prev_autostart:
            set_windows_autostart(bool(self.cfg.get("startWithWindows", False)))

        cols = self._colors()
        self._style_quick_bar(cols)
        self._style_clock(cols)
        self._tick_clock()
        self._configure_engines_and_stage(cols, initial=False)
        self._rebuild_tray_menu()
        self.update()

    def _configure_engines_and_stage(self, cols: dict[str, str], initial: bool = False) -> None:
        # Health monitor (asynchronous daemon sampling)
        hmode = self.cfg.get("healthDisplayMode", "smart")
        self.health.configure(
            enabled=hmode != "off",
            poll_seconds=int(self.cfg.get("healthPollSeconds", 6)),
            temp_threshold=int(self.cfg.get("tempAlertThreshold", 78)),
            cpu_threshold=int(self.cfg.get("cpuAlertThreshold", 85)),
            ram_threshold=int(self.cfg.get("ramAlertThreshold", 85)),
            battery_threshold=int(self.cfg.get("batteryAlertThreshold", 20)),
            defer_first_ms=120 if initial else 0,
        )
        if hmode == "smart" and int(self.cfg.get("healthPeekMinutes", 10)) > 0:
            self._peek_interval_timer.start(max(1, int(self.cfg["healthPeekMinutes"])) * 60000)
        else:
            self._peek_interval_timer.stop()
            self._periodic_peeking = False
        self._refresh_health_ui()

        # Music bridge (non-blocking background WinRT SMTC thread)
        self.music.configure(
            self.cfg.get("musicPlayerMode", "any"),
            self.cfg.get("musicPreferredPlayer", ""),
        )
        self._refresh_music_ui()

        # Lazy stage instantiation (0 MB for inactive stages!)
        self._sync_stage_loader(cols)

    def _style_quick_bar(self, cols: dict[str, str]) -> None:
        active = self.cfg.get("stageMode", "none")
        qb_key = (active, cols["accent"], cols["music"])
        if qb_key == self._last_quickbar_key:
            return
        self._last_quickbar_key = qb_key
        ac = QColor(cols["accent"])
        for val, btn in self._qb_buttons.items():
            sel = val == active
            bg = f"rgba({ac.red()},{ac.green()},{ac.blue()},85)" if sel else "rgba(15,18,33,185)"
            bd = f"1px solid {cols['accent']}" if sel else "1px solid rgba(255,255,255,35)"
            btn.setStyleSheet(
                f"QPushButton {{ color: {cols['music']}; background: {bg}; border: {bd}; "
                f"border-radius: 10px; padding: 2px 8px; font-size: 11px; }}"
                f"QPushButton:hover {{ border-color: {cols['accent']}; }}"
            )
        self._qb_cfg_btn.setStyleSheet(
            f"QPushButton {{ color: {cols['music']}; background: rgba(15,18,33,185); "
            f"border: 1px solid rgba(255,255,255,35); border-radius: 10px; padding: 2px 4px; font-size: 11px; }}"
            f"QPushButton:hover {{ border-color: {cols['accent']}; }}"
        )

    def _style_clock(self, cols: dict[str, str]) -> None:
        show = bool(self.cfg.get("showClock", True))
        self._clock_box.setVisible(show)
        if not show:
            return

        wmap = {
            "light": QFont.Weight.Light,
            "normal": QFont.Weight.Normal,
            "demibold": QFont.Weight.DemiBold,
            "bold": QFont.Weight.Bold,
        }
        sh = bool(self.cfg.get("useTextShadow", True))

        tf = QFont(self.cfg.get("clockFontFamily") or "Segoe UI")
        tf.setPointSize(int(self.cfg.get("clockFontSize", 48)))
        tf.setWeight(wmap.get(self.cfg.get("fontWeight", "light"), QFont.Weight.Light))
        self._time_label.setFont(tf)
        self._time_label.set_appearance(cols["text"], sh)

        mf = QFont(self.cfg.get("clockFontFamily") or "Segoe UI")
        mf.setPointSize(max(10, int(int(self.cfg.get("clockFontSize", 48)) * 0.24)))
        mf.setWeight(QFont.Weight.DemiBold)
        self._meridiem_label.setFont(mf)
        self._meridiem_label.set_appearance(cols["greeting"], sh)

        ui_fam = self.cfg.get("uiFontFamily") or self.cfg.get("clockFontFamily") or "Segoe UI"
        df = QFont(ui_fam)
        df.setPointSize(int(self.cfg.get("dateFontSize", 13)))
        df.setWeight(QFont.Weight.Medium)
        self._date_label.setFont(df)
        self._date_label.set_appearance(cols["date"], sh)

        gf = QFont(ui_fam)
        gf.setPointSize(max(10, int(self.cfg.get("dateFontSize", 13)) - 2))
        self._greeting_label.setFont(gf)
        self._greeting_label.set_appearance(cols["greeting"], sh)

        al = self.cfg.get("clockAlignment", "center")
        qt_al = Qt.AlignmentFlag.AlignLeft if al == "left" else (Qt.AlignmentFlag.AlignRight if al == "right" else Qt.AlignmentFlag.AlignHCenter)
        self._time_row.setAlignment(qt_al)
        self._date_label.setAlignment(qt_al)
        self._greeting_label.setAlignment(qt_al)

    def _tick_clock(self) -> None:
        if not self.cfg.get("showClock", True):
            self._clock_timer.stop()
            return
        now = datetime.datetime.now()
        use_24 = bool(self.cfg.get("use24Hour", False))
        show_s = bool(self.cfg.get("showSeconds", False))
        if use_24:
            self._time_label.setText(now.strftime("%H:%M:%S" if show_s else "%H:%M"))
            self._meridiem_label.setVisible(False)
        else:
            h12 = now.hour % 12 or 12
            self._time_label.setText(f"{h12}:{now.minute:02d}:{now.second:02d}" if show_s else f"{h12}:{now.minute:02d}")
            self._meridiem_label.setText("PM" if now.hour >= 12 else "AM")
            self._meridiem_label.setVisible(True)

        parts: list[str] = []
        if self.cfg.get("showWeekday", True):
            parts.append(WEEKDAYS_ES[now.weekday()])
        if self.cfg.get("showDate", True):
            parts.append(_format_es_date(now, self.cfg.get("dateFormat", "d 'de' MMMM")))
        date_str = " · ".join(parts)
        self._date_label.setText(date_str)
        self._date_label.setVisible(bool(date_str))

        greet = (self.cfg.get("greetingText") or "").strip()
        self._greeting_label.setText(greet)
        self._greeting_label.setVisible(bool(greet))

        # Exact boundary alignment (zero wasted ticks!)
        if show_s:
            ms = max(50, 1000 - now.microsecond // 1000 + 15)
        else:
            ms = max(250, (60 - now.second) * 1000 - now.microsecond // 1000 + 40)
        self._clock_timer.start(ms)

    def _trigger_health_peek(self, duration_ms: int | None = None) -> None:
        if self.cfg.get("healthDisplayMode") != "smart" or not self.health.enabled:
            return
        self._periodic_peeking = True
        self._refresh_health_ui()
        dur = duration_ms if duration_ms is not None else max(3, int(self.cfg.get("healthPeekSeconds", 8))) * 1000
        self._peek_hide_timer.start(dur)

    def _hide_health_peek(self) -> None:
        self._periodic_peeking = False
        self._refresh_health_ui()

    def _on_health_updated(self) -> None:
        self._refresh_health_ui()
        if self._free_pet_window is not None:
            self._free_pet_window.set_live_signals(
                self.health.mood_state, self.health.cpu_temp_c,
                self.music.is_music_playing, self.music.is_video_playing,
            )
        if self._stage_widget is not None:
            if self._active_stage_mode == "pet":
                self._stage_widget.set_live_signals(  # type: ignore[attr-defined]
                    self.health.mood_state, self.health.cpu_temp_c,
                    self.music.is_music_playing, self.music.is_video_playing,
                )
            elif self._active_stage_mode == "media":
                self._stage_widget.set_on_battery(self.health.on_battery)  # type: ignore[attr-defined]

    def _refresh_health_ui(self) -> None:
        mode = self.cfg.get("healthDisplayMode", "smart")
        show = False
        if mode != "off" and self.health.enabled:
            if mode == "subtle" or self.health.has_alert or self._hovered:
                show = True
            elif mode == "smart" and self._periodic_peeking:
                show = True

        items: list[str] = []
        if self.cfg.get("showCpu", True) and self.health.cpu_percent >= 0:
            items.append(f"CPU {self.health.cpu_percent}%")
        if self.cfg.get("showRam", True) and self.health.ram_percent >= 0:
            items.append(f"RAM {self.health.ram_percent}%")
        if self.cfg.get("showTemp", True) and self.health.cpu_temp_c >= 0:
            items.append(f"TEMP {self.health.cpu_temp_c}°C")
        if self.cfg.get("showBattery", True) and self.health.has_battery and self.health.battery_percent >= 0:
            bolt = "⚡" if self.health.is_charging else ""
            items.append(f"BAT{bolt} {self.health.battery_percent}%")

        if not show or not items:
            if self._health_pill.isVisible():
                self._health_pill.setVisible(False)
            return

        txt = "  ·  ".join(items)
        if txt != self._last_health_text:
            self._last_health_text = txt
            self._health_pill.setText(txt)

        cols = self._colors()
        css_key = (self.health.has_alert, cols["health"], cols["accent"])
        if css_key != self._last_health_css_key:
            self._last_health_css_key = css_key
            bg = "rgba(62, 20, 28, 170)" if self.health.has_alert else "rgba(15, 18, 31, 145)"
            border = "#fca5a5" if self.health.has_alert else cols["accent"]
            self._health_pill.setStyleSheet(
                f"color: {cols['health']}; background: {bg}; border: 1px solid {border}; "
                f"border-radius: 11px; padding: 3px 12px; font-size: 11px; font-weight: 500;"
            )
        if not self._health_pill.isVisible():
            self._health_pill.setVisible(True)

    def _on_music_progress(self, ratio: float, has_timeline: bool) -> None:
        """Ultra-lightweight progress-bar-only update (zero QSS repolish, zero pixmap scaling!)."""
        show_prog = bool(self.cfg.get("musicShowProgressBar", True)) and has_timeline and self._music_bar.isVisible()
        if self._music_progress.isVisible() != show_prog:
            self._music_progress.setVisible(show_prog)
        if show_prog:
            self._music_progress.setValue(int(round(ratio * 1000)))

    def _on_music_updated(self) -> None:
        self._refresh_music_ui()
        if self._free_pet_window is not None:
            self._free_pet_window.set_live_signals(
                self.health.mood_state, self.health.cpu_temp_c,
                self.music.is_music_playing, self.music.is_video_playing,
            )
        if self._stage_widget is not None and self._active_stage_mode == "pet":
            self._stage_widget.set_live_signals(  # type: ignore[attr-defined]
                self.health.mood_state, self.health.cpu_temp_c,
                self.music.is_music_playing, self.music.is_video_playing,
            )

    def _refresh_music_ui(self) -> None:
        vis = self.cfg.get("musicVisibility", "active")
        show = False
        if self.music.has_player:
            if vis == "always":
                show = True
            elif vis == "active":
                show = bool(self.music.track) or self.music.is_playing or self.music.is_paused
            else:
                show = self.music.is_playing or (self._hovered and self.music.is_paused and bool(self.music.track))

        # Place music bar in requested slot (above_clock | below_clock | bottom)
        pos = self.cfg.get("musicPosition", "below_clock")
        target_slot = (
            self._music_slot_above if pos == "above_clock"
            else (self._music_slot_bottom if pos == "bottom" else self._music_slot_below)
        )
        al = self.cfg.get("clockAlignment", "center")
        qt_al = Qt.AlignmentFlag.AlignLeft if al == "left" else (Qt.AlignmentFlag.AlignRight if al == "right" else Qt.AlignmentFlag.AlignHCenter)
        for slot in (self._music_slot_above, self._music_slot_below, self._music_slot_bottom):
            if slot is not target_slot and slot.indexOf(self._music_bar) >= 0:
                slot.removeWidget(self._music_bar)
        if target_slot.indexOf(self._music_bar) < 0:
            target_slot.addWidget(self._music_bar, 0, qt_al)
        else:
            target_slot.setAlignment(self._music_bar, qt_al)

        self._music_bar.setVisible(show)
        if not show:
            return

        cols = self._colors()
        style = self.cfg.get("musicLayoutStyle", "card") or "card"
        size_preset = self.cfg.get("musicSizePreset", "normal") or "normal"
        art_shape = self.cfg.get("musicArtShape", "rounded") or "rounded"
        is_pill = style == "pill"
        is_transparent = style == "transparent"
        is_vinyl = style == "vinyl"
        is_compact = size_preset == "compact"
        is_large = size_preset == "large"

        card_h = (40 if is_pill else 44) if is_compact else ((56 if is_pill else 64) if is_large else (46 if is_pill else 54))
        cover_s = (28 if is_pill else 30) if is_compact else ((40 if is_pill else 46) if is_large else (32 if is_pill else 38))
        cover_r = (cover_s / 2.0) if (is_vinyl or art_shape == "circle") else (2.0 if art_shape == "square" else (6.0 if is_compact else 8.0))
        btn_s = 22 if is_compact else (30 if is_large else 26)
        btn_p = 26 if is_compact else (34 if is_large else 30)
        max_w = max(220, min(520, int(self.cfg.get("musicMaxWidth", 340))))
        bg_op = max(0.0, min(0.92, float(self.cfg.get("musicBgOpacity", 0.56))))
        rad = (card_h // 2) if is_pill else min(card_h // 2, max(0, int(self.cfg.get("musicCornerRadius", 14))))

        card_hex = safe_hex(self.cfg.get("musicCardColor", ""), "#0f121f")
        accent_hex = safe_hex(self.cfg.get("musicAccentColor", ""), cols["accent"])
        cc = QColor(card_hex)
        ac = QColor(accent_hex)

        self._music_bar.setMaximumWidth(max_w)
        self._music_bar.setMinimumHeight(card_h)
        pad_x = 12 if is_pill else 10
        pad_y = 4 if is_compact else 6
        self._music_row.setContentsMargins(pad_x, pad_y, pad_x, pad_y)

        bg_css = "transparent" if is_transparent else f"rgba({cc.red()}, {cc.green()}, {cc.blue()}, {int(round(bg_op * 255))})"
        bd_css = "none" if is_transparent else f"1px solid rgba({ac.red()}, {ac.green()}, {ac.blue()}, {130 if self.music.is_playing else 55})"
        music_css_key = (bg_css, bd_css, rad, cols["music"], accent_hex, btn_s)
        if music_css_key != self._last_music_css_key:
            self._last_music_css_key = music_css_key
            self._music_bar.setStyleSheet(
                f"QWidget#musicCard {{ background: {bg_css}; border: {bd_css}; border-radius: {rad}px; }}"
                f"QLabel {{ border: none; background: transparent; color: {cols['music']}; }}"
                f"QPushButton {{ color: {cols['music']}; background: rgba({ac.red()},{ac.green()},{ac.blue()},48); border: none; border-radius: {btn_s // 2}px; }}"
                f"QPushButton:hover {{ background: rgba({ac.red()},{ac.green()},{ac.blue()},110); }}"
                f"QProgressBar {{ border: none; background: rgba(255,255,255,30); border-radius: 1px; }}"
                f"QProgressBar::chunk {{ background: {accent_hex}; border-radius: 1px; }}"
            )

        ui_fam = self.cfg.get("uiFontFamily") or self.cfg.get("clockFontFamily") or "Segoe UI"
        font_key = (ui_fam, size_preset)
        if font_key != self._last_music_font_key:
            self._last_music_font_key = font_key
            tf = QFont(ui_fam)
            tf.setPointSizeF(9.0 if is_compact else (11.0 if is_large else 10.0))
            tf.setWeight(QFont.Weight.DemiBold)
            self._track_label.setFont(tf)

            sf = QFont(ui_fam)
            sf.setPointSizeF(7.8 if is_compact else (9.2 if is_large else 8.5))
            self._artist_label.setFont(sf)

        tf = self._track_label.font()
        sf = self._artist_label.font()

        show_art = bool(self.cfg.get("musicShowAlbumArt", True))
        show_controls = bool(self.cfg.get("musicShowControls", True))
        effective_bar_w = min(max_w, max(200, self.width() - 28))
        reserved_w = pad_x * 2 + (cover_s + 8 if show_art else 0) + (btn_s * 2 + btn_p + 16 if show_controls else 0) + 12
        avail_text_w = max(80, effective_bar_w - reserved_w)

        raw_track = self.music.track or self.music.identity or "Música"
        elided_track = QFontMetrics(tf).elidedText(raw_track, Qt.TextElideMode.ElideRight, avail_text_w)
        if self._track_label.text() != elided_track:
            self._track_label.setText(elided_track)
            self._track_label.setToolTip(raw_track)

        show_artist = bool(self.cfg.get("musicShowArtist", True))
        show_album = bool(self.cfg.get("musicShowAlbum", False))
        show_badge = bool(self.cfg.get("musicShowPlayerBadge", False))
        sub_parts: list[str] = []
        if show_artist:
            sub_parts.append(self.music.artist or ("Reproduciendo" if self.music.is_playing else "En pausa"))
            if show_album and self.music.album and self.music.album != self.music.artist:
                sub_parts.append(self.music.album)
        if show_badge and self.music.identity:
            sub_parts.append(self.music.identity)
        raw_sub = " · ".join(sub_parts)
        elided_sub = QFontMetrics(sf).elidedText(raw_sub, Qt.TextElideMode.ElideRight, avail_text_w)
        if self._artist_label.text() != elided_sub:
            self._artist_label.setText(elided_sub)
        self._artist_label.setVisible(bool(sub_parts))

        self._controls_box.setVisible(show_controls)
        self._prev_trk_btn.setFixedSize(btn_s, btn_s)
        self._play_trk_btn.setFixedSize(btn_p, btn_p)
        self._next_trk_btn.setFixedSize(btn_s, btn_s)
        play_glyph = "⏸" if self.music.is_playing else "▶"
        if self._play_trk_btn.text() != play_glyph:
            self._play_trk_btn.setText(play_glyph)

        show_prog = bool(self.cfg.get("musicShowProgressBar", True)) and self.music.has_timeline
        self._music_progress.setVisible(show_prog)
        if show_prog:
            self._music_progress.setValue(int(round(self.music.progress_ratio * 1000)))

        self._cover_label.setVisible(show_art)
        if show_art:
            has_cover = self.music.cover_pixmap is not None and not self.music.cover_pixmap.isNull()
            cover_key = (
                id(self.music.cover_pixmap) if has_cover else None,
                cover_s, round(cover_r, 1), is_vinyl, accent_hex, is_compact,
            )
            if cover_key != self._last_cover_render_key:
                self._last_cover_render_key = cover_key
                self._cover_label.setFixedSize(cover_s, cover_s)
                if has_cover and self.music.cover_pixmap is not None:
                    self._cover_label.setStyleSheet("border: none; background: transparent;")
                    self._cover_label.setPixmap(_round_pixmap(self.music.cover_pixmap, cover_s, cover_r, is_vinyl, accent_hex))
                else:
                    self._cover_label.setPixmap(QPixmap())
                    self._cover_label.setStyleSheet(
                        f"background: rgba({ac.red()},{ac.green()},{ac.blue()},48); "
                        f"border: 1px solid rgba({ac.red()},{ac.green()},{ac.blue()},95); "
                        f"border-radius: {int(cover_r)}px; color: {accent_hex}; font-size: {12 if is_compact else 15}px;"
                    )
                    self._cover_label.setText("♪")

    def _dock_pet_to_widget(self) -> None:
        self.cfg["petFreeRoam"] = False
        self.apply_config(self.cfg, persist=True)

    def _sync_stage_loader(self, cols: dict[str, str]) -> None:
        want = self.cfg.get("stageMode", "pet")
        free_roam = bool(self.cfg.get("petFreeRoam", True))
        want_free_window = (want == "pet" and free_roam)
        want_embedded = want if not want_free_window else "none"
        pos = self.cfg.get("clockPosition", "top")
        target_slot = self._top_slot if pos == "bottom" else self._bottom_slot
        other_slot = self._bottom_slot if pos == "bottom" else self._top_slot

        # Manage independent free-roam pet window (0 MB when disabled)
        if want_free_window:
            if self._free_pet_window is None:
                from free_pet_window import FreePetWindow

                self._free_pet_window = FreePetWindow(bool(self.cfg.get("petAlwaysOnTop", True)))
                self._free_pet_window.configure_requested.connect(self.open_settings)
                self._free_pet_window.dock_to_widget_requested.connect(self._dock_pet_to_widget)
                self._free_pet_window.quit_requested.connect(self._quit_app)
                self._free_pet_window.show()
            self._free_pet_window.apply_config(self.cfg, cols["music"], cols["accent"])
            self._free_pet_window.set_live_signals(
                self.health.mood_state, self.health.cpu_temp_c,
                self.music.is_music_playing, self.music.is_video_playing,
            )
        elif self._free_pet_window is not None:
            self._free_pet_window.close()
            self._free_pet_window.deleteLater()
            self._free_pet_window = None

        # Manage embedded stage widget inside main window (lazy imports -> 0 MB & 0 ms when unused)
        if want_embedded != self._active_stage_mode:
            if self._stage_widget is not None:
                if self._active_stage_mode == "media":
                    self._stage_widget.cleanup()  # type: ignore[attr-defined]
                self._stage_widget.setParent(None)
                self._stage_widget.deleteLater()
                self._stage_widget = None
            self._active_stage_mode = want_embedded
            if want_embedded == "pet":
                from pet_stage import PetStageWidget

                self._stage_widget = PetStageWidget(self, free_mode=False)
            elif want_embedded == "media":
                from media_stage import MediaStageWidget

                self._stage_widget = MediaStageWidget(self)

        has_embedded = self._stage_widget is not None
        if self._stage_widget is not None:
            if other_slot.indexOf(self._stage_widget) >= 0:
                other_slot.removeWidget(self._stage_widget)
            if target_slot.indexOf(self._stage_widget) < 0:
                target_slot.addWidget(self._stage_widget, 1)

            if self._active_stage_mode == "pet":
                self._stage_widget.apply_config(self.cfg, cols["music"], cols["accent"])  # type: ignore[attr-defined]
                self._stage_widget.set_live_signals(  # type: ignore[attr-defined]
                    self.health.mood_state, self.health.cpu_temp_c,
                    self.music.is_music_playing, self.music.is_video_playing,
                )
            elif self._active_stage_mode == "media":
                self._stage_widget.apply_config(self.cfg, cols["music"], cols["accent"], self.health.on_battery)  # type: ignore[attr-defined]

        # Balance vertical stretch cleanly for clockPosition = top | center | bottom
        top_stage_active = has_embedded and pos == "bottom"
        bottom_stage_active = has_embedded and pos != "bottom"
        self._top_spacer.setVisible(pos != "top" and not top_stage_active)
        self._bottom_spacer.setVisible(pos != "bottom" and not bottom_stage_active)
        self._root_layout.setStretchFactor(self._top_spacer, 1 if self._top_spacer.isVisible() else 0)
        self._root_layout.setStretchFactor(self._top_slot, 1 if top_stage_active else 0)
        self._root_layout.setStretchFactor(self._bottom_slot, 1 if bottom_stage_active else 0)
        self._root_layout.setStretchFactor(self._bottom_spacer, 1 if self._bottom_spacer.isVisible() else 0)
        self._quick_bar.raise_()
        self._size_grip.raise_()

    def open_settings(self) -> None:
        if self._settings_dialog is not None and self._settings_dialog.isVisible():
            self._settings_dialog.raise_()
            self._settings_dialog.activateWindow()
            return
        from config_dialog import ConfigDialog

        dlg = ConfigDialog(self.cfg, None)
        dlg.config_applied.connect(lambda c: self.apply_config(c, persist=True))
        self._settings_dialog = dlg
        dlg.show()

    def _quit_app(self) -> None:
        self.cfg["winX"] = self.x()
        self.cfg["winY"] = self.y()
        self.cfg["winWidth"] = self.width()
        self.cfg["winHeight"] = self.height()
        save_config(self.cfg)
        if self._free_pet_window is not None:
            self._free_pet_window.close()
            self._free_pet_window.deleteLater()
            self._free_pet_window = None
        if self._stage_widget is not None and self._active_stage_mode == "media":
            self._stage_widget.cleanup()  # type: ignore[attr-defined]
        if self._tray is not None:
            self._tray.hide()
        QApplication.quit()

    def contextMenuEvent(self, event) -> None:
        menu = QMenu(self)
        act_cfg = menu.addAction("⚙ Configurar KStage...")
        act_lock = menu.addAction("🔒 Desbloquear posición" if self.cfg.get("locked") else "🔒 Bloquear posición")
        menu.addSeparator()
        act_quit = menu.addAction("Salir")
        chosen = menu.exec(event.globalPos())
        if chosen == act_cfg:
            self.open_settings()
        elif chosen == act_lock:
            self._toggle_lock(not bool(self.cfg.get("locked")))
        elif chosen == act_quit:
            self._quit_app()

    def enterEvent(self, event) -> None:
        self._hovered = True
        if self.cfg.get("showQuickBar", True):
            self._quick_bar.setGeometry(6, 4, max(40, self.width() - 12), 28)
            self._quick_bar.setVisible(True)
            self._quick_bar.raise_()
        self._size_grip.setVisible(not bool(self.cfg.get("locked", False)))
        self._size_grip.raise_()
        if self.cfg.get("healthDisplayMode", "smart") in ("smart", "hover"):
            self._refresh_health_ui()
        if self.cfg.get("musicVisibility", "active") == "playing":
            self._refresh_music_ui()
        super().enterEvent(event)

    def leaveEvent(self, event) -> None:
        self._hovered = False
        self._quick_bar.setVisible(False)
        self._size_grip.setVisible(False)
        if self.cfg.get("healthDisplayMode", "smart") in ("smart", "hover"):
            self._refresh_health_ui()
        if self.cfg.get("musicVisibility", "active") == "playing":
            self._refresh_music_ui()
        super().leaveEvent(event)

    def resizeEvent(self, event) -> None:
        super().resizeEvent(event)
        self._quick_bar.setGeometry(6, 4, max(40, self.width() - 12), 28)
        self._quick_bar.raise_()
        self._size_grip.move(self.width() - 16, self.height() - 16)
        self._size_grip.raise_()
        self.cfg["winWidth"] = self.width()
        self.cfg["winHeight"] = self.height()
        if self._music_bar.isVisible():
            self._resize_music_timer.start()

    def mousePressEvent(self, event) -> None:
        if event.button() == Qt.MouseButton.LeftButton and not self.cfg.get("locked", False):
            self._dragging_window = True
            self._drag_offset = event.globalPosition().toPoint() - self.frameGeometry().topLeft()
            event.accept()
            return
        super().mousePressEvent(event)

    def mouseMoveEvent(self, event) -> None:
        if self._dragging_window:
            self.move(event.globalPosition().toPoint() - self._drag_offset)
            event.accept()
            return
        super().mouseMoveEvent(event)

    def mouseReleaseEvent(self, event) -> None:
        if self._dragging_window:
            self._dragging_window = False
            self.cfg["winX"] = self.x()
            self.cfg["winY"] = self.y()
            save_config(self.cfg)
            event.accept()
            return
        super().mouseReleaseEvent(event)

    def paintEvent(self, _event) -> None:
        painter = QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)
        style = self.cfg.get("backdropStyle", "none")
        if style == "none":
            # Paint 1/255 alpha (visually 100% invisible) so Win32 layered-window hit-testing stays cohesive
            # and never flickers enter/leave between clock digits when dragging, hovering, or right-clicking!
            painter.setPen(Qt.PenStyle.NoPen)
            painter.setBrush(QColor(0, 0, 0, 1))
            painter.drawRect(self.rect())
            painter.end()
            return
        op = float(self.cfg.get("backdropOpacity", 0.34))
        rad = float(self.cfg.get("cornerRadius", 22))
        cols = self._colors()
        ac = QColor(cols["accent"])
        if style == "glass":
            painter.setBrush(QColor(20, 23, 36, int(255 * op)))
            painter.setPen(QPen(QColor(ac.red(), ac.green(), ac.blue(), 75), 1.0))
        else:
            painter.setBrush(QColor(10, 12, 20, int(255 * min(0.85, op + 0.14))))
            painter.setPen(Qt.PenStyle.NoPen)
        painter.drawRoundedRect(QRectF(1, 1, self.width() - 2, self.height() - 2), rad, rad)
        painter.end()


def main() -> int:
    if sys.platform == "win32":
        try:
            import ctypes

            ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID("org.pham.kstage")
        except Exception:
            pass
    app = QApplication(sys.argv)
    app.setApplicationName("KStage")
    app.setWindowIcon(_load_app_icon())
    app.setQuitOnLastWindowClosed(False)

    win = KStageWindow()
    win.show()
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
