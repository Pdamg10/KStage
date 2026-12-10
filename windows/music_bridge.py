"""Windows SMTC (System Media Transport Controls) music bridge with safe cross-platform fallback.

Uses `winrt.windows.media.control` on Windows when installed (bundled in KStage.exe)
to integrate with Spotify, Chrome/Edge/Firefox, Apple Music, VLC, etc., with cover art
and prev/play-pause/next controls. Gracefully degrades to idle if unavailable.
"""

from __future__ import annotations

import asyncio
import sys
import threading
from typing import Any

from PyQt6.QtCore import QObject, QTimer, pyqtSignal
from PyQt6.QtGui import QPixmap


class MusicBridge(QObject):
    changed = pyqtSignal()

    def __init__(self, parent: QObject | None = None) -> None:
        super().__init__(parent)
        self.player_mode: str = "any"  # any | custom_priority | custom_only | off
        self.preferred_player: str = ""

        self.has_player: bool = False
        self.is_playing: bool = False
        self.is_paused: bool = False
        self.track: str = ""
        self.artist: str = ""
        self.album: str = ""
        self.identity: str = ""
        self.progress_ratio: float = 0.0
        self.has_timeline: bool = False
        self.cover_pixmap: QPixmap | None = None

        self._smtc_available = False
        self._lock = threading.Lock()
        self._pending_state: dict[str, Any] | None = None
        self._last_thumb_key: str = ""
        self._thumb_bytes: bytes = b""

        if sys.platform == "win32":
            try:
                import winrt.windows.media.control  # type: ignore  # noqa: F401
                self._smtc_available = True
            except Exception:
                self._smtc_available = False

        self._poll_timer = QTimer(self)
        self._poll_timer.setInterval(2000)
        self._poll_timer.timeout.connect(self._poll_tick)

    def configure(self, mode: str, preferred_player: str) -> None:
        self.player_mode = mode or "any"
        self.preferred_player = (preferred_player or "").strip().lower()
        if self.player_mode == "off" or not self._smtc_available:
            self._poll_timer.stop()
            self._clear_state()
            return
        if not self._poll_timer.isActive():
            self._poll_timer.start()
        self._poll_tick()

    def _clear_state(self) -> None:
        changed = self.has_player or self.is_playing or bool(self.track)
        self.has_player = False
        self.is_playing = False
        self.is_paused = False
        self.track = ""
        self.artist = ""
        self.album = ""
        self.identity = ""
        self.progress_ratio = 0.0
        self.has_timeline = False
        self.cover_pixmap = None
        if changed:
            self.changed.emit()

    def _poll_tick(self) -> None:
        if self.player_mode == "off" or not self._smtc_available:
            return
        threading.Thread(target=self._fetch_smtc_thread, daemon=True).start()
        with self._lock:
            state = self._pending_state
            self._pending_state = None
        if state is not None:
            self._apply_state(state)

    def _apply_state(self, state: dict[str, Any]) -> None:
        prev = (
            self.has_player, self.is_playing, self.is_paused, self.track,
            self.artist, self.album, self.identity, round(self.progress_ratio, 3), self.has_timeline,
        )
        self.has_player = bool(state.get("has_player", False))
        self.is_playing = bool(state.get("is_playing", False))
        self.is_paused = bool(state.get("is_paused", False))
        self.track = str(state.get("track", ""))
        self.artist = str(state.get("artist", ""))
        self.album = str(state.get("album", ""))
        self.identity = str(state.get("identity", ""))
        self.progress_ratio = float(state.get("progress_ratio", 0.0))
        self.has_timeline = bool(state.get("has_timeline", False))

        thumb_bytes = state.get("thumb_bytes")
        thumb_key = f"{self.track}|{self.artist}|{len(thumb_bytes) if thumb_bytes else 0}"
        if thumb_key != self._last_thumb_key:
            self._last_thumb_key = thumb_key
            if thumb_bytes:
                pm = QPixmap()
                if pm.loadFromData(thumb_bytes):
                    self.cover_pixmap = pm
                else:
                    self.cover_pixmap = None
            else:
                self.cover_pixmap = None
            self.changed.emit()
            return

        now = (
            self.has_player, self.is_playing, self.is_paused, self.track,
            self.artist, self.album, self.identity, round(self.progress_ratio, 3), self.has_timeline,
        )
        if now != prev:
            self.changed.emit()

    def _pick_session(self, manager: Any) -> Any:
        sessions = list(manager.get_sessions())
        if not sessions:
            return None
        pref = self.preferred_player
        preferred_match = None
        if pref:
            for s in sessions:
                app_id = (s.source_app_user_model_id or "").lower()
                if pref in app_id:
                    preferred_match = s
                    break
        if self.player_mode == "custom_only":
            return preferred_match
        if self.player_mode == "custom_priority" and preferred_match is not None:
            return preferred_match
        return manager.get_current_session() or sessions[0]

    def _fetch_smtc_thread(self) -> None:
        try:
            state = asyncio.run(self._async_read_smtc())
            with self._lock:
                self._pending_state = state
        except Exception:
            pass

    async def _async_read_smtc(self) -> dict[str, Any]:
        from winrt.windows.media.control import (  # type: ignore
            GlobalSystemMediaTransportControlsSessionManager as SessionManager,
            GlobalSystemMediaTransportControlsSessionPlaybackStatus as PlaybackStatus,
        )

        manager = await SessionManager.request_async()
        session = self._pick_session(manager)
        if session is None:
            return {"has_player": False}

        pb = session.get_playback_info()
        status = pb.playback_status if pb else None
        is_playing = status == PlaybackStatus.PLAYING
        is_paused = status == PlaybackStatus.PAUSED
        props = await session.try_get_media_properties_async()
        track = (props.title or "").strip() if props else ""
        artist = (props.artist or "").strip() if props else ""
        album = (getattr(props, "album_title", "") or "").strip() if props else ""
        identity = (session.source_app_user_model_id or "Música").split("!")[0]

        progress_ratio = 0.0
        has_timeline = False
        try:
            tl = session.get_timeline_properties()
            if tl is not None:
                end_td = tl.end_time
                pos_td = tl.position
                end_s = end_td.total_seconds() if hasattr(end_td, "total_seconds") else float(getattr(end_td, "duration", 0)) / 10_000_000.0
                pos_s = pos_td.total_seconds() if hasattr(pos_td, "total_seconds") else float(getattr(pos_td, "duration", 0)) / 10_000_000.0
                if end_s > 0.5:
                    has_timeline = True
                    progress_ratio = max(0.0, min(1.0, pos_s / end_s))
        except Exception:
            pass

        thumb_bytes = b""
        if props and props.thumbnail:
            try:
                from winrt.windows.storage.streams import Buffer, InputStreamOptions  # type: ignore

                stream = await props.thumbnail.open_read_async()
                size = int(stream.size)
                if 0 < size < 2_000_000:
                    buf = Buffer(size)
                    await stream.read_async(buf, size, InputStreamOptions.READ_AHEAD)
                    thumb_bytes = bytes(memoryview(buf))
            except Exception:
                thumb_bytes = b""

        return {
            "has_player": True,
            "is_playing": is_playing,
            "is_paused": is_paused,
            "track": track,
            "artist": artist,
            "album": album,
            "identity": identity,
            "progress_ratio": progress_ratio,
            "has_timeline": has_timeline,
            "thumb_bytes": thumb_bytes,
        }

    def _run_control(self, action: str) -> None:
        if not self._smtc_available:
            return

        def worker() -> None:
            try:
                asyncio.run(self._async_control(action))
            except Exception:
                pass

        threading.Thread(target=worker, daemon=True).start()
        QTimer.singleShot(350, self._poll_tick)

    async def _async_control(self, action: str) -> None:
        from winrt.windows.media.control import (  # type: ignore
            GlobalSystemMediaTransportControlsSessionManager as SessionManager,
        )

        manager = await SessionManager.request_async()
        session = self._pick_session(manager)
        if session is None:
            return
        if action == "play_pause":
            await session.try_toggle_play_pause_async()
        elif action == "next":
            await session.try_skip_next_async()
        elif action == "prev":
            await session.try_skip_previous_async()

    def toggle_play_pause(self) -> None:
        self._run_control("play_pause")

    def next_track(self) -> None:
        self._run_control("next")

    def previous_track(self) -> None:
        self._run_control("prev")
