"""Independent full-screen free-roaming transparent overlay window for KStage Windows.

Features safe per-monitor availableGeometry clamping (prevents falling into invisible dead space
on multi-monitor setups with mismatched heights) and non-focus-stealing overlay flags.
"""

from __future__ import annotations

from PyQt6.QtCore import QPoint, QRect, Qt, pyqtSignal
from PyQt6.QtWidgets import QApplication, QMenu, QVBoxLayout, QWidget

from pet_stage import PetStageWidget


class FreePetWindow(QWidget):
    configure_requested = pyqtSignal()
    dock_to_widget_requested = pyqtSignal()
    quit_requested = pyqtSignal()

    def __init__(self, always_on_top: bool = True) -> None:
        super().__init__(None)
        self._always_on_top = always_on_top
        self._pad_x = 56
        self._pad_top = 64
        self._pad_bottom = 12
        self._current_screen_rect: QRect | None = None

        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WidgetAttribute.WA_ShowWithoutActivating, True)
        self._apply_flags(initial=True)

        lay = QVBoxLayout(self)
        lay.setContentsMargins(0, 0, 0, 0)
        self.pet = PetStageWidget(self, free_mode=True)
        self.pet.world_pos_changed.connect(self._sync_window_position)
        self.pet.drag_screen_check.connect(self._on_drag_screen_check)
        lay.addWidget(self.pet)

        app = QApplication.instance()
        if isinstance(app, QApplication):
            app.screenAdded.connect(lambda _s: self._update_screen_bounds())
            app.screenRemoved.connect(lambda _s: self._update_screen_bounds())

        self._update_screen_bounds()

    def _apply_flags(self, initial: bool = False) -> None:
        flags = (
            Qt.WindowType.FramelessWindowHint
            | Qt.WindowType.Tool
            | Qt.WindowType.WindowDoesNotAcceptFocus
        )
        if self._always_on_top:
            flags |= Qt.WindowType.WindowStaysOnTopHint
        else:
            flags |= Qt.WindowType.WindowStaysOnBottomHint
        self.setWindowFlags(flags)
        if not initial:
            self.show()

    def _active_monitor_rect(self, gx: int | None = None, gy: int | None = None) -> QRect:
        if gx is not None and gy is not None:
            sc = QApplication.screenAt(QPoint(gx, gy))
            if sc is not None:
                return sc.availableGeometry()
        if self._current_screen_rect is not None:
            cx = self._current_screen_rect.center().x()
            cy = self._current_screen_rect.center().y()
            sc = QApplication.screenAt(QPoint(cx, cy))
            if sc is not None:
                return sc.availableGeometry()
        prim = QApplication.primaryScreen()
        if prim is not None:
            return prim.availableGeometry()
        screens = QApplication.screens()
        if screens:
            return screens[0].availableGeometry()
        return QRect(0, 0, 1280, 720)

    def _on_drag_screen_check(self, gx: int, gy: int) -> None:
        if self._current_screen_rect is not None and self._current_screen_rect.contains(gx, gy):
            return
        sc = QApplication.screenAt(QPoint(gx, gy))
        if sc is None:
            return
        new_rect = sc.availableGeometry()
        if self._current_screen_rect != new_rect:
            self._current_screen_rect = QRect(new_rect)
            self.pet.world_rect = QRect(new_rect)

    def _update_screen_bounds(self) -> None:
        sz = int(self.pet.effective_pet_size)
        w = sz + self._pad_x * 2
        h = sz + self._pad_top + self._pad_bottom
        self.setFixedSize(w, h)
        rect = self._active_monitor_rect()
        self._current_screen_rect = QRect(rect)
        self.pet.set_world_rect(rect)
        self._sync_window_position(self.pet.pet_x, self.pet.pet_y)

    def _sync_window_position(self, pet_x: float, pet_y: float) -> None:
        rect = self.pet.world_rect
        wx = max(rect.left(), min(max(rect.left(), rect.right() + 1 - self.width()), int(round(pet_x - self._pad_x))))
        wy = max(rect.top(), min(max(rect.top(), rect.bottom() + 1 - self.height()), int(round(pet_y - self._pad_top))))
        self.pet.window_origin_x = float(wx)
        self.pet.window_origin_y = float(wy)
        if self.x() != wx or self.y() != wy:
            self.move(wx, wy)

    def apply_config(self, cfg: dict, text_hex: str, accent_hex: str) -> None:
        want_top = bool(cfg.get("petAlwaysOnTop", True))
        if want_top != self._always_on_top:
            self._always_on_top = want_top
            self._apply_flags(initial=False)
        self.pet.apply_config(cfg, text_hex, accent_hex)
        self._update_screen_bounds()

    def set_live_signals(
        self,
        health_mood: str,
        health_temp_c: int,
        music_playing: bool,
        video_playing: bool = False,
    ) -> None:
        self.pet.set_live_signals(health_mood, health_temp_c, music_playing, video_playing)

    def contextMenuEvent(self, event) -> None:
        menu = QMenu(self)
        act_cfg = menu.addAction("⚙ Configurar KStage...")
        act_dock = menu.addAction("📦 Devolver mascota dentro del widget")
        menu.addSeparator()
        act_quit = menu.addAction("Salir de KStage")
        chosen = menu.exec(event.globalPos())
        if chosen == act_cfg:
            self.configure_requested.emit()
        elif chosen == act_dock:
            self.dock_to_widget_requested.emit()
        elif chosen == act_quit:
            self.quit_requested.emit()
