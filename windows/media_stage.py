"""Lazy-loaded MediaStage (Image / Animated GIF-WebP / Video) for KStage Windows."""

from __future__ import annotations

from pathlib import Path

from PyQt6.QtCore import QRectF, Qt, QUrl
from PyQt6.QtGui import QColor, QMovie, QPainter, QPainterPath, QPixmap
from PyQt6.QtWidgets import (
    QHBoxLayout,
    QLabel,
    QPushButton,
    QSizePolicy,
    QStackedLayout,
    QVBoxLayout,
    QWidget,
)

IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".bmp", ".svg"}
ANIM_EXTS = {".gif", ".webp"}
VIDEO_EXTS = {".mp4", ".webm", ".mkv", ".mov", ".m4v", ".ogv", ".avi"}
ALL_EXTS = IMAGE_EXTS | ANIM_EXTS | VIDEO_EXTS


class MediaStageWidget(QWidget):
    def __init__(self, parent: QWidget | None = None) -> None:
        super().__init__(parent)
        self.setMinimumHeight(110)

        self.source_type: str = "file"
        self.file_path: str = ""
        self.folder_path: str = ""
        self.fit_mode: str = "contain"
        self.corner_radius: int = 16
        self.media_opacity: float = 1.0
        self.muted: bool = True
        self.volume: float = 0.5
        self.pause_on_battery: bool = True
        self.on_battery: bool = False
        self.text_hex: str = "#f8fafc"
        self.accent_hex: str = "#c4b5fd"

        self.folder_files: list[Path] = []
        self.current_index: int = 0
        self.user_paused: bool = False
        self.local_muted: bool = True
        self._active_kind: str = "empty"
        self._loaded_url: str = ""

        self._movie: QMovie | None = None
        self._pixmap: QPixmap | None = None
        self._video_player = None
        self._audio_output = None
        self._video_widget = None
        self._clip_cache_key: tuple[int, int, float] | None = None
        self._clip_cache_path: QPainterPath | None = None
        self._last_css_key: tuple[str, str, int] | None = None

        root_layout = QVBoxLayout(self)
        root_layout.setContentsMargins(0, 0, 0, 0)
        root_layout.setSpacing(4)

        self._display_host = QWidget(self)
        self._stack = QStackedLayout(self._display_host)

        self._empty_label = QLabel(
            "🎬 Modo Media listo\n\nClic derecho → Configurar → Escenario y Media\npara elegir una imagen, GIF, video o carpeta.",
            self._display_host,
        )
        self._empty_label.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self._empty_label.setWordWrap(True)

        self._image_label = QLabel(self._display_host)
        self._image_label.setAlignment(Qt.AlignmentFlag.AlignCenter)
        self._image_label.setMinimumSize(40, 40)
        # Prevent oversized images or GIFs from expanding the entire KStage window!
        self._image_label.setSizePolicy(QSizePolicy.Policy.Ignored, QSizePolicy.Policy.Ignored)

        self._stack.addWidget(self._empty_label)
        self._stack.addWidget(self._image_label)
        root_layout.addWidget(self._display_host, 1)

        # Hover controls pill
        self._controls = QWidget(self)
        self._controls.setVisible(False)
        ctrl_row = QHBoxLayout(self._controls)
        ctrl_row.setContentsMargins(8, 3, 8, 3)
        ctrl_row.setSpacing(6)

        self._prev_btn = QPushButton("⏮", self._controls)
        self._pause_btn = QPushButton("⏸", self._controls)
        self._mute_btn = QPushButton("🔇", self._controls)
        self._next_btn = QPushButton("⏭", self._controls)
        self._idx_label = QLabel("", self._controls)

        for b in (self._prev_btn, self._pause_btn, self._mute_btn, self._next_btn):
            b.setFixedSize(26, 24)
            b.setCursor(Qt.CursorShape.PointingHandCursor)

        self._prev_btn.clicked.connect(self.previous_item)
        self._pause_btn.clicked.connect(self.toggle_pause)
        self._mute_btn.clicked.connect(self.toggle_mute)
        self._next_btn.clicked.connect(self.next_item)

        ctrl_row.addStretch(1)
        ctrl_row.addWidget(self._prev_btn)
        ctrl_row.addWidget(self._pause_btn)
        ctrl_row.addWidget(self._mute_btn)
        ctrl_row.addWidget(self._next_btn)
        ctrl_row.addWidget(self._idx_label)
        ctrl_row.addStretch(1)
        root_layout.addWidget(self._controls, 0)

    def apply_config(self, cfg: dict, text_hex: str, accent_hex: str, on_battery: bool) -> None:
        self.source_type = cfg.get("mediaSourceType", "file") or "file"
        self.file_path = (cfg.get("mediaFilePath", "") or "").strip()
        self.folder_path = (cfg.get("mediaFolderPath", "") or "").strip()
        self.fit_mode = cfg.get("mediaFitMode", "contain") or "contain"
        self.corner_radius = int(cfg.get("mediaCornerRadius", 16))
        self.media_opacity = float(cfg.get("mediaOpacity", 1.0))
        self.muted = bool(cfg.get("mediaMuted", True))
        self.local_muted = self.muted
        self.volume = float(cfg.get("mediaVolume", 0.5))
        self.pause_on_battery = bool(cfg.get("mediaPauseOnBattery", True))
        self.on_battery = on_battery
        self.text_hex = text_hex
        self.accent_hex = accent_hex

        css_key = (text_hex, accent_hex, self.corner_radius)
        if css_key != self._last_css_key:
            self._last_css_key = css_key
            self._empty_label.setStyleSheet(
                f"color: {text_hex}; background: rgba(15, 18, 30, 110); "
                f"border: 1px solid {accent_hex}; border-radius: {self.corner_radius}px; padding: 12px;"
            )
            btn_css = (
                f"QPushButton {{ color: {text_hex}; background: rgba(15,18,30,185); "
                f"border: 1px solid {accent_hex}; border-radius: 12px; font-size: 11px; }}"
                f"QPushButton:hover {{ background: rgba(196,181,253,80); }}"
            )
            self._controls.setStyleSheet(btn_css + f"QLabel {{ color: {text_hex}; font-size: 11px; }}")

        self._scan_folder()
        self._load_active_item()
        self._sync_playback()

    def set_on_battery(self, on_battery: bool) -> None:
        if self.on_battery != on_battery:
            self.on_battery = on_battery
            self._sync_playback()

    def _scan_folder(self) -> None:
        self.folder_files = []
        if self.source_type == "folder" and self.folder_path:
            p = Path(self.folder_path)
            if p.is_dir():
                self.folder_files = sorted(
                    f for f in p.iterdir() if f.is_file() and f.suffix.lower() in ALL_EXTS
                )
        if self.current_index >= len(self.folder_files):
            self.current_index = 0

    def _active_path(self) -> Path | None:
        if self.source_type == "folder":
            if not self.folder_files:
                return None
            return self.folder_files[self.current_index]
        if self.file_path:
            p = Path(self.file_path)
            if p.is_file():
                return p
        return None

    def _stop_all_media(self) -> None:
        if self._movie is not None:
            self._movie.stop()
            self._movie = None
        self._pixmap = None
        if self._video_player is not None:
            try:
                self._video_player.stop()
            except Exception:
                pass

    def _load_active_item(self) -> None:
        p = self._active_path()
        if p is None:
            self._stop_all_media()
            self._active_kind = "empty"
            self._loaded_url = ""
            self._stack.setCurrentWidget(self._empty_label)
            self._update_controls_visibility()
            return

        key = str(p)
        if key == self._loaded_url:
            if self._active_kind == "animated":
                self._render_movie_frame()
            else:
                self._render_static_pixmap()
            self._update_controls_visibility()
            return

        self._stop_all_media()
        self._loaded_url = key
        ext = p.suffix.lower()

        if ext in VIDEO_EXTS:
            self._active_kind = "video"
            self._ensure_video_player()
            if self._video_player is not None:
                self._video_player.setSource(QUrl.fromLocalFile(key))
                self._stack.setCurrentWidget(self._video_widget)
        elif ext in ANIM_EXTS:
            self._active_kind = "animated"
            mv = QMovie(key)
            if mv.isValid():
                self._movie = mv
                mv.frameChanged.connect(self._render_movie_frame)
                mv.start()
                self._render_movie_frame()
                self._stack.setCurrentWidget(self._image_label)
        else:
            self._active_kind = "image"
            pm = QPixmap(key)
            self._pixmap = pm if not pm.isNull() else None
            self._render_static_pixmap()
            self._stack.setCurrentWidget(self._image_label)

        self._update_controls_visibility()

    def _ensure_video_player(self) -> None:
        if self._video_player is not None:
            return
        try:
            from PyQt6.QtMultimedia import QAudioOutput, QMediaPlayer
            from PyQt6.QtMultimediaWidgets import QVideoWidget

            self._video_widget = QVideoWidget(self._display_host)
            self._audio_output = QAudioOutput(self)
            self._video_player = QMediaPlayer(self)
            self._video_player.setAudioOutput(self._audio_output)
            self._video_player.setVideoOutput(self._video_widget)
            self._video_player.setLoops(QMediaPlayer.Loops.Infinite)
            self._stack.addWidget(self._video_widget)
        except Exception:
            self._video_player = None

    def _render_pixmap_styled(self, src: QPixmap, fast: bool = False) -> None:
        if src is None or src.isNull():
            return
        target = self._image_label.size()
        tw, th = target.width(), target.height()
        if tw <= 4 or th <= 4:
            return
        mode = Qt.AspectRatioMode.KeepAspectRatioByExpanding if self.fit_mode == "cover" else Qt.AspectRatioMode.KeepAspectRatio
        xform = Qt.TransformationMode.FastTransformation if fast else Qt.TransformationMode.SmoothTransformation
        scaled = src.scaled(tw, th, mode, xform)
        if self.fit_mode == "cover":
            x0 = max(0, (scaled.width() - tw) // 2)
            y0 = max(0, (scaled.height() - th) // 2)
            frame = scaled.copy(x0, y0, min(tw, scaled.width()), min(th, scaled.height()))
        else:
            frame = scaled

        fw, fh = frame.width(), frame.height()
        rad = float(max(0, min(self.corner_radius, min(fw, fh) // 2)))
        op = max(0.2, min(1.0, self.media_opacity))
        if rad <= 0 and op >= 0.999:
            self._image_label.setPixmap(frame)
            return

        out = QPixmap(fw, fh)
        out.fill(Qt.GlobalColor.transparent)
        p = QPainter(out)
        p.setRenderHint(QPainter.RenderHint.Antialiasing, not fast)
        p.setOpacity(op)
        if rad > 0:
            ck = (fw, fh, rad)
            if ck != self._clip_cache_key or self._clip_cache_path is None:
                path = QPainterPath()
                path.addRoundedRect(QRectF(0, 0, fw, fh), rad, rad)
                self._clip_cache_key = ck
                self._clip_cache_path = path
            p.setClipPath(self._clip_cache_path)
        p.drawPixmap(0, 0, frame)
        p.end()
        self._image_label.setPixmap(out)

    def _render_movie_frame(self) -> None:
        if self._active_kind != "animated" or self._movie is None:
            return
        self._render_pixmap_styled(self._movie.currentPixmap(), fast=True)

    def _render_static_pixmap(self) -> None:
        if self._active_kind != "image" or self._pixmap is None:
            return
        self._render_pixmap_styled(self._pixmap)

    def resizeEvent(self, event) -> None:
        super().resizeEvent(event)
        if self._active_kind == "animated":
            self._render_movie_frame()
        else:
            self._render_static_pixmap()

    @property
    def effectively_paused(self) -> bool:
        auto_pause = self.pause_on_battery and self.on_battery and self._active_kind in ("animated", "video")
        return self.user_paused or auto_pause

    def _sync_playback(self) -> None:
        paused = self.effectively_paused
        if self._movie is not None:
            self._movie.setPaused(paused)
        if self._video_player is not None and self._active_kind == "video":
            if self._audio_output is not None:
                self._audio_output.setMuted(self.local_muted)
                self._audio_output.setVolume(self.volume)
            if paused:
                self._video_player.pause()
            else:
                self._video_player.play()
        self._pause_btn.setText("▶" if paused else "⏸")
        self._mute_btn.setText("🔇" if self.local_muted else "🔊")

    def _update_controls_visibility(self) -> None:
        many = self.source_type == "folder" and len(self.folder_files) > 1
        self._prev_btn.setVisible(many)
        self._next_btn.setVisible(many)
        self._idx_label.setVisible(many)
        if many:
            self._idx_label.setText(f"{self.current_index + 1}/{len(self.folder_files)}")
        self._pause_btn.setVisible(self._active_kind in ("animated", "video"))
        self._mute_btn.setVisible(self._active_kind == "video")

    def toggle_pause(self) -> None:
        self.user_paused = not self.user_paused
        self._sync_playback()

    def toggle_mute(self) -> None:
        self.local_muted = not self.local_muted
        self._sync_playback()

    def next_item(self) -> None:
        if len(self.folder_files) > 1:
            self.current_index = (self.current_index + 1) % len(self.folder_files)
            self._load_active_item()
            self._sync_playback()

    def previous_item(self) -> None:
        if len(self.folder_files) > 1:
            self.current_index = (self.current_index - 1) % len(self.folder_files)
            self._load_active_item()
            self._sync_playback()

    def enterEvent(self, event) -> None:
        if self._active_kind in ("animated", "video") or len(self.folder_files) > 1:
            self._controls.setVisible(True)
        super().enterEvent(event)

    def leaveEvent(self, event) -> None:
        self._controls.setVisible(False)
        super().leaveEvent(event)

    def cleanup(self) -> None:
        self._stop_all_media()
