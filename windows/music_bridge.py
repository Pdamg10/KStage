"""Windows SMTC (System Media Transport Controls) music & video bridge with safe fallback.

Uses `winrt.windows.media.control` on Windows (bundled via `--collect-all winrt` in KStage-Windows.exe)
on a single persistent background asyncio thread to integrate with Spotify, Chrome/Edge/Firefox/Brave,
Apple Music, VLC, mpv, etc., with cover art, playback controls, and music-vs-video classification.
"""

from __future__ import annotations

import asyncio
import datetime
import re
import sys
import threading
import traceback
from typing import Any

from PyQt6.QtCore import QObject, QTimer, pyqtSignal
from PyQt6.QtGui import QPixmap

from config_store import get_config_path


_VIDEO_EXT_RE = re.compile(r"\.(mp4|mkv|webm|avi|mov|m4v|ogv|flv|wmv|ts|m2ts)(\s|$)", re.IGNORECASE)
_AUDIO_EXT_RE = re.compile(r"\.(mp3|flac|ogg|opus|wav|m4a|aac|wma|alac)(\s|$)", re.IGNORECASE)

_MUSIC_APPS = (
    "spotify", "applemusic", "itunes", "tidal", "deezer", "musicbee", "foobar2000",
    "aimp", "winamp", "mediamonkey", "zunemusic", "youtube-music", "ytmdesktop",
    "pear-desktop", "cider", "feishin", "nuclear", "plexamp", "harmonoid",
    "custom-music-player", "amazonmusic", "qobuz", "soundcloud",
)

_VIDEO_APPS = (
    "vlc", "mpv", "mpc-hc", "mpc-be", "potplayer", "kmplayer", "gom", "zunevideo",
    "kodi", "netflix", "disney", "primevideo", "crunchyroll", "stremio", "jellyfin",
    "plex", "freetube", "smplayer", "haruna", "celluloid", "clapper", "quicktime",
    "movies", "video",
)

_BROWSERS = (
    "chrome", "msedge", "edge", "firefox", "mozilla", "308046b0af4a39cb", "e7cf176e110c211b",
    "brave", "opera", "vivaldi", "zen", "librewolf", "floorp", "waterfox",
    "thorium", "arc", "chromium", "yandex", "duckduckgo",
)


def _friendly_app_name(app_id: str) -> str:
    raw = (app_id or "").strip()
    if not raw:
        return "Media"
    base = raw.split("!")[0].split("\\")[-1].split("/")[-1]
    low = base.lower()
    if "spotify" in low:
        return "Spotify"
    if "msedge" in low or "edge" in low:
        return "Edge"
    if "chrome" in low:
        return "Chrome"
    if "firefox" in low or "mozilla" in low or low in ("308046b0af4a39cb", "e7cf176e110c211b"):
        return "Firefox"
    if "brave" in low:
        return "Brave"
    if "opera" in low:
        return "Opera"
    if "vivaldi" in low:
        return "Vivaldi"
    if "zen" in low:
        return "Zen"
    if "vlc" in low:
        return "VLC"
    if "mpv" in low:
        return "mpv"
    if "zunemusic" in low:
        return "Media Player"
    if "zunevideo" in low:
        return "Películas y TV"
    if base.lower().endswith(".exe"):
        base = base[:-4]
    if "_" in base and len(base) > 18:
        base = base.split("_")[0].split(".")[-1]
    return base or "Media"


def classify_media_kind(app_id: str, track: str, album: str, playback_type: int | None = None) -> str:
    """Classify an active SMTC session as 'music' or 'video'."""
    low_app = (app_id or "").lower()
    low_track = (track or "").lower()
    clean_album = (album or "").strip()

    # 1. Explicit file extensions in title
    if _VIDEO_EXT_RE.search(low_track):
        return "video"
    if _AUDIO_EXT_RE.search(low_track):
        return "music"

    # 2. Dedicated music apps -> always music
    if any(k in low_app for k in _MUSIC_APPS):
        return "music"

    # 3. Dedicated video apps -> video
    if any(k in low_app for k in _VIDEO_APPS):
        return "video"

    # 4. Native Windows SMTC MediaPlaybackType (1 = Music, 2 = Video)
    if playback_type == 2:
        return "video"

    # 5. Web browsers (YouTube/Twitch/Netflix/anime vs Spotify Web/YouTube Music/SoundCloud)
    if any(b in low_app for b in _BROWSERS):
        if clean_album and clean_album.lower() != "youtube":
            return "music"
        if playback_type == 1 and clean_album:
            return "music"
        return "video"

    if playback_type == 1:
        return "music"
    return "music"


class MusicBridge(QObject):
    changed = pyqtSignal()
    progress_changed = pyqtSignal(float, bool)
    _state_ready = pyqtSignal(dict)
    _loop_started = pyqtSignal(bool)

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

        # Reactive media classification for PetStage ("none" | "music" | "video")
        self.pet_media_kind: str = "none"

        self._smtc_available: bool = False
        self._smtc_init_started: bool = False
        self._in_flight: bool = False
        self._flight_lock = threading.Lock()
        self._last_thumb_key: str = ""
        self._last_media_sig: tuple[str, str, str, str] | None = None
        self._last_error_key: str = ""

        # Persistent background asyncio event loop (lazy-initialized off the GUI thread -> 0 ms startup cost!)
        self._loop: asyncio.AbstractEventLoop | None = None
        self._loop_thread: threading.Thread | None = None
        self._session_manager: Any = None

        self._state_ready.connect(self._apply_state)
        self._loop_started.connect(self._on_loop_started)

        self._poll_timer = QTimer(self)
        self._poll_timer.setInterval(1500)
        self._poll_timer.timeout.connect(self._poll_tick)

    def _log_error(self, tag: str, exc: Exception) -> None:
        key = f"{tag}:{type(exc).__name__}:{exc}"
        if key == self._last_error_key:
            return
        self._last_error_key = key
        try:
            log_path = get_config_path().parent / "smtc_debug.log"
            ts = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            tb = "".join(traceback.format_exception(type(exc), exc, exc.__traceback__))
            with log_path.open("a", encoding="utf-8") as fh:
                fh.write(f"[{ts}] {tag}: {exc}\n{tb}\n")
        except Exception:
            pass

    def _ensure_loop_thread(self) -> None:
        if sys.platform != "win32":
            return
        if self._smtc_init_started:
            return
        self._smtc_init_started = True

        def runner() -> None:
            try:
                import winrt.windows.media.control  # type: ignore  # noqa: F401
            except Exception as exc:
                self._log_error("smtc_import", exc)
                self._loop_started.emit(False)
                return
            loop = asyncio.new_event_loop()
            asyncio.set_event_loop(loop)
            self._loop = loop
            self._smtc_available = True
            self._loop_started.emit(True)
            try:
                loop.run_forever()
            finally:
                loop.close()

        t = threading.Thread(target=runner, name="KStage-SMTC", daemon=True)
        t.start()
        self._loop_thread = t

    def _on_loop_started(self, ok: bool) -> None:
        self._smtc_available = ok
        if not ok or self.player_mode == "off":
            self._poll_timer.stop()
            return
        if not self._poll_timer.isActive():
            self._poll_timer.start()
        self._poll_tick()

    @property
    def is_music_playing(self) -> bool:
        return self.pet_media_kind == "music"

    @property
    def is_video_playing(self) -> bool:
        return self.pet_media_kind == "video"

    def configure(self, mode: str, preferred_player: str) -> None:
        self.player_mode = mode or "any"
        self.preferred_player = (preferred_player or "").strip().lower()
        if self.player_mode == "off" or sys.platform != "win32":
            self._poll_timer.stop()
            self._clear_state()
            return
        if not self._smtc_init_started:
            self._ensure_loop_thread()
            return
        if not self._smtc_available:
            self._poll_timer.stop()
            self._clear_state()
            return
        if not self._poll_timer.isActive():
            self._poll_timer.start()
        self._poll_tick()

    def _clear_state(self) -> None:
        changed = self.has_player or self.is_playing or bool(self.track) or self.pet_media_kind != "none"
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
        self.pet_media_kind = "none"
        self._last_thumb_key = ""
        self._last_media_sig = None
        if changed:
            self.changed.emit()

    def _poll_tick(self) -> None:
        if self.player_mode == "off" or not self._smtc_available or self._loop is None:
            return
        with self._flight_lock:
            if self._in_flight:
                return
            self._in_flight = True

        async def task() -> None:
            try:
                state = await self._async_read_smtc()
                self._state_ready.emit(state)
            except Exception as exc:
                self._session_manager = None
                self._log_error("smtc_poll", exc)
            finally:
                with self._flight_lock:
                    self._in_flight = False

        try:
            asyncio.run_coroutine_threadsafe(task(), self._loop)
        except Exception as exc:
            with self._flight_lock:
                self._in_flight = False
            self._log_error("smtc_schedule", exc)

    def _apply_state(self, state: dict[str, Any]) -> None:
        if self.player_mode == "off":
            return
        prev_meta = (
            self.has_player, self.is_playing, self.is_paused, self.track,
            self.artist, self.album, self.identity, self.pet_media_kind,
        )
        prev_prog = (round(self.progress_ratio, 3), self.has_timeline)

        self.has_player = bool(state.get("has_player", False))
        self.is_playing = bool(state.get("is_playing", False))
        self.is_paused = bool(state.get("is_paused", False))
        self.track = str(state.get("track", ""))
        self.artist = str(state.get("artist", ""))
        self.album = str(state.get("album", ""))
        self.identity = str(state.get("identity", ""))
        self.progress_ratio = float(state.get("progress_ratio", 0.0))
        self.has_timeline = bool(state.get("has_timeline", False))
        self.pet_media_kind = str(state.get("pet_media_kind", "none"))

        cover_changed = False
        if not state.get("thumb_unchanged", False):
            thumb_bytes = state.get("thumb_bytes")
            thumb_key = f"{self.track}|{self.artist}|{len(thumb_bytes) if thumb_bytes else 0}"
            if thumb_key != self._last_thumb_key:
                self._last_thumb_key = thumb_key
                if thumb_bytes:
                    pm = QPixmap()
                    self.cover_pixmap = pm if pm.loadFromData(thumb_bytes) else None
                else:
                    self.cover_pixmap = None
                cover_changed = True

        now_meta = (
            self.has_player, self.is_playing, self.is_paused, self.track,
            self.artist, self.album, self.identity, self.pet_media_kind,
        )
        now_prog = (round(self.progress_ratio, 3), self.has_timeline)

        if cover_changed or now_meta != prev_meta:
            self.changed.emit()
        elif now_prog != prev_prog:
            self.progress_changed.emit(self.progress_ratio, self.has_timeline)

    def _safe_sessions(self, manager: Any) -> list[Any]:
        try:
            return list(manager.get_sessions())
        except Exception as exc:
            self._log_error("smtc_get_sessions", exc)
            cur = manager.get_current_session()
            return [cur] if cur is not None else []

    def _pick_session(self, manager: Any) -> Any:
        sessions = self._safe_sessions(manager)
        if not sessions:
            return manager.get_current_session()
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

    def _is_session_playing(self, session: Any, playing_enum: Any) -> bool:
        try:
            pb = session.get_playback_info()
            if pb is None:
                return False
            st = pb.playback_status
            return st == playing_enum or int(st) == 4
        except Exception:
            return False

    def _pick_playing_session(self, manager: Any, primary_session: Any, playing_enum: Any) -> Any:
        """Pick an actively playing session for PetStage (falls back to any playing app unless custom_only)."""
        if primary_session is not None and self._is_session_playing(primary_session, playing_enum):
            return primary_session
        if self.player_mode == "custom_only":
            return None
        cur = manager.get_current_session()
        if cur is not None and self._is_session_playing(cur, playing_enum):
            return cur
        for s in self._safe_sessions(manager):
            if self._is_session_playing(s, playing_enum):
                return s
        return None

    async def _get_manager(self) -> Any:
        from winrt.windows.media.control import (  # type: ignore
            GlobalSystemMediaTransportControlsSessionManager as SessionManager,
        )

        if self._session_manager is None:
            self._session_manager = await SessionManager.request_async()
        return self._session_manager

    async def _read_thumbnail_bytes(self, thumbnail_ref: Any) -> bytes:
        if not thumbnail_ref:
            return b""
        stream = None
        try:
            from winrt.windows.storage.streams import Buffer, DataReader, InputStreamOptions  # type: ignore

            stream = await thumbnail_ref.open_read_async()
            size = int(stream.size)
            if not (0 < size < 2_500_000):
                return b""
            try:
                reader = DataReader(stream.get_input_stream_at(0))
                loaded = int(await reader.load_async(size))
                if loaded > 0:
                    arr = bytearray(loaded)
                    reader.read_bytes(arr)
                    return bytes(arr)
            except Exception:
                buf = Buffer(size)
                await stream.read_async(buf, size, InputStreamOptions.READ_AHEAD)
                return bytes(memoryview(buf))
        except Exception:
            return b""
        finally:
            if stream is not None and hasattr(stream, "close"):
                try:
                    stream.close()
                except Exception:
                    pass
        return b""

    async def _safe_media_props(self, session: Any) -> Any:
        try:
            return await session.try_get_media_properties_async()
        except Exception as exc:
            self._log_error("smtc_media_props", exc)
            return None

    def _safe_playback_type(self, props: Any) -> int | None:
        if props is None:
            return None
        try:
            raw_pt = getattr(props, "playback_type", None)
            return int(raw_pt) if raw_pt is not None else None
        except Exception:
            return None

    async def _async_read_smtc(self) -> dict[str, Any]:
        from winrt.windows.media.control import (  # type: ignore
            GlobalSystemMediaTransportControlsSessionPlaybackStatus as PlaybackStatus,
        )

        manager = await self._get_manager()
        session = self._pick_session(manager)
        if session is None:
            self._last_media_sig = None
            return {"has_player": False, "pet_media_kind": "none"}

        pb = session.get_playback_info()
        status = pb.playback_status if pb else None
        is_playing = status == PlaybackStatus.PLAYING or (status is not None and int(status) == 4)
        is_paused = status == PlaybackStatus.PAUSED or (status is not None and int(status) == 5)
        props = await self._safe_media_props(session)
        track = (props.title or "").strip() if props else ""
        artist = (props.artist or "").strip() if props else ""
        album = (getattr(props, "album_title", "") or "").strip() if props else ""
        raw_app_id = session.source_app_user_model_id or ""
        identity = _friendly_app_name(raw_app_id)

        # Classify active media for PetStage (music vs video)
        pet_media_kind = "none"
        pet_session = self._pick_playing_session(manager, session, PlaybackStatus.PLAYING)
        if pet_session is not None:
            if pet_session is session:
                p_props = props
                p_app = raw_app_id
                p_track = track
                p_album = album
            else:
                p_props = await self._safe_media_props(pet_session)
                p_app = pet_session.source_app_user_model_id or ""
                p_track = (p_props.title or "").strip() if p_props else ""
                p_album = (getattr(p_props, "album_title", "") or "").strip() if p_props else ""
            pt_val = self._safe_playback_type(p_props)
            pet_media_kind = classify_media_kind(p_app, p_track, p_album, pt_val)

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

        # Read album art stream ONLY when track/artist/album/app actually changes
        # (eliminates up to 2.5 MB WinRT IRandomAccessStream reads every 1.5 seconds!)
        media_sig = (raw_app_id, track, artist, album)
        if media_sig == self._last_media_sig:
            thumb_unchanged = True
            thumb_bytes = b""
        else:
            self._last_media_sig = media_sig
            thumb_unchanged = False
            thumb_bytes = await self._read_thumbnail_bytes(props.thumbnail if props else None)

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
            "thumb_unchanged": thumb_unchanged,
            "thumb_bytes": thumb_bytes,
            "pet_media_kind": pet_media_kind,
        }

    def _run_control(self, action: str) -> None:
        if not self._smtc_available or self._loop is None:
            return

        async def task() -> None:
            try:
                await self._async_control(action)
            except Exception as exc:
                self._log_error(f"smtc_ctrl_{action}", exc)

        try:
            asyncio.run_coroutine_threadsafe(task(), self._loop)
        except Exception as exc:
            self._log_error(f"smtc_ctrl_sched_{action}", exc)
        QTimer.singleShot(350, self._poll_tick)

    async def _async_control(self, action: str) -> None:
        manager = await self._get_manager()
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
