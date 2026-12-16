"""Pure 1:1 uniform pixel-art renderer (18x18 grid, zero mixels) & Vector Kumo renderer for Windows."""

from __future__ import annotations

from collections import OrderedDict

from PyQt6.QtCore import QRectF, Qt
from PyQt6.QtGui import QColor, QFont, QPainter, QPen, QPixmap
from PyQt6.QtWidgets import QWidget

from pets_loader import get_pet_by_id

# LRU cache of rendered 18x18 pixel-art QPixmaps -> turns ~250 Python fillRect + QColor calls
# per frame into 1 single painter.drawPixmap() blit (massive win on Win32 layered windows).
_SPRITE_CACHE: OrderedDict[tuple, QPixmap] = OrderedDict()
_SPRITE_CACHE_MAX = 96

# Reusable cached QColors for fixed accent/expression pixels
_STATIC_COLORS: dict[str, QColor] = {}


def _qcolor(hex_str: str) -> QColor:
    c = _STATIC_COLORS.get(hex_str)
    if c is None:
        c = QColor(hex_str)
        _STATIC_COLORS[hex_str] = c
    return c


def clear_sprite_cache() -> None:
    _SPRITE_CACHE.clear()


def _hex_lum(color: QColor) -> float:
    return 0.299 * color.redF() + 0.587 * color.greenF() + 0.114 * color.blueF()


def _is_dark(color: QColor) -> bool:
    return _hex_lum(color) < 0.42


def _has_contrast(a: QColor, b: QColor) -> bool:
    return abs(_hex_lum(a) - _hex_lum(b)) >= 0.22


def draw_pixel_pet(
    painter: QPainter,
    rect: QRectF,
    species_id: str,
    expression: str = "idle",
    is_blinking: bool = False,
    facing_right: bool = True,
    walk_step: int = 0,
    accent_hex: str = "#c4b5fd",
    wearing_headphones: bool = False,
    is_dancing: bool = False,
    dance_move: int = 0,
    dance_beat: int = 0,
    tablet_frame: int = 0,
) -> None:
    """Render any 16x16 pet on a strict 18x18 1:1 pixel grid (zero mixels, zero ghost eyes)."""
    pet = get_pet_by_id(species_id)
    grid: list[str] = pet.get("grid", [])
    palette: dict[str, str] = pet.get("palette", {})
    if not grid:
        return

    grid_w, grid_h = 18, 18
    pad_x, pad_y = 1, 2
    cell = max(2, int(min(rect.width() / grid_w, rect.height() / grid_h)))
    origin_x = int(rect.x() + (rect.width() - grid_w * cell) / 2)
    origin_y = int(rect.y() + (rect.height() - grid_h * cell) / 2)

    expr = expression or "idle"
    watching_active = expr == "watching"
    dancing_active = is_dancing and expr == "music"
    eff_blink = bool(is_blinking) and (expr in ("idle", "curious") or watching_active)
    eff_walk = walk_step if (not watching_active and not dancing_active) else 0
    eff_hp = bool(wearing_headphones or expr == "music")
    eff_dance = (dance_move % 4, dance_beat % 4) if dancing_active else None
    eff_tablet = (abs(tablet_frame) % 36) if watching_active else -1

    cache_key = (
        pet.get("id", species_id),
        cell,
        expr,
        eff_blink,
        bool(facing_right),
        eff_walk,
        accent_hex,
        eff_hp,
        eff_dance,
        eff_tablet,
    )
    cached_pm = _SPRITE_CACHE.get(cache_key)
    if cached_pm is not None:
        _SPRITE_CACHE.move_to_end(cache_key)
        painter.drawPixmap(origin_x, origin_y, cached_pm)
        return

    pm = QPixmap(grid_w * cell, grid_h * cell)
    pm.fill(Qt.GlobalColor.transparent)
    sp = QPainter(pm)
    sp.setRenderHint(QPainter.RenderHint.Antialiasing, False)

    accent_col = _qcolor(accent_hex)
    resolved_pal: dict[str, QColor] = {}
    for k, v in palette.items():
        if v:
            resolved_pal[k] = accent_col if v == "ACCENT" else _qcolor(v)

    def resolve_col(ch: str) -> QColor | None:
        if not ch or ch == ".":
            return None
        return resolved_pal.get(ch)

    def draw_canvas_px(cx: int, cy: int, col: QColor | None) -> None:
        if col is None or cx < 0 or cx >= grid_w or cy < 0 or cy >= grid_h:
            return
        rx = cx if facing_right else (grid_w - 1 - cx)
        sp.fillRect(rx * cell, cy * cell, cell, cell, col)

    def draw_sprite_px(sx: int, sy: int, col: QColor | None) -> None:
        draw_canvas_px(sx + pad_x, sy + pad_y, col)

    eyes: list[list[int]] = pet.get("eyes", [])

    def cell_char_at(sx: int, sy: int) -> str:
        if 0 <= sy < 16 and 0 <= sx < 16 and sy < len(grid) and sx < len(grid[sy]):
            return grid[sy][sx]
        return "."

    def is_eye_socket_pixel(sx: int, sy: int) -> bool:
        for ex, ey in eyes:
            if abs(sx - ex) <= 1 and abs(sy - ey) <= 1:
                return True
        return False

    def eye_bg_at(sx: int, sy: int) -> QColor:
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1)):
            ch = cell_char_at(sx + dx, sy + dy)
            if ch not in (".", "e", "o"):
                c = resolve_col(ch)
                if c is not None:
                    return c
        return resolve_col("1") or QColor("#f8fafc")

    outline_col = _qcolor(palette.get("o", "#1e1b2e"))
    base_eye_col = resolve_col("e") or outline_col
    primary_col = resolve_col("1") or _qcolor("#f8fafc")

    body_shift_x = 0
    body_shift_y = 0
    upper_bounce_y = 0
    left_paw_lift = 0
    right_paw_lift = 0
    sit_shift_y = 0

    if watching_active:
        max_eye_y = max((ey for _ex, ey in eyes), default=8)
        sit_shift_y = -2 if max_eye_y >= 10 else (0 if max_eye_y >= 9 else 1)
    elif dancing_active:
        mv = dance_move % 4
        bt = dance_beat % 4
        if mv == 0:
            if bt == 0:
                body_shift_x = -1
                left_paw_lift = 1
            elif bt == 1:
                upper_bounce_y = 1
            elif bt == 2:
                body_shift_x = 1
                right_paw_lift = 1
            else:
                upper_bounce_y = 1
        elif mv == 1:
            if bt == 0:
                body_shift_y = -1
                left_paw_lift = 1
            elif bt == 1:
                upper_bounce_y = 1
            elif bt == 2:
                body_shift_y = -1
                right_paw_lift = 1
            else:
                upper_bounce_y = 1
        elif mv == 2:
            if bt == 0:
                body_shift_x = 1
                upper_bounce_y = 1
            elif bt == 1:
                left_paw_lift = 1
            elif bt == 2:
                body_shift_x = -1
                upper_bounce_y = 1
            else:
                body_shift_y = -1
        else:
            if bt in (0, 2):
                upper_bounce_y = 1
            else:
                body_shift_y = -2
                left_paw_lift = 1
                right_paw_lift = 1

    def sprite_offset_y(sy: int) -> int:
        if watching_active:
            return 0 if sy >= 14 else sit_shift_y
        if dancing_active:
            return (body_shift_y + upper_bounce_y) if sy <= 11 else body_shift_y
        return 0

    def draw_pose_px(sx: int, sy: int, col: QColor | None) -> None:
        draw_sprite_px(sx + body_shift_x, sy + sprite_offset_y(sy), col)

    replace_eyes = (expr != "idle" and not watching_active) or is_blinking

    # 1. Base 16x16 body (clearing only eye-socket 'e' cells -> preserves Creeper mouth!)
    for y in range(16):
        row = grid[y] if y < len(grid) else ""
        for x in range(min(16, len(row))):
            ch = row[x]
            if ch == ".":
                continue
            col = resolve_col(ch)
            if col is None:
                continue
            if ch == "e" and replace_eyes and is_eye_socket_pixel(x, y):
                col = eye_bg_at(x, y)
            draw_y = y + sprite_offset_y(y)
            if dancing_active:
                if left_paw_lift > 0 and y >= 14 and x < 8:
                    draw_y -= left_paw_lift
                elif right_paw_lift > 0 and y >= 14 and x >= 8:
                    draw_y -= right_paw_lift
            elif not watching_active and walk_step == 1 and y >= 14 and x < 8:
                draw_y = y - 1
            draw_sprite_px(x + body_shift_x, draw_y, col)

    def stroke_for_bg(bg: QColor) -> QColor:
        if _is_dark(bg):
            return base_eye_col if not _is_dark(base_eye_col) else QColor("#f8fafc")
        return outline_col

    def draw_closed_eyelid(ex: int, ey: int, is_left: bool, sc: QColor) -> None:
        draw_pose_px(ex, ey, sc)
        outer_x = ex - 1 if is_left else ex + 1
        inner_x = ex + 1 if is_left else ex - 1
        outer_ch = cell_char_at(outer_x, ey)
        inner_ch = cell_char_at(inner_x, ey)
        if outer_ch not in (".", "o", "e"):
            draw_pose_px(outer_x, ey, sc)
        elif inner_ch not in (".", "o", "e"):
            draw_pose_px(inner_x, ey, sc)

    def can_draw_accent_px(sx: int, sy: int, draw_col: QColor) -> bool:
        ch = cell_char_at(sx, sy)
        if ch in (".", "o"):
            return False
        if ch == "e":
            return True
        existing = resolve_col(ch)
        return _has_contrast(draw_col, existing) if existing is not None else False

    # 2. Pure 1:1 Eyes (high contrast across ALL 44 characters!)
    for i, (ex, ey) in enumerate(eyes):
        is_left = i == 0
        outer_x = ex - 1 if is_left else ex + 1
        bg = eye_bg_at(ex, ey)
        dark_bg = _is_dark(bg)
        sc = stroke_for_bg(bg)

        if is_blinking and (expr in ("idle", "curious") or watching_active):
            draw_closed_eyelid(ex, ey, is_left, sc)
        elif expr == "idle" or watching_active:
            pass
        elif expr in ("sleepy", "low_battery"):
            draw_closed_eyelid(ex, ey, is_left, sc)
        elif expr in ("happy", "music"):
            if ey > 0 and can_draw_accent_px(ex, ey - 1, sc) and can_draw_accent_px(outer_x, ey, sc):
                draw_pose_px(ex, ey - 1, sc)
                draw_pose_px(outer_x, ey, sc)
            else:
                draw_closed_eyelid(ex, ey, is_left, sc)
        elif expr == "love":
            draw_pose_px(ex, ey, QColor("#fb7185" if dark_bg else "#e11d48"))
            if ey > 0 and can_draw_accent_px(ex, ey - 1, QColor("#fb7185")):
                draw_pose_px(ex, ey - 1, QColor("#fb7185"))
        elif expr == "wink":
            if is_left:
                draw_pose_px(ex, ey, base_eye_col if _has_contrast(base_eye_col, bg) else sc)
            else:
                draw_closed_eyelid(ex, ey, is_left, sc)
        elif expr == "cheeky":
            if is_left:
                draw_closed_eyelid(ex, ey, is_left, sc)
            else:
                draw_pose_px(ex, ey, base_eye_col if _has_contrast(base_eye_col, bg) else sc)
        elif expr in ("shy", "tickled"):
            draw_closed_eyelid(ex, ey, is_left, sc)
        elif expr in ("spin", "excited"):
            amber = QColor("#d97706")
            star_col = QColor("#fde047") if dark_bg else (amber if _has_contrast(amber, bg) else sc)
            draw_pose_px(ex, ey, star_col)
            top_col = QColor("#fef08a" if dark_bg else "#f59e0b")
            if ey > 0 and can_draw_accent_px(ex, ey - 1, top_col):
                draw_pose_px(ex, ey - 1, top_col)
        elif expr in ("surprised", "lifted", "falling"):
            if dark_bg:
                draw_pose_px(ex, ey, QColor("#ffffff"))
                if ey > 0 and can_draw_accent_px(ex, ey - 1, QColor("#e2e8f0")):
                    draw_pose_px(ex, ey - 1, QColor("#e2e8f0"))
            else:
                draw_pose_px(ex, ey, sc)
                if ey > 0 and can_draw_accent_px(ex, ey - 1, sc):
                    draw_pose_px(ex, ey - 1, sc)
        elif expr == "grumpy":
            draw_pose_px(ex, ey, sc)
            if ey > 0 and can_draw_accent_px(outer_x, ey - 1, sc):
                draw_pose_px(outer_x, ey - 1, sc)
        elif expr == "proud":
            draw_closed_eyelid(ex, ey, is_left, sc)
        elif expr == "curious":
            draw_pose_px(ex, ey, base_eye_col if _has_contrast(base_eye_col, bg) else sc)
            if is_left and ey >= 2 and can_draw_accent_px(ex, ey - 2, sc):
                draw_pose_px(ex, ey - 2, sc)
        elif expr in ("dizzy", "landed"):
            left_y = (ey - 1) if (is_left and ey > 0 and can_draw_accent_px(ex, ey - 1, sc)) else ey
            draw_pose_px(ex, left_y, sc)
            if not is_left and can_draw_accent_px(outer_x, ey, sc):
                draw_pose_px(outer_x, ey, sc)
        elif expr == "hot":
            draw_closed_eyelid(ex, ey, is_left, sc)
        elif expr == "heavy":
            amber = QColor("#d97706")
            glow_col = QColor("#fde047") if dark_bg else (amber if _has_contrast(amber, bg) else sc)
            draw_pose_px(ex, ey, glow_col)
            if ey > 0 and can_draw_accent_px(ex, ey - 1, sc):
                draw_pose_px(ex, ey - 1, sc)

    # 3. Mouth / Tongue / Sunglasses
    if len(eyes) >= 2:
        left_x = min(eyes[0][0], eyes[1][0])
        right_x = max(eyes[0][0], eyes[1][0])
        mid_x = (left_x + right_x) // 2
        eye_y = eyes[0][1]
        mouth_y = min(14, eye_y + 1)

        if expr == "cool":
            frame_col = QColor("#334155" if _is_dark(eye_bg_at(left_x, eye_y)) else "#0f172a")
            for x in range(max(1, left_x - 1), min(14, right_x + 1) + 1):
                draw_pose_px(x, eye_y, frame_col)
            draw_pose_px(left_x, eye_y, QColor("#e2e8f0"))
            draw_pose_px(right_x, eye_y, QColor("#e2e8f0"))
        elif expr == "cheeky":
            draw_pose_px(mid_x, min(14, mouth_y + 1), QColor("#fb7185"))
        elif expr in ("surprised", "lifted", "falling"):
            draw_pose_px(mid_x, mouth_y, outline_col)
        elif expr in ("tickled", "excited"):
            draw_pose_px(mid_x, mouth_y, QColor("#fb7185"))
            if mid_x + 1 < right_x:
                draw_pose_px(mid_x + 1, mouth_y, QColor("#fb7185"))
        elif dancing_active and (dance_beat % 4) in (1, 3):
            draw_pose_px(mid_x, mouth_y, QColor("#fb7185"))

    # 4. Blush cheeks
    if expr in ("shy", "love", "happy", "wink", "cheeky", "hot", "tickled") or dancing_active:
        intense = expr in ("shy", "love", "hot", "tickled")
        blush_col = QColor("#fb7185" if intense else "#fda4af")
        for bx, by in pet.get("blush", []):
            draw_pose_px(bx, by, blush_col)

    # 5. Pure 1:1 Above-head / Side Pixel Accents
    if expr == "hot":
        draw_canvas_px(15, 4, QColor("#bae6fd"))
        draw_canvas_px(15, 5, QColor("#38bdf8"))
    elif expr == "grumpy":
        for cx, cy in ((14, 1), (16, 1), (14, 3), (16, 3)):
            draw_canvas_px(cx, cy, QColor("#ef4444"))
        draw_canvas_px(15, 2, QColor("#fca5a5"))
    elif expr == "love":
        for cx, cy in ((14, 1), (16, 1), (14, 2), (16, 2), (15, 3)):
            draw_canvas_px(cx, cy, QColor("#f43f5e"))
        draw_canvas_px(15, 2, QColor("#fb7185"))
    elif expr in ("spin", "excited", "proud", "wink"):
        for cx, cy in ((15, 1), (14, 2), (16, 2), (15, 3)):
            draw_canvas_px(cx, cy, QColor("#fde047"))
        draw_canvas_px(15, 2, QColor("#ffffff"))
        if expr in ("spin", "excited"):
            for cx, cy in ((2, 2), (1, 3), (3, 3), (2, 4)):
                draw_canvas_px(cx, cy, QColor("#fde047"))
            draw_canvas_px(2, 3, QColor("#ffffff"))
    elif expr in ("dizzy", "landed"):
        draw_canvas_px(5, 1, QColor("#fde047"))
        draw_canvas_px(9, 0, accent_col)
        draw_canvas_px(13, 1, QColor("#fde047"))
    elif expr == "curious":
        for cx, cy in ((14, 0), (15, 0), (16, 1), (15, 2), (15, 4)):
            draw_canvas_px(cx, cy, accent_col)
    elif expr == "surprised":
        for cy in (0, 1, 2, 4):
            draw_canvas_px(15, cy, QColor("#fde047"))
    elif expr == "heavy":
        for cx, cy in ((16, 0), (15, 1), (14, 2), (15, 2), (16, 2)):
            draw_canvas_px(cx, cy, QColor("#fde047"))
        draw_canvas_px(15, 3, QColor("#f59e0b"))
        draw_canvas_px(14, 4, QColor("#f59e0b"))
    elif expr in ("sleepy", "low_battery"):
        # Crisp 4x4 1:1 pixel "Z" with diagonal (mirror-compensated so it always reads forward!)
        z_top_diag_x = 16 if facing_right else 15
        z_bot_diag_x = 15 if facing_right else 16
        for cx, cy in (
            (14, 0), (15, 0), (16, 0), (17, 0),
            (z_top_diag_x, 1),
            (z_bot_diag_x, 2),
            (14, 3), (15, 3), (16, 3), (17, 3),
        ):
            draw_canvas_px(cx, cy, accent_col)

    # 5B. Pure 1:1 Pixel-Art Dance Accents (waving paws, beat sparkles, jump pips)
    if dancing_active:
        mv = dance_move % 4
        bt = dance_beat % 4
        if mv == 2:
            if bt in (0, 3):
                draw_canvas_px(16, 10, outline_col)
                draw_canvas_px(15, 11, primary_col)
                draw_canvas_px(16, 11, primary_col)
            if bt in (2, 3):
                draw_canvas_px(1, 10, outline_col)
                draw_canvas_px(1, 11, primary_col)
                draw_canvas_px(2, 11, primary_col)

        if mv == 3 and bt in (1, 3):
            draw_canvas_px(5, 17, accent_col)
            draw_canvas_px(12, 17, accent_col)
            draw_canvas_px(2, 1, QColor("#fde047"))
            draw_canvas_px(15, 1, QColor("#fde047"))
        elif bt == 0:
            draw_canvas_px(2, 2, accent_col)
            draw_canvas_px(1, 3, QColor("#fde047"))
        elif bt == 2:
            draw_canvas_px(15, 2, accent_col)
            draw_canvas_px(16, 3, QColor("#fde047"))
        elif bt == 3:
            for cx, cy in ((15, 1), (14, 2), (16, 2), (15, 3)):
                draw_canvas_px(cx, cy, QColor("#fde047"))
            draw_canvas_px(15, 2, QColor("#ffffff"))

    # 6. Pure 1:1 Pixel Headphones whenever music is playing (persists across ALL expressions!)
    if wearing_headphones or expr == "music":
        hp_shift_y = (body_shift_y + upper_bounce_y) if dancing_active else 0
        hp_pulse = dancing_active and (dance_beat % 4) in (1, 3)
        ear_col = accent_col.lighter(128) if hp_pulse else accent_col
        for hx in range(5, 13):
            draw_canvas_px(hx + body_shift_x, 3 + hp_shift_y, accent_col)
        draw_canvas_px(4 + body_shift_x, 4 + hp_shift_y, accent_col)
        draw_canvas_px(13 + body_shift_x, 4 + hp_shift_y, accent_col)
        for hy in range(5, 10):
            draw_canvas_px(3 + body_shift_x, hy + hp_shift_y, ear_col)
            draw_canvas_px(14 + body_shift_x, hy + hp_shift_y, ear_col)
        if hp_pulse:
            draw_canvas_px(3 + body_shift_x, 7 + hp_shift_y, QColor("#ffffff"))
            draw_canvas_px(14 + body_shift_x, 7 + hp_shift_y, QColor("#ffffff"))

    # 7. Pure 1:1 Pixel-Art Tablet & 3 Looping 8-Bit Mini-Shows while Watching Video!
    if watching_active:
        f = abs(tablet_frame) % 36
        show_idx = f // 12
        sf = f % 12

        for tx in range(4, 14):
            draw_canvas_px(tx, 12, QColor("#475569" if 5 <= tx <= 12 else "#0f172a"))
            draw_canvas_px(tx, 17, QColor("#0f172a"))
        for ty in range(13, 17):
            draw_canvas_px(4, ty, QColor("#1e293b"))
            draw_canvas_px(13, ty, QColor("#1e293b"))
        draw_canvas_px(13, 13, QColor("#38bdf8" if (f % 4) < 2 else "#4ade80"))

        def draw_screen_px(sx: int, sy: int, hex_c: str) -> None:
            if 0 <= sx <= 7 and 0 <= sy <= 3:
                draw_canvas_px(5 + sx, 13 + sy, QColor(hex_c))

        if show_idx == 0:
            # Show 0: 8-bit Platformer Runner
            for sx in range(8):
                draw_screen_px(sx, 0, "#0c4a6e")
                draw_screen_px(sx, 1, "#0284c7")
                draw_screen_px(sx, 2, "#0369a1")
                draw_screen_px(sx, 3, "#22c55e" if ((sx + sf) % 2 == 0) else "#16a34a")
            cloud_x = (7 - (sf // 2)) % 8
            draw_screen_px(cloud_x, 0, "#e0f2fe")
            draw_screen_px((cloud_x + 1) % 8, 0, "#bae6fd")
            obs_x = 7 - (sf % 8)
            draw_screen_px(obs_x, 2, "#f43f5e")
            hero_y = 1 if (1 <= obs_x <= 3) else 2
            draw_screen_px(2, hero_y, "#fde047")
            if hero_y == 1:
                draw_screen_px(1, 1, "#fef08a")
        elif show_idx == 1:
            # Show 1: 8-bit Space Rocket & Starfield
            for sx in range(8):
                for sy in range(4):
                    draw_screen_px(sx, sy, "#0f172a" if sy in (0, 3) else "#1e1b4b")
            draw_screen_px(7 - (sf % 8), 0, "#e2e8f0")
            draw_screen_px((10 - sf) % 8, 3, "#38bdf8")
            draw_screen_px((13 - sf) % 8, 1, "#cbd5e1")
            rocket_y = 1 if (sf % 4) < 2 else 2
            draw_screen_px(0, rocket_y, "#f97316" if (sf % 2 == 0) else "#fde047")
            draw_screen_px(1, rocket_y, "#f8fafc")
            draw_screen_px(2, rocket_y, "#38bdf8")
            draw_screen_px(3 + (sf % 5), rocket_y, "#f472b6" if (sf % 2 == 0) else "#38bdf8")
        else:
            # Show 2: Retro Pixel Sunset Ocean
            for sx in range(8):
                draw_screen_px(sx, 0, "#f43f5e")
                draw_screen_px(sx, 1, "#fb923c")
                draw_screen_px(sx, 2, "#38bdf8" if ((sx + sf) % 3 == 0) else "#0284c7")
                draw_screen_px(sx, 3, "#7dd3fc" if ((sx + sf + 1) % 3 == 0) else "#0369a1")
            draw_screen_px(5, 0, "#fde047")
            draw_screen_px(6, 0, "#fde047")
            draw_screen_px(5, 1, "#fef08a")
            draw_screen_px(6, 1, "#fef08a")
            draw_screen_px(5 if (sf % 2 == 0) else 6, 2, "#fef08a")
            draw_screen_px(6 if (sf % 2 == 0) else 5, 3, "#fde047")
            draw_screen_px(sf % 5, 1, "#1e1b2e")

        # Character-colored 1:1 pixel paws gripping left & right tablet bezels
        draw_canvas_px(3, 14, outline_col)
        draw_canvas_px(3, 15, outline_col)
        draw_canvas_px(4, 14, primary_col)
        draw_canvas_px(4, 15, primary_col)

        draw_canvas_px(14, 14, outline_col)
        draw_canvas_px(14, 15, outline_col)
        draw_canvas_px(13, 14, primary_col)
        draw_canvas_px(13, 15, primary_col)

    sp.end()
    _SPRITE_CACHE[cache_key] = pm
    if len(_SPRITE_CACHE) > _SPRITE_CACHE_MAX:
        _SPRITE_CACHE.popitem(last=False)
    painter.drawPixmap(origin_x, origin_y, pm)


def draw_vector_kumo(
    painter: QPainter,
    rect: QRectF,
    expression: str = "idle",
    is_blinking: bool = False,
    is_lifted: bool = False,
    facing_right: bool = True,
    accent_hex: str = "#c4b5fd",
    wearing_headphones: bool = False,
    tablet_frame: int = 0,
) -> None:
    """Draw the built-in smooth vector cloud spirit Kumo."""
    painter.save()
    painter.setRenderHint(QPainter.RenderHint.Antialiasing, True)

    u = min(rect.width(), rect.height()) / 100.0
    ox = rect.x() + (rect.width() - 100.0 * u) / 2.0
    oy = rect.y() + (rect.height() - 100.0 * u) / 2.0

    accent = QColor(accent_hex)
    cloud = QColor(
        int(245 * 0.86 + accent.red() * 0.14),
        int(247 * 0.86 + accent.green() * 0.14),
        int(255 * 0.86 + accent.blue() * 0.14),
        248,
    )
    outline = QColor(accent.red(), accent.green(), accent.blue(), 145)
    eye_col = QColor("#1e1b2e")

    # Headphones band in music mode (persists across expressions while music plays)
    if wearing_headphones or expression == "music":
        painter.setPen(QPen(accent, max(2.5, 4.0 * u)))
        painter.setBrush(Qt.BrushStyle.NoBrush)
        painter.drawRoundedRect(QRectF(ox + 16 * u, oy + 12 * u, 68 * u, 46 * u), 32 * u, 32 * u)

    painter.setPen(QPen(outline, max(1.2, 1.6 * u)))
    painter.setBrush(cloud)
    painter.drawEllipse(QRectF(ox + 20 * u, oy + 16 * u, 24 * u, 24 * u))
    painter.drawEllipse(QRectF(ox + 56 * u, oy + 16 * u, 24 * u, 24 * u))
    painter.drawEllipse(QRectF(ox + 8 * u, oy + 40 * u, 34 * u, 34 * u))
    painter.drawEllipse(QRectF(ox + 58 * u, oy + 40 * u, 34 * u, 34 * u))
    painter.drawRoundedRect(QRectF(ox + 15 * u, oy + 22 * u, 70 * u, 62 * u), 30 * u, 30 * u)

    painter.setPen(Qt.PenStyle.NoPen)
    painter.drawRoundedRect(QRectF(ox + 17 * u, oy + 26 * u, 66 * u, 54 * u), 26 * u, 26 * u)

    if wearing_headphones or expression == "music":
        painter.setBrush(accent)
        painter.drawRoundedRect(QRectF(ox + 9 * u, oy + 41 * u, 11 * u, 19 * u), 5 * u, 5 * u)
        painter.drawRoundedRect(QRectF(ox + 80 * u, oy + 41 * u, 11 * u, 19 * u), 5 * u, 5 * u)

    painter.setPen(QPen(outline, max(1.0, 1.3 * u)))
    painter.setBrush(cloud)
    foot_y = (82 if is_lifted else 78) * u
    foot_h = (14 if is_lifted else 10) * u
    painter.drawRoundedRect(QRectF(ox + 31 * u, oy + foot_y, 12 * u, foot_h), 6 * u, 6 * u)
    painter.drawRoundedRect(QRectF(ox + 57 * u, oy + foot_y, 12 * u, foot_h), 6 * u, 6 * u)

    painter.setPen(Qt.PenStyle.NoPen)
    intense = expression in ("shy", "hot", "love", "tickled")
    painter.setBrush(QColor(250, 115, 143, 195 if intense else 120))
    painter.drawRoundedRect(QRectF(ox + 24 * u, oy + 55 * u, 11 * u, 6 * u), 3 * u, 3 * u)
    painter.drawRoundedRect(QRectF(ox + 65 * u, oy + 55 * u, 11 * u, 6 * u), 3 * u, 3 * u)

    fx = ox + (2.0 * u if facing_right else -2.0 * u)

    if expression == "cool":
        painter.setBrush(QColor("#0f172a"))
        painter.drawRoundedRect(QRectF(fx + 20 * u, oy + 43 * u, 60 * u, 4 * u), 2 * u, 2 * u)
        painter.drawRoundedRect(QRectF(fx + 23 * u, oy + 42 * u, 22 * u, 13 * u), 3.5 * u, 3.5 * u)
        painter.drawRoundedRect(QRectF(fx + 55 * u, oy + 42 * u, 22 * u, 13 * u), 3.5 * u, 3.5 * u)
        painter.setBrush(QColor("#e2e8f0"))
        painter.drawRoundedRect(QRectF(fx + 26 * u, oy + 44.5 * u, 7 * u, 2.5 * u), 1 * u, 1 * u)
        painter.drawRoundedRect(QRectF(fx + 58 * u, oy + 44.5 * u, 7 * u, 2.5 * u), 1 * u, 1 * u)
    elif expression in ("idle", "curious", "watching", "lifted", "falling", "surprised", "heavy", "hot"):
        ew = (10.5 if expression in ("surprised", "lifted") else 8.5) * u
        eh = (2.2 if is_blinking else (11.5 if expression in ("surprised", "lifted") else 9.5)) * u
        painter.setBrush(eye_col)
        for ex in (33 * u, 67 * u):
            painter.drawRoundedRect(QRectF(fx + ex - ew / 2, oy + 48 * u - eh / 2, ew, eh), eh / 2, eh / 2)
            if not is_blinking:
                painter.setBrush(QColor("#ffffff"))
                painter.drawEllipse(QRectF(fx + ex - ew / 2 + 2 * u, oy + 48 * u - eh / 2 + 1.6 * u, 2.8 * u, 2.8 * u))
                painter.setBrush(eye_col)
    else:
        glyphs = {
            "happy": ("^", "^", eye_col),
            "music": ("^", "^", eye_col),
            "love": ("♥", "♥", QColor("#f43f5e")),
            "wink": ("●", "<", eye_col),
            "cheeky": (">", "●", eye_col),
            "proud": ("¬", "¬", eye_col),
            "spin": ("★", "★", QColor("#f59e0b")),
            "excited": ("★", "★", QColor("#f59e0b")),
            "shy": (">", "<", eye_col),
            "grumpy": (">", "<", eye_col),
            "tickled": (">", "<", eye_col),
            "sleepy": ("u", "u", eye_col),
            "low_battery": ("u", "u", eye_col),
            "landed": ("@", "@", eye_col),
            "dizzy": ("@", "@", eye_col),
        }
        le, re_g, gcol = glyphs.get(expression, ("^", "^", eye_col))
        f = QFont()
        f.setPixelSize(max(10, int(15 * u)))
        f.setBold(True)
        painter.setFont(f)
        painter.setPen(gcol)
        painter.drawText(QRectF(fx + 22 * u, oy + 38 * u, 22 * u, 20 * u), Qt.AlignmentFlag.AlignCenter, le)
        painter.drawText(QRectF(fx + 56 * u, oy + 38 * u, 22 * u, 20 * u), Qt.AlignmentFlag.AlignCenter, re_g)

    mouth_map = {
        "surprised": "o", "falling": "o", "lifted": "o",
        "happy": "◡", "love": "◡", "music": "◡", "spin": "◡", "excited": "◡", "tickled": "◡",
        "wink": "‿", "cool": "‿", "proud": "‿",
        "grumpy": "︿", "sleepy": "–", "low_battery": "–",
        "hot": "﹏", "landed": "~", "dizzy": "~", "curious": "·", "watching": "·",
    }
    mf = QFont()
    mf.setPixelSize(max(9, int(13 * u)))
    mf.setWeight(QFont.Weight.DemiBold)
    painter.setFont(mf)
    painter.setPen(eye_col)
    painter.drawText(QRectF(fx + 35 * u, oy + 52 * u, 30 * u, 16 * u), Qt.AlignmentFlag.AlignCenter, mouth_map.get(expression, "ω"))

    if expression == "cheeky":
        painter.setPen(QPen(eye_col, max(0.8, u)))
        painter.setBrush(QColor("#fb7185"))
        painter.drawRoundedRect(QRectF(fx + 47 * u, oy + 61 * u, 6.5 * u, 7.5 * u), 3.2 * u, 3.2 * u)
    elif expression == "grumpy":
        painter.setPen(Qt.PenStyle.NoPen)
        painter.setBrush(QColor("#ef4444"))
        painter.drawRoundedRect(QRectF(fx + 72 * u, oy + 29 * u, 10 * u, 2.2 * u), u, u)
        painter.drawRoundedRect(QRectF(fx + 75.5 * u, oy + 25.5 * u, 2.2 * u, 10 * u), u, u)
    elif expression == "hot":
        painter.setPen(Qt.PenStyle.NoPen)
        painter.setBrush(QColor("#38bdf8"))
        painter.drawRoundedRect(QRectF(fx + 73 * u, oy + 30 * u, 6 * u, 9 * u), 3 * u, 3 * u)
    elif expression == "watching":
        # Mini sitting tablet + glowing pixel screen + cloud hands
        tx, ty, tw, th = ox + 20 * u, oy + 62 * u, 60 * u, 32 * u
        painter.setPen(QPen(QColor("#475569"), max(1.5, 2.0 * u)))
        painter.setBrush(QColor("#0f172a"))
        painter.drawRoundedRect(QRectF(tx, ty, tw, th), 4 * u, 4 * u)

        show_idx = (abs(tablet_frame) % 36) // 12
        sx, sy, sw, sh = tx + 4 * u, ty + 4 * u, tw - 8 * u, th - 8 * u
        painter.setPen(Qt.PenStyle.NoPen)
        painter.setBrush(QColor("#0284c7" if show_idx == 0 else ("#1e1b4b" if show_idx == 1 else "#fb923c")))
        painter.drawRoundedRect(QRectF(sx, sy, sw, sh), 2 * u, 2 * u)
        painter.setBrush(QColor("#22c55e" if show_idx == 0 else ("#0f172a" if show_idx == 1 else "#0284c7")))
        painter.drawRect(QRectF(sx, sy + sh * 0.66, sw, sh * 0.34))
        ax = sx + (4 + ((tablet_frame * 5) % 36)) * u
        ay = sy + (4 if (tablet_frame % 4) < 2 else 8) * u
        painter.setBrush(QColor("#fde047"))
        painter.drawRect(QRectF(ax, ay, 6 * u, 6 * u))

        # Cloud paws gripping the tablet
        painter.setPen(QPen(outline, max(1.0, 1.3 * u)))
        painter.setBrush(cloud)
        painter.drawRoundedRect(QRectF(tx - 4 * u, ty + 11 * u, 10 * u, 11 * u), 5 * u, 5 * u)
        painter.drawRoundedRect(QRectF(tx + tw - 6 * u, ty + 11 * u, 10 * u, 11 * u), 5 * u, 5 * u)

    painter.restore()


class PetPreviewWidget(QWidget):
    """Lightweight static preview widget for the Settings dialog (0 FPS)."""

    def __init__(self, parent: QWidget | None = None) -> None:
        super().__init__(parent)
        self.avatar_mode: str = "cat"
        self.accent_color: str = "#c4b5fd"
        self.setFixedSize(72, 72)

    def set_avatar(self, mode: str, accent: str = "#c4b5fd") -> None:
        self.avatar_mode = mode
        self.accent_color = accent
        self.update()

    def paintEvent(self, _event) -> None:
        painter = QPainter(self)
        rect = QRectF(4, 4, self.width() - 8, self.height() - 8)
        if self.avatar_mode == "kumo":
            draw_vector_kumo(painter, rect, "idle", False, False, True, self.accent_color)
        elif self.avatar_mode != "custom":
            draw_pixel_pet(painter, rect, self.avatar_mode, "idle", False, True, 0, self.accent_color)
        painter.end()
