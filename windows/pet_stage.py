"""Interactive desktop PetStage for Windows (PyQt6) — strict Idle = 0 FPS physics, pixel dance & tablet mode."""

from __future__ import annotations

import math
import random
import re
import time
from pathlib import Path

from PyQt6.QtCore import QPointF, QRect, QRectF, Qt, QTimer, pyqtSignal
from PyQt6.QtGui import QColor, QFont, QMovie, QPainter, QPen, QPixmap
from PyQt6.QtWidgets import QWidget

from pixel_pet_canvas import draw_pixel_pet, draw_vector_kumo


class PetStageWidget(QWidget):
    world_pos_changed = pyqtSignal(float, float)
    drag_screen_check = pyqtSignal(int, int)

    def __init__(self, parent: QWidget | None = None, free_mode: bool = False) -> None:
        super().__init__(parent)
        self.setMouseTracking(True)
        self.setMinimumHeight(104)

        self.free_mode: bool = free_mode
        self.world_rect: QRect = QRect(0, 0, 1280, 720)
        self.window_origin_x: float = 0.0
        self.window_origin_y: float = 0.0

        # Settings
        self.pet_name: str = "Kumo"
        self.avatar_mode: str = "cat"
        self.custom_image_path: str = ""
        self.pet_size: int = 96
        self.auto_wander: bool = True
        self.react_to_health: bool = True
        self.react_to_music: bool = True
        self.show_bubbles: bool = True
        self.health_mood: str = "calm"
        self.health_temp_c: int = -1
        self.music_playing: bool = False
        self.video_playing: bool = False
        self.ui_font_family: str = ""
        self.text_color: QColor = QColor("#f8fafc")
        self.accent_color: QColor = QColor("#c4b5fd")

        # Physics & animation state
        self.pet_x: float = 0.0
        self.pet_y: float = 0.0
        self.vx: float = 0.0
        self.vy: float = 0.0
        self._init_pos: bool = False
        self.is_grabbed: bool = False
        self.is_lifted: bool = False
        self.is_airborne: bool = False
        self.is_thrown: bool = False
        self._landed_bubble_shown: bool = False
        self.facing_right: bool = True
        self.is_blinking: bool = False
        self.lift_tilt: float = 0.0
        self.squash_x: float = 1.0
        self.squash_y: float = 1.0
        self.spin_angle: float = 0.0
        self.spin_scale: float = 1.0
        self.groove_offset_y: float = 0.0
        self.dance_tilt: float = 0.0
        self.dance_move: int = 0
        self.dance_beat: int = 0
        self._dance_cycle_count: int = 0
        self.dance_burst_active: bool = False
        self.tablet_frame: int = 0
        self.walk_bob_y: float = 0.0
        self.walk_step: int = 0
        self.drop_peak_y: float = 0.0

        # Reactions & bubbles
        self.reaction_state: str = "none"
        self.bubble_text: str = ""
        self._last_reaction_idx: int = -1
        self._last_idle_idx: int = -1
        self._rapid_poke_count: int = 0
        self._last_poke_ms: float = 0.0
        self._look_steps: int = 0

        # Stroll interpolation
        self._walking: bool = False
        self._walk_start_x: float = 0.0
        self._walk_target_x: float = 0.0
        self._walk_start_t: float = 0.0
        self._walk_duration: float = 1.0

        # Spin & squash timing
        self._spinning: bool = False
        self._spin_start_t: float = 0.0
        self._squashing: bool = False
        self._squash_start_t: float = 0.0
        self._squash_from_x: float = 1.0
        self._squash_from_y: float = 1.0

        # Drag state & Win32 high-frequency mouse throttling
        self._last_drag_pos: QPointF = QPointF()
        self._last_drag_t: float = 0.0
        self._last_drag_paint_t: float = 0.0
        self._last_screen_check_t: float = 0.0
        self._drag_dist: float = 0.0
        self._last_notified_pos: tuple[int, int] | None = None

        # Pre-built reusable fonts (zero QFont allocation per 60 FPS paintEvent)
        self._note_font_big = QFont()
        self._note_font_big.setPointSize(12)
        self._note_font_big.setBold(True)
        self._note_font_small = QFont()
        self._note_font_small.setPointSize(10)
        self._note_font_small.setBold(True)
        self._bubble_font_pixel = QFont("Consolas")
        self._bubble_font_pixel.setPointSize(9)
        self._bubble_font_pixel.setBold(True)
        self._bubble_font_ui = QFont("Segoe UI")
        self._bubble_font_ui.setPointSize(9)
        self._bubble_font_ui.setBold(True)

        # Custom sprite / GIF loader (lazy)
        self._custom_movie: QMovie | None = None
        self._custom_pixmap: QPixmap | None = None
        self._loaded_custom_path: str = ""

        # 4 staggered floating musical notes (active ONLY while music plays -> 0 FPS at rest)
        self._music_start_t: float = time.monotonic()
        self._notes_cfg = [
            {"glyph": "♪", "side": 1, "spawn": 0.74, "dx": 14.0, "dy": -32.0, "sway": 5.0, "tilt": 11.0, "cycle": 0},
            {"glyph": "♫", "side": -1, "spawn": 0.16, "dx": -14.0, "dy": -34.0, "sway": -5.0, "tilt": -10.0, "cycle": 0},
            {"glyph": "♬", "side": 1, "spawn": 0.68, "dx": 16.0, "dy": -36.0, "sway": 6.0, "tilt": 12.0, "cycle": 0},
            {"glyph": "♩", "side": -1, "spawn": 0.20, "dx": -12.0, "dy": -30.0, "sway": -4.5, "tilt": -9.0, "cycle": 0},
        ]

        # Single gated 60 Hz animation tick: runs ONLY when physics/walk/spin/squash/notes are active!
        # Strict Idle = 0 FPS when everything is at rest.
        self._anim_timer = QTimer(self)
        self._anim_timer.setInterval(16)
        self._anim_timer.timeout.connect(self._on_anim_frame)
        self._last_frame_t: float = time.monotonic()

        # Discrete 8-bit pixel-art dance choreographer (~4.25 Hz ONLY while dancing; 0 FPS at rest!)
        self._dance_timer = QTimer(self)
        self._dance_timer.setInterval(235)
        self._dance_timer.timeout.connect(self._on_dance_beat)

        # One-shot burst timer so the pet dances ~9.5-15.5s, then resumes roaming & random expressions!
        self._dance_burst_timer = QTimer(self)
        self._dance_burst_timer.setSingleShot(True)
        self._dance_burst_timer.timeout.connect(self._on_dance_burst_end)

        # Cozy 8-bit tablet video ticker (~2.6 Hz ONLY while watching a video; 0 FPS otherwise!)
        self._tablet_timer = QTimer(self)
        self._tablet_timer.setInterval(380)
        self._tablet_timer.timeout.connect(self._on_tablet_tick)

        # Low-frequency discrete event timers (zero continuous CPU)
        self._wander_timer = QTimer(self)
        self._wander_timer.setInterval(2600)
        self._wander_timer.timeout.connect(self._on_wander_tick)
        self._wander_timer.start()

        self._look_timer = QTimer(self)
        self._look_timer.setInterval(680)
        self._look_timer.timeout.connect(self._on_look_tick)

        self._blink_timer = QTimer(self)
        self._blink_timer.setInterval(4400)
        self._blink_timer.timeout.connect(self._on_blink_start)
        self._blink_timer.start()

        self._blink_end_timer = QTimer(self)
        self._blink_end_timer.setSingleShot(True)
        self._blink_end_timer.setInterval(135)
        self._blink_end_timer.timeout.connect(self._on_blink_end)

        self._reaction_reset_timer = QTimer(self)
        self._reaction_reset_timer.setSingleShot(True)
        self._reaction_reset_timer.timeout.connect(self._on_reaction_reset)

        self._bubble_hide_timer = QTimer(self)
        self._bubble_hide_timer.setSingleShot(True)
        self._bubble_hide_timer.timeout.connect(self._on_bubble_hide)

        self._lift_tilt_decay_timer = QTimer(self)
        self._lift_tilt_decay_timer.setSingleShot(True)
        self._lift_tilt_decay_timer.setInterval(110)
        self._lift_tilt_decay_timer.timeout.connect(self._on_lift_tilt_decay)

    @property
    def is_pixel_avatar(self) -> bool:
        return self.avatar_mode not in ("kumo", "custom")

    @property
    def effective_pet_size(self) -> float:
        if self.free_mode:
            return max(48.0, min(180.0, float(self.pet_size)))
        h = self.height()
        if h > 0:
            return max(48.0, min(float(self.pet_size), float(h - 14)))
        return float(self.pet_size)

    @property
    def min_x(self) -> float:
        return float(self.world_rect.left()) if self.free_mode else 0.0

    @property
    def max_x(self) -> float:
        if self.free_mode:
            return max(self.min_x, float(self.world_rect.right() + 1) - self.effective_pet_size)
        return max(0.0, self.width() - self.effective_pet_size)

    @property
    def ceiling_y(self) -> float:
        return float(self.world_rect.top()) if self.free_mode else 0.0

    @property
    def floor_y(self) -> float:
        if self.free_mode:
            return max(self.ceiling_y, float(self.world_rect.bottom() + 1) - self.effective_pet_size - 12.0)
        return max(0.0, self.height() - self.effective_pet_size - 6.0)

    @property
    def visual_pet_x(self) -> float:
        return (self.pet_x - self.window_origin_x) if self.free_mode else self.pet_x

    @property
    def visual_pet_y(self) -> float:
        return (self.pet_y - self.window_origin_y) if self.free_mode else self.pet_y

    def set_world_rect(self, rect: QRect) -> None:
        self.world_rect = QRect(rect)
        self._ensure_bounds()
        self._notify_world_pos()

    def _notify_world_pos(self, force: bool = False) -> None:
        if not self.free_mode:
            return
        pos_key = (int(round(self.pet_x)), int(round(self.pet_y)))
        if force or pos_key != self._last_notified_pos:
            self._last_notified_pos = pos_key
            self.world_pos_changed.emit(self.pet_x, self.pet_y)

    @property
    def wearing_headphones(self) -> bool:
        return self.react_to_music and self.music_playing

    @property
    def show_music_notes(self) -> bool:
        return self.react_to_music and self.music_playing and not self.is_lifted

    @property
    def music_mode_active(self) -> bool:
        return self.react_to_music and self.music_playing

    @property
    def video_activity_lock(self) -> bool:
        return self.react_to_music and self.video_playing and not self.music_playing

    @property
    def is_dancing(self) -> bool:
        return (
            self.show_music_notes
            and (self.dance_burst_active or not self.auto_wander)
            and not self.is_grabbed
            and not self.is_airborne
            and not self._walking
            and self.reaction_state == "none"
        )

    @property
    def is_grooving(self) -> bool:
        return self.is_dancing

    @property
    def is_watching_video(self) -> bool:
        return (
            self.video_activity_lock
            and not self.is_grabbed
            and not self.is_lifted
            and not self.is_airborne
            and not self._walking
            and self.reaction_state == "none"
        )

    @property
    def effective_expression(self) -> str:
        if self.is_lifted:
            return "lifted"
        if self.reaction_state == "landed":
            return "landed"
        if self.is_thrown and self.is_airborne:
            return "falling"
        if self.reaction_state != "none":
            return self.reaction_state
        if self.is_airborne:
            return "excited"
        if self.react_to_health:
            if self.health_mood in ("hot", "low_battery", "heavy"):
                return self.health_mood
        if self.is_dancing:
            return "music"
        if self.is_watching_video:
            return "watching"
        return "idle"

    def start_dance_burst(self, duration_ms: int | None = None) -> None:
        if not self.music_mode_active or self.is_grabbed or self.is_lifted or self.is_airborne or self.reaction_state != "none":
            return
        if self.react_to_health and self.health_mood in ("hot", "low_battery"):
            return
        self.dance_burst_active = True
        self._walking = False
        self.walk_step = 0
        self.walk_bob_y = 0.0
        self.dance_move = (self.dance_move + 1 + random.randrange(3)) % 4
        self.dance_beat = 0
        self._dance_cycle_count = 0
        dur = duration_ms if duration_ms is not None else (9500 + random.randint(0, 6000))
        self._dance_burst_timer.start(dur)
        self._sync_anim_loop()
        self.update()

    def apply_config(self, cfg: dict, text_hex: str, accent_hex: str) -> None:
        self.pet_name = cfg.get("petName", "Kumo") or "Kumo"
        self.avatar_mode = cfg.get("petAvatarMode", "cat") or "cat"
        self.custom_image_path = cfg.get("petCustomImage", "") or ""
        self.pet_size = int(cfg.get("petSize", 96))
        self.auto_wander = bool(cfg.get("petAutoWander", True))
        self.react_to_health = bool(cfg.get("petReactToHealth", True))
        self.react_to_music = bool(cfg.get("petReactToMusic", True))
        self.show_bubbles = bool(cfg.get("petShowBubbles", True))
        self.ui_font_family = cfg.get("uiFontFamily", "") or ""
        self._bubble_font_ui = QFont(self.ui_font_family or "Segoe UI")
        self._bubble_font_ui.setPointSize(9)
        self._bubble_font_ui.setBold(True)
        self.text_color = QColor(text_hex)
        self.accent_color = QColor(accent_hex)
        if not self.react_to_music:
            self.dance_burst_active = False
            self._dance_burst_timer.stop()
        self._sync_custom_asset()
        self._ensure_bounds()
        self._sync_anim_loop()
        self.update()

    def set_live_signals(
        self,
        health_mood: str,
        health_temp_c: int,
        music_playing: bool,
        video_playing: bool = False,
    ) -> None:
        mp = bool(music_playing)
        vp = bool(video_playing)
        if (
            health_mood == self.health_mood
            and health_temp_c == self.health_temp_c
            and mp == self.music_playing
            and vp == self.video_playing
        ):
            return

        prev_mood = self.health_mood
        prev_music_active = self.music_mode_active
        prev_video_lock = self.video_activity_lock

        self.health_mood = health_mood
        self.health_temp_c = health_temp_c
        self.music_playing = mp
        self.video_playing = vp

        if prev_mood != health_mood and self.react_to_health and not self.is_lifted and not self.is_airborne:
            if health_mood == "hot":
                t = f" {health_temp_c}°C" if health_temp_c > 0 else ""
                self.show_bubble(f"¡calor!{t}", 3600)
            elif health_mood == "low_battery":
                self.show_bubble("batería baja...", 3600)
            elif health_mood == "heavy":
                self.show_bubble("¡a tope!", 2600)

        if self.music_mode_active and not prev_music_active:
            self._music_start_t = time.monotonic()
            if not self.is_grabbed and not self.is_lifted and not self.is_airborne and self.reaction_state == "none":
                self.start_dance_burst(10500)
        elif not self.music_mode_active and prev_music_active:
            self.dance_burst_active = False
            self._dance_burst_timer.stop()

        if self.video_activity_lock and not prev_video_lock:
            self.dance_burst_active = False
            self._dance_burst_timer.stop()
            self._walking = False
            self.walk_step = 0
            self.walk_bob_y = 0.0

        self._sync_anim_loop()
        self.update()

    def _sync_custom_asset(self) -> None:
        if self.avatar_mode != "custom" or not self.custom_image_path.strip():
            if self._custom_movie is not None:
                self._custom_movie.stop()
                self._custom_movie = None
            self._custom_pixmap = None
            self._loaded_custom_path = ""
            return

        path = self.custom_image_path.strip()
        if path == self._loaded_custom_path:
            return
        self._loaded_custom_path = path
        if self._custom_movie is not None:
            self._custom_movie.stop()
            self._custom_movie = None
        self._custom_pixmap = None

        p = Path(path)
        if not p.is_file():
            return
        if p.suffix.lower() in (".gif", ".webp"):
            mv = QMovie(str(p))
            if mv.isValid():
                mv.frameChanged.connect(self.update)
                mv.start()
                self._custom_movie = mv
                return
        pm = QPixmap(str(p))
        if not pm.isNull():
            self._custom_pixmap = pm

    def _ensure_bounds(self) -> None:
        if not self.free_mode and (self.width() <= 0 or self.height() <= 0):
            return
        if not self._init_pos:
            self.pet_x = round((self.min_x + self.max_x) * 0.5)
            self.pet_y = self.floor_y
            self._init_pos = True
            self._notify_world_pos()
            return
        self.pet_x = max(self.min_x, min(self.max_x, self.pet_x))
        if not self.is_lifted and not self.is_airborne:
            self.pet_y = self.floor_y
        else:
            self.pet_y = max(self.ceiling_y, min(self.floor_y, self.pet_y))
        self._notify_world_pos()

    def showEvent(self, event) -> None:
        super().showEvent(event)
        if not self._init_pos:
            self._ensure_bounds()

    def resizeEvent(self, event) -> None:
        super().resizeEvent(event)
        if not self.free_mode:
            self._ensure_bounds()

    def _needs_anim_loop(self) -> bool:
        return self.is_airborne or self._walking or self._spinning or self._squashing or self.show_music_notes

    def _sync_anim_loop(self) -> None:
        if self._needs_anim_loop():
            # 60 FPS for active physics/walk/spin/squash; 30 FPS when ONLY floating music notes
            # (halves Win32 UpdateLayeredWindow overhead with smooth visual drift).
            fast_motion = self.is_airborne or self._walking or self._spinning or self._squashing
            target_ms = 16 if fast_motion else 33
            if self._anim_timer.interval() != target_ms:
                self._anim_timer.setInterval(target_ms)
            if not self._anim_timer.isActive():
                self._last_frame_t = time.monotonic()
                self._anim_timer.start()
        else:
            if self._anim_timer.isActive():
                self._anim_timer.stop()
            self.groove_offset_y = 0.0
            self.walk_bob_y = 0.0
            self.walk_step = 0

        if self.is_dancing:
            if not self._dance_timer.isActive():
                self._dance_timer.start()
        else:
            if self._dance_timer.isActive():
                self._dance_timer.stop()
            self.dance_beat = 0
            self.dance_tilt = 0.0

        if self.is_watching_video:
            if not self._tablet_timer.isActive():
                self._tablet_timer.start()
        else:
            if self._tablet_timer.isActive():
                self._tablet_timer.stop()

    def _on_dance_beat(self) -> None:
        if not self.is_dancing:
            self._dance_timer.stop()
            self.dance_beat = 0
            self.dance_tilt = 0.0
            return
        self.dance_beat = (self.dance_beat + 1) % 4
        if self.dance_beat == 0:
            self._dance_cycle_count += 1
            if self._dance_cycle_count % 2 == 0:
                self.dance_move = (self.dance_move + 1) % 4
        if self.dance_move == 1 and self.dance_beat in (0, 2):
            self.facing_right = not self.facing_right
        if not self.is_pixel_avatar:
            self.dance_tilt = -5.5 if self.dance_beat == 0 else (5.5 if self.dance_beat == 2 else 0.0)
        else:
            self.dance_tilt = 0.0
        self.update()

    def _on_dance_burst_end(self) -> None:
        self.dance_burst_active = False
        self._sync_anim_loop()
        self.update()

    def _on_tablet_tick(self) -> None:
        if not self.is_watching_video:
            self._tablet_timer.stop()
            return
        self.tablet_frame = (self.tablet_frame + 1) % 36
        self.update()

    def _on_lift_tilt_decay(self) -> None:
        if self.is_lifted and abs(self.lift_tilt) > 0.1:
            self.lift_tilt = 0.0
            self.update()

    def show_bubble(self, msg: str, duration_ms: int = 2200) -> None:
        if not self.show_bubbles or not msg:
            return
        clean = str(msg).strip()
        if not re.search(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]{2,}", clean):
            return
        self.bubble_text = clean
        self._bubble_hide_timer.start(duration_ms)
        self.update()

    def trigger_squash(self, sx: float, sy: float) -> None:
        self._squash_from_x = sx
        self._squash_from_y = sy
        self.squash_x = sx
        self.squash_y = sy
        self._squashing = True
        self._squash_start_t = time.monotonic()
        self._sync_anim_loop()

    def trigger_poke_reaction(self) -> None:
        now = time.monotonic() * 1000.0
        if now - self._last_poke_ms < 1100:
            self._rapid_poke_count += 1
        else:
            self._rapid_poke_count = 1
        self._last_poke_ms = now

        if self._rapid_poke_count >= 4:
            self._rapid_poke_count = 0
            self.reaction_state = "tickled"
            self.show_bubble("¡jajaja!", 2300)
            self.trigger_squash(1.18, 0.84)
            self.vy = -270.0
            self.vx = (random.random() - 0.5) * 140.0
            self.drop_peak_y = self.pet_y
            self._landed_bubble_shown = False
            self.is_airborne = True
            self._reaction_reset_timer.start(2100)
            self._sync_anim_loop()
            self.update()
            return

        reactions = [
            ("happy", "", -240.0, False),
            ("love", "", -250.0, False),
            ("wink", "", -180.0, False),
            ("cheeky", "", -210.0, False),
            ("cool", "", -150.0, False),
            ("surprised", "", -310.0, False),
            ("shy", "", -150.0, False),
            ("grumpy", "¡ey!", -170.0, False),
            ("proud", "", -140.0, False),
            ("spin", "", -320.0, True),
            ("dizzy", "", -190.0, True),
            ("sleepy", "zzz", 0.0, False),
        ]
        idx = random.randrange(len(reactions))
        if idx == self._last_reaction_idx:
            idx = (idx + 1) % len(reactions)
        self._last_reaction_idx = idx
        rid, bubble, hop_vy, do_spin = reactions[idx]

        self.reaction_state = rid
        if bubble:
            self.show_bubble(bubble, 2000)

        if hop_vy < 0 and not self.is_airborne:
            if not do_spin:
                self.trigger_squash(0.86, 1.16)
            self.vy = hop_vy
            self.vx = (random.random() - 0.5) * 90.0
            self.drop_peak_y = self.pet_y
            self._landed_bubble_shown = False
            self.is_airborne = True
        elif not do_spin:
            self.trigger_squash(1.14, 0.88)

        if do_spin:
            self._spinning = True
            self._spin_start_t = time.monotonic()

        self._reaction_reset_timer.start(1950)
        self._sync_anim_loop()
        self.update()

    def trigger_spontaneous_action(self, from_arrival: bool = False) -> None:
        if self.is_grabbed or self.is_lifted or self.is_airborne or self.reaction_state != "none":
            return
        if self.react_to_health and self.health_mood in ("hot", "low_battery"):
            return

        actions = [
            ("curious", "", 2400, "look"),
            ("happy", "", 2200, "bounce"),
            ("wink", "", 2300, "wiggle"),
            ("love", "", 2400, "bounce"),
            ("proud", "", 2500, "stretch"),
            ("sleepy", "zzz", 3000, "cozy"),
            ("cheeky", "", 2300, "wiggle"),
            ("cool", "", 2800, "stretch"),
            ("shy", "", 2100, "cozy"),
            ("excited", "", 2100, "minihop"),
            ("spin", "", 2000, "spin"),
            ("grumpy", "hmph", 2100, "wiggle"),
            ("surprised", "", 1800, "minihop"),
        ]
        pool = 8 if from_arrival else len(actions)
        idx = random.randrange(pool)
        if idx == self._last_idle_idx:
            idx = (idx + 1) % pool
        self._last_idle_idx = idx
        aid, bubble, dur, kind = actions[idx]

        self.reaction_state = aid
        if bubble:
            self.show_bubble(bubble, dur)

        if kind == "look":
            self._look_steps = 2
            self.facing_right = not self.facing_right
            self.trigger_squash(1.06, 0.95)
            self._look_timer.start()
        elif kind in ("bounce", "cozy"):
            self.trigger_squash(1.15, 0.86)
        elif kind == "wiggle":
            self.trigger_squash(0.92, 1.09)
        elif kind == "stretch":
            self.trigger_squash(0.86, 1.17)
        elif kind == "spin":
            self._spinning = True
            self._spin_start_t = time.monotonic()
            self.vy = -245.0
            self.vx = 0.0
            self.drop_peak_y = self.pet_y
            self._landed_bubble_shown = False
            self.is_airborne = True
        elif kind == "minihop":
            self.trigger_squash(0.87, 1.15)
            self.vy = -220.0
            self.vx = (1.0 if self.facing_right else -1.0) * (35.0 + random.random() * 45.0)
            self.drop_peak_y = self.pet_y
            self._landed_bubble_shown = False
            self.is_airborne = True

        self._reaction_reset_timer.start(dur)
        self._sync_anim_loop()
        self.update()

    def start_autonomous_stroll(self) -> None:
        span = self.max_x - self.min_x
        if span <= 14 or self.is_grabbed or self.is_lifted or self.is_airborne:
            return
        if self.free_mode:
            stride = 110.0 + random.random() * min(380.0, span * 0.35)
            go_right = True if (self.pet_x < self.min_x + 120.0) else (False if (self.pet_x > self.max_x - 120.0) else random.random() < 0.5)
            target_x = max(self.min_x, min(self.max_x, self.pet_x + (stride if go_right else -stride)))
        else:
            target_x = self.min_x + random.random() * span
            min_travel = min(span * 0.45, max(28.0, span * 0.24))
            if abs(target_x - self.pet_x) < min_travel:
                space_r = self.max_x - self.pet_x
                space_l = self.pet_x - self.min_x
                if space_r >= space_l:
                    target_x = min(self.max_x, self.pet_x + min_travel + random.random() * max(10.0, space_r - min_travel))
                else:
                    target_x = max(self.min_x, self.pet_x - min_travel - random.random() * max(10.0, space_l - min_travel))
        dist = abs(target_x - self.pet_x)
        if dist < 10.0:
            return
        self.facing_right = target_x >= self.pet_x
        self._walk_start_x = self.pet_x
        self._walk_target_x = round(target_x)
        self._walk_duration = max(0.58, min(3.4, dist * 0.0085))
        self._walk_start_t = time.monotonic()
        self._walking = True
        self.trigger_squash(1.07, 0.94)
        self._sync_anim_loop()

    def start_autonomous_hop(self) -> None:
        span = self.max_x - self.min_x
        if span <= 20 or self.is_grabbed or self.is_lifted or self.is_airborne:
            return
        go_right = True if self.pet_x < self.min_x + span * 0.25 else (False if self.pet_x > self.min_x + span * 0.75 else random.random() < 0.5)
        self.facing_right = go_right
        self.vx = (1.0 if go_right else -1.0) * (95.0 + random.random() * 85.0)
        self.vy = -(225.0 + random.random() * 75.0)
        self.drop_peak_y = self.pet_y
        self._landed_bubble_shown = False
        self.trigger_squash(0.86, 1.16)
        self.is_airborne = True
        self._sync_anim_loop()

    def _on_wander_tick(self) -> None:
        self._wander_timer.setInterval(3400 + random.randint(0, 3800))
        if (
            not self.auto_wander
            or self.is_grabbed
            or self.is_lifted
            or self.is_airborne
            or self._walking
            or self.video_activity_lock
            or self.dance_burst_active
        ):
            return
        if self.reaction_state != "none" or self.health_mood == "low_battery":
            return
        can_move = (self.max_x - self.min_x) > 18.0
        roll = random.random()
        if self.music_mode_active:
            if can_move and roll < 0.34:
                self.start_autonomous_stroll()
            elif roll < 0.72:
                self.start_dance_burst()
            elif can_move and roll < 0.82:
                self.start_autonomous_hop()
            else:
                self.trigger_spontaneous_action(False)
        else:
            if can_move and roll < 0.44:
                self.start_autonomous_stroll()
            elif can_move and roll < 0.58:
                self.start_autonomous_hop()
            else:
                self.trigger_spontaneous_action(False)

    def _on_look_tick(self) -> None:
        if self.is_grabbed or self.is_lifted or self._look_steps <= 0:
            self._look_timer.stop()
            return
        self.facing_right = not self.facing_right
        self._look_steps -= 1
        if self._look_steps <= 0:
            self._look_timer.stop()
        self.update()

    def _on_blink_start(self) -> None:
        self._blink_timer.setInterval(3800 + random.randint(0, 3400))
        if self.avatar_mode != "custom" and not self.is_lifted and self.effective_expression in ("idle", "curious", "watching"):
            self.is_blinking = True
            self._blink_end_timer.start()
            self.update()

    def _on_blink_end(self) -> None:
        self.is_blinking = False
        self.update()

    def _on_reaction_reset(self) -> None:
        self.reaction_state = "none"
        self._sync_anim_loop()
        self.update()

    def _on_bubble_hide(self) -> None:
        self.bubble_text = ""
        self.update()

    def _on_anim_frame(self) -> None:
        now = time.monotonic()
        dt = min(0.035, max(0.004, now - self._last_frame_t))
        self._last_frame_t = now

        # 1. Gravity & bounce physics
        if self.is_airborne and not self.is_lifted:
            self.vy += 1650.0 * dt
            self.pet_x += self.vx * dt
            self.pet_y += self.vy * dt
            if self.pet_y < self.drop_peak_y:
                self.drop_peak_y = self.pet_y

            if self.pet_x <= self.min_x:
                self.pet_x = self.min_x
                self.vx = abs(self.vx) * 0.55
                self.facing_right = True
            elif self.pet_x >= self.max_x:
                self.pet_x = self.max_x
                self.vx = -abs(self.vx) * 0.55
                self.facing_right = False

            if self.pet_y < self.ceiling_y:
                self.pet_y = self.ceiling_y
                self.vy = abs(self.vy) * 0.35

            if self.pet_y >= self.floor_y:
                self.pet_y = self.floor_y
                impact = abs(self.vy)
                fall_dist = self.floor_y - self.drop_peak_y

                # Show "¡plop!" IMMEDIATELY on the very first floor impact!
                if not self._landed_bubble_shown and fall_dist > 55.0 and self.reaction_state == "none":
                    self._landed_bubble_shown = True
                    self.reaction_state = "landed"
                    self.show_bubble("¡plop!", 1500)
                    self._reaction_reset_timer.start(1250)

                if impact > 210.0:
                    sr = min(0.14, impact / 3600.0)
                    self.trigger_squash(1.0 + sr, 1.0 - sr * 0.85)
                    self.vy = -impact * 0.36
                    self.vx *= 0.72
                else:
                    self.vy = 0.0
                    self.vx = 0.0
                    self.is_airborne = False
                    self.is_thrown = False
                    self.lift_tilt = 0.0
                    self._landed_bubble_shown = False
                    if fall_dist > 55.0 and self.reaction_state == "landed":
                        self.trigger_squash(1.08, 0.92)
                    else:
                        self.trigger_squash(1.04, 0.96)

        # 2. Autonomous stroll
        if self._walking:
            t = min(1.0, (now - self._walk_start_t) / self._walk_duration)
            eased = 0.5 - 0.5 * math.cos(math.pi * t)
            self.pet_x = self._walk_start_x + (self._walk_target_x - self._walk_start_x) * eased
            phase = (now - self._walk_start_t) / 0.155
            self.walk_step = int(phase) % 2
            self.walk_bob_y = -3.5 * abs(math.sin(phase * math.pi * 0.5))
            if t >= 1.0:
                self._walking = False
                self.walk_step = 0
                self.walk_bob_y = 0.0
                if (
                    self.auto_wander
                    and not self.video_activity_lock
                    and not self.dance_burst_active
                    and self.reaction_state == "none"
                ):
                    r = random.random()
                    if self.music_mode_active and r < 0.42:
                        self.start_dance_burst()
                    elif r < 0.66:
                        self.trigger_spontaneous_action(True)

        # 3. Squash & stretch smooth cubic return (zero elastic zoom overshoot)
        if self._squashing:
            st = (now - self._squash_start_t) / 0.21
            if st >= 1.0:
                self.squash_x = 1.0
                self.squash_y = 1.0
                self._squashing = False
            else:
                decay = (1.0 - st) ** 3
                self.squash_x = 1.0 + (self._squash_from_x - 1.0) * decay
                self.squash_y = 1.0 + (self._squash_from_y - 1.0) * decay

        # 4. Centered 360° playful spin with gentle mid-flip aerial tuck (zero clipping!)
        if self._spinning:
            sp = (now - self._spin_start_t) / 0.46
            if sp >= 1.0:
                self.spin_angle = 0.0
                self.spin_scale = 1.0
                self._spinning = False
            else:
                eased = 1.0 - (1.0 - sp) ** 3
                self.spin_angle = 360.0 * eased
                self.spin_scale = 1.0 - 0.28 * math.sin(sp * math.pi)

        # 5. Smooth music bounce ONLY for non-pixel avatars (pixel pets use crisp integer 1:1 dance steps!)
        if self.is_dancing and not self.is_pixel_avatar:
            self.groove_offset_y = -7.0 * abs(math.sin((now - self._music_start_t) * math.pi / 0.47))
        else:
            self.groove_offset_y = 0.0

        self._notify_world_pos()
        self._sync_anim_loop()
        self.update()

    def _pet_rect(self) -> QRectF:
        sz = self.effective_pet_size
        return QRectF(self.visual_pet_x, self.visual_pet_y + self.groove_offset_y + self.walk_bob_y, sz, sz)

    def mousePressEvent(self, event) -> None:
        if event.button() == Qt.MouseButton.LeftButton and self._pet_rect().contains(event.position()):
            self.is_grabbed = True
            self.is_lifted = False
            self.is_airborne = False
            self.is_thrown = False
            self._landed_bubble_shown = False
            self.dance_burst_active = False
            self._dance_burst_timer.stop()
            self._walking = False
            self._spinning = False
            self._squashing = False
            self._look_timer.stop()
            self._reaction_reset_timer.stop()
            self._lift_tilt_decay_timer.stop()
            self.reaction_state = "none"
            self.spin_angle = 0.0
            self.spin_scale = 1.0
            self.squash_x = 1.0
            self.squash_y = 1.0
            self.walk_bob_y = 0.0
            self.walk_step = 0
            self.groove_offset_y = 0.0
            self.dance_tilt = 0.0
            self.vx = 0.0
            self.vy = 0.0
            self._drag_dist = 0.0
            self._last_drag_pos = event.globalPosition() if self.free_mode else event.position()
            self._last_drag_t = time.monotonic()
            self.setCursor(Qt.CursorShape.ClosedHandCursor)
            self._sync_anim_loop()
            self.update()
            event.accept()
            return
        super().mousePressEvent(event)

    def mouseMoveEvent(self, event) -> None:
        if self.is_grabbed:
            pos = event.globalPosition() if self.free_mode else event.position()
            dx = pos.x() - self._last_drag_pos.x()
            dy = pos.y() - self._last_drag_pos.y()
            self._drag_dist += math.hypot(dx, dy)
            if not self.is_lifted and self._drag_dist >= 10.0:
                self.is_lifted = True
                self.reaction_state = "none"
                self.show_bubble("¡eh!", 900)
                self._last_drag_pos = pos
                self._last_drag_t = time.monotonic()
                self.update()
                event.accept()
                return
            if self.is_lifted:
                now = time.monotonic()
                dt = max(0.016, min(0.08, now - self._last_drag_t))
                if math.hypot(dx, dy) < 360.0:
                    self.vx = max(-750.0, min(750.0, self.vx * 0.6 + (dx / dt) * 0.4))
                    self.vy = max(-750.0, min(680.0, self.vy * 0.6 + (dy / dt) * 0.4))
                if self.free_mode:
                    gx_i, gy_i = int(round(pos.x())), int(round(pos.y()))
                    if not self.world_rect.contains(gx_i, gy_i) or (now - self._last_screen_check_t) >= 0.14:
                        self._last_screen_check_t = now
                        self.drag_screen_check.emit(gx_i, gy_i)
                self.pet_x = max(self.min_x, min(self.max_x, self.pet_x + dx))
                self.pet_y = max(self.ceiling_y, min(self.floor_y, self.pet_y + dy))
                if abs(self.vx) > 95.0:
                    self.facing_right = self.vx > 0
                self.lift_tilt = max(-20.0, min(20.0, -self.vx * 0.022))
                self._last_drag_t = now
                self._last_drag_pos = pos
                # Coalesce Win32 SetWindowPos + layered repaint to ~60 Hz instead of raw 500-1000 Hz mouse flood
                if (now - self._last_drag_paint_t) >= 0.014:
                    self._last_drag_paint_t = now
                    if abs(self.lift_tilt) > 0.1:
                        self._lift_tilt_decay_timer.start()
                    self._notify_world_pos()
                    self.update()
                event.accept()
                return
            self._last_drag_pos = pos
            self.update()
            event.accept()
            return
        if self._pet_rect().contains(event.position()):
            self.setCursor(Qt.CursorShape.OpenHandCursor)
        else:
            self.setCursor(Qt.CursorShape.ArrowCursor)
        super().mouseMoveEvent(event)

    def mouseReleaseEvent(self, event) -> None:
        if self.is_grabbed and event.button() == Qt.MouseButton.LeftButton:
            self.is_grabbed = False
            self._lift_tilt_decay_timer.stop()
            self.setCursor(Qt.CursorShape.OpenHandCursor)
            if not self.is_lifted:
                self.trigger_poke_reaction()
                if self.pet_y < self.floor_y - 1.0 and not self.is_airborne:
                    self.drop_peak_y = self.pet_y
                    self._landed_bubble_shown = False
                    self.is_airborne = True
                    self._sync_anim_loop()
            else:
                if (time.monotonic() - self._last_drag_t) > 0.075:
                    self.vx = 0.0
                    self.vy = 0.0
                self.is_lifted = False
                self.lift_tilt = 0.0
                self.drop_peak_y = self.pet_y
                self._landed_bubble_shown = False
                if self.bubble_text == "¡eh!":
                    self.bubble_text = ""
                    self._bubble_hide_timer.stop()
                self.is_thrown = True
                self.is_airborne = True
                self._notify_world_pos(force=True)
                self._sync_anim_loop()
            self.update()
            event.accept()
            return
        super().mouseReleaseEvent(event)

    def paintEvent(self, _event) -> None:
        if not self._init_pos:
            return
        painter = QPainter(self)
        painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)

        sz = self.effective_pet_size
        altitude = max(0.0, self.floor_y - self.pet_y)
        height_factor = max(0.35, 1.0 - (altitude / max(120.0, float(self.height()))))

        # 1. Floor shadow (hidden when lifted or far above the floor in free-roam mode)
        if not self.free_mode or (altitude < 24.0 and not self.is_lifted):
            sw = sz * 0.68 * height_factor
            sh = max(5.0, sz * 0.12 * height_factor)
            sx = self.visual_pet_x + (sz - sw) / 2.0
            floor_vis_y = (self.floor_y - self.window_origin_y) if self.free_mode else self.floor_y
            sy = floor_vis_y + sz - sh * 0.45
            painter.setPen(Qt.PenStyle.NoPen)
            painter.setBrush(QColor(0, 0, 0, int(86 * height_factor)))
            painter.drawEllipse(QRectF(sx, sy, sw, sh))

        # 2. Pet actor with squash-and-stretch + centered 360° spin + scruff lift tilt
        pet_rect = self._pet_rect()
        painter.save()
        cx = pet_rect.x() + sz / 2.0
        cy_bottom = pet_rect.y() + sz
        painter.translate(cx, cy_bottom)
        painter.scale(self.squash_x, self.squash_y)
        if self.is_lifted:
            painter.translate(0.0, -sz * 0.75)
            painter.rotate(self.lift_tilt)
            painter.translate(-sz / 2.0, -sz * 0.25)
        else:
            painter.translate(0.0, -sz * 0.5)
            painter.scale(self.spin_scale, self.spin_scale)
            rot = self.spin_angle + (0.0 if self.is_pixel_avatar else self.dance_tilt)
            if abs(rot) > 0.01:
                painter.rotate(rot)
            painter.translate(-sz / 2.0, -sz * 0.5)

        local_rect = QRectF(0, 0, sz, sz)
        expr = self.effective_expression

        if self.avatar_mode == "custom" and (self._custom_movie or self._custom_pixmap):
            pm = self._custom_movie.currentPixmap() if self._custom_movie else self._custom_pixmap
            if pm and not pm.isNull():
                if not self.facing_right:
                    painter.translate(sz, 0)
                    painter.scale(-1, 1)
                scaled = pm.scaled(int(sz), int(sz), Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation)
                painter.drawPixmap(int((sz - scaled.width()) / 2), int((sz - scaled.height()) / 2), scaled)
        elif self.avatar_mode == "kumo" or self.avatar_mode == "custom":
            draw_vector_kumo(
                painter, local_rect, expr, self.is_blinking, self.is_lifted,
                self.facing_right, self.accent_color.name(), self.wearing_headphones, self.tablet_frame,
            )
        else:
            # Disable antialiasing for razor-sharp 1:1 pixel art (especially at Windows 125%/150% DPI!)
            painter.setRenderHint(QPainter.RenderHint.Antialiasing, False)
            draw_pixel_pet(
                painter, local_rect, self.avatar_mode, expr, self.is_blinking,
                self.facing_right, self.walk_step, self.accent_color.name(), self.wearing_headphones,
                self.is_dancing, self.dance_move, self.dance_beat, self.tablet_frame,
            )
            painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)
        painter.restore()

        # 3. 4 Staggered floating musical notes while music is playing (never cut off by autonomous expressions)
        if self.show_music_notes:
            elapsed = time.monotonic() - self._music_start_t
            cycle_len = 3.64
            fly_len = 1.60
            glyph_pool = ("♪", "♫", "♬", "♩")
            for idx, n in enumerate(self._notes_cfg):
                local_t = elapsed - idx * 0.68
                if local_t < 0:
                    continue
                cyc = int(local_t // cycle_len)
                if cyc != n["cycle"]:
                    n["cycle"] = cyc
                    n["glyph"] = random.choice(glyph_pool)
                    n["spawn"] = (0.64 + random.random() * 0.24) if n["side"] > 0 else (0.04 + random.random() * 0.24)
                    n["dx"] = n["side"] * (10.0 + random.random() * 14.0)
                    n["dy"] = -(26.0 + random.random() * 18.0)
                    n["sway"] = n["side"] * (4.0 + random.random() * 5.0)
                    n["tilt"] = n["side"] * (7.0 + random.random() * 10.0)
                in_cyc = local_t % cycle_len
                if in_cyc > fly_len:
                    continue
                prog = in_cyc / fly_len
                if prog < 0.22:
                    op = (prog / 0.22) * 0.94
                elif prog < 0.56:
                    op = 0.94
                else:
                    op = max(0.0, ((1.0 - prog) / 0.44) * 0.94)
                if op <= 0.01:
                    continue
                eased_rise = 1.0 - (1.0 - prog) ** 2.4
                nx = max(6.0, min(self.width() - 18.0, self.visual_pet_x + sz * n["spawn"] + n["dx"] * prog + math.sin(prog * math.pi * 1.6) * n["sway"]))
                ny = max(6.0, pet_rect.y() - 4.0 + n["dy"] * eased_rise)
                col = QColor(self.accent_color if idx % 2 == 0 else self.text_color)
                col.setAlphaF(op)
                painter.save()
                painter.translate(nx, ny)
                painter.rotate(-n["tilt"] * 0.55 + n["tilt"] * 1.55 * prog)
                painter.setFont(self._note_font_big if idx % 2 == 0 else self._note_font_small)
                painter.setPen(col)
                painter.drawText(QRectF(-10, -10, 20, 20), Qt.AlignmentFlag.AlignCenter, n["glyph"])
                painter.restore()

        # 4. Speech bubble (pixel-retro for pixel pets, soft pill for vector Kumo)
        if self.show_bubbles and self.bubble_text:
            painter.setFont(self._bubble_font_pixel if self.is_pixel_avatar else self._bubble_font_ui)
            fm = painter.fontMetrics()
            tw = fm.horizontalAdvance(self.bubble_text)
            th = fm.height()
            bw = tw + 16
            bh = th + 8
            bx = max(4.0, min(self.width() - bw - 4.0, self.visual_pet_x + (sz - bw) / 2.0))
            by = max(2.0, pet_rect.y() - bh - 4.0)
            rad = 3.0 if self.is_pixel_avatar else (bh / 2.0)
            bg = QColor(15, 18, 33, 224 if self.is_pixel_avatar else 200)
            bc = QColor(self.accent_color.red(), self.accent_color.green(), self.accent_color.blue(), 185 if self.is_pixel_avatar else 125)
            painter.setBrush(bg)
            painter.setPen(QPen(bc, 2.0 if self.is_pixel_avatar else 1.0))
            painter.drawRoundedRect(QRectF(bx, by, bw, bh), rad, rad)
            painter.setPen(self.text_color)
            painter.drawText(QRectF(bx, by, bw, bh), Qt.AlignmentFlag.AlignCenter, self.bubble_text)

        painter.end()
