"""Independent full-screen free-roaming transparent overlay window for KStage Windows."""

from __future__ import annotations

from PyQt6.QtCore import QRect, Qt, pyqtSignal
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

        self.setAttribute(Qt.WidgetAttribute.WA_TranslucentBackground, True)
        self._apply_flags(initial=True)

        lay = QVBoxLayout(self)
        lay.setContentsMargins(0, 0, 0, 0)
        self.pet = PetStageWidget(self, free_mode=True)
        self.pet.world_pos_changed.connect(self._sync_window_position)
        lay.addWidget(self.pet)

        self._update_screen_bounds()

    def _apply_flags(self, initial: bool = False) -> None:
        flags = Qt.WindowType.FramelessWindowHint | Qt.WindowType.Tool
        if self._always_on_top:
            flags |= Qt.WindowType.WindowStaysOnTopHint
        else:
            flags |= Qt.WindowType.WindowStaysOnBottomHint
        self.setWindowFlags(flags)
        if not initial:
            self.show()

    def _desktop_rect(self) -> QRect:
        screens = QApplication.screens()
        if not screens:
            return QRect(0, 0, 1280, 720)
        if len(screens) == 1:
            return screens[0].availableGeometry()
        # Combine available geometries across monitors so the pet can be dragged freely across screens
        combined = QRect(screens[0].availableGeometry())
        for sc in screens[1:]:
            combined = combined.united(sc.availableGeometry())
        return combined

    def _update_screen_bounds(self) -> None:
        sz = int(self.pet.effective_pet_size)
        w = sz + self._pad_x * 2
        h = sz + self._pad_top + self._pad_bottom
        self.setFixedSize(w, h)
        self.pet.set_world_rect(self._desktop_rect())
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

    def set_live_signals(self, health_mood: str, health_temp_c: int, music_playing: bool) -> None:
        self.pet.set_live_signals(health_mood, health_temp_c, music_playing)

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
