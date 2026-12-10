import QtQuick
import "../stages/pixelPets.js" as PixelPets

Canvas {
    id: canvas

    property string speciesId: "cat"
    // "idle" | "lifted" | "falling" | "happy" | "love" | "wink" | "cheeky" | "cool"
    // | "surprised" | "shy" | "grumpy" | "proud" | "curious" | "spin" | "excited"
    // | "sleepy" | "landed" | "dizzy" | "tickled" | "hot" | "low_battery" | "heavy" | "music"
    property string expression: "idle"
    property bool wearingHeadphones: false
    property bool isBlinking: false
    property bool facingRight: true
    property int walkStep: 0 // 0 or 1 subtle pixel paw toggle
    property color accentColor: "#c4b5fd"

    // GPU-accelerated horizontal mirror: flipping direction needs 0 CPU repaints and never flickers!
    transform: Scale {
        origin.x: canvas.width / 2
        origin.y: canvas.height / 2
        xScale: canvas.facingRight ? 1 : -1
        yScale: 1
    }

    // Strict Idle = 0 FPS: repaint ONLY when actual pixel data changes
    onSpeciesIdChanged: requestPaint()
    onExpressionChanged: requestPaint()
    onWearingHeadphonesChanged: requestPaint()
    onIsBlinkingChanged: requestPaint()
    onWalkStepChanged: requestPaint()
    onAccentColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        if (!ctx) return

        ctx.clearRect(0, 0, width, height)
        ctx.imageSmoothingEnabled = false

        const pet = PixelPets.getPetById(speciesId)
        if (!pet || !pet.grid) return

        // PURE 1:1 PIXEL ART — ONE SINGLE PIXEL SIZE (cell x cell) FOR BODY, FACE, AND ACCENTS!
        // Zero mixels, zero sub-pixels: 16x16 pet sits cleanly inside an 18x18 canvas at (+1, +2)
        // so above-head pixel accents (headphones, hearts, stars, ?, !, z) share the EXACT same pixel size.
        const gridW = 18
        const gridH = 18
        const padX = 1
        const padY = 2
        const cell = Math.max(2, Math.floor(Math.min(width / gridW, height / gridH)))
        const originX = Math.floor((width - gridW * cell) / 2)
        const originY = Math.floor((height - gridH * cell) / 2)

        function resolvePaletteColor(ch) {
            if (!ch || ch === ".") return ""
            let col = pet.palette[ch]
            if (!col) return ""
            if (col === "ACCENT") return accentColor.toString()
            return col
        }

        // Draw ONE uniform pixel in canonical right-facing 18x18 canvas coordinates
        // (horizontal flipping is handled via zero-cost GPU Scale transform)
        function drawCanvasPx(cx, cy, color) {
            if (!color || cx < 0 || cx >= gridW || cy < 0 || cy >= gridH) return
            ctx.fillStyle = color
            ctx.fillRect(originX + cx * cell, originY + cy * cell, cell, cell)
        }

        // Draw ONE uniform pixel in 16x16 sprite coordinates (maps directly to 1:1 canvas pixel!)
        function drawSpritePx(sx, sy, color) {
            drawCanvasPx(sx + padX, sy + padY, color)
        }

        function hexLuminance(hexCol) {
            const c = Qt.color(hexCol || "#1e1b2e")
            return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
        }

        function isDarkHex(hexCol) {
            return hexLuminance(hexCol) < 0.42
        }

        function hasContrast(hexA, hexB) {
            return Math.abs(hexLuminance(hexA) - hexLuminance(hexB)) >= 0.22
        }

        function cellCharAt(sx, sy) {
            if (sy < 0 || sy >= 16 || sx < 0 || sx >= 16) return "."
            return (pet.grid[sy] || "").charAt(sx) || "."
        }

        function cellColorAt(sx, sy) {
            const ch = cellCharAt(sx, sy)
            return ch === "." ? "" : resolvePaletteColor(ch)
        }

        // Only replace 'e' pixels that belong to the eye sockets (preserves e.g. Creeper's 'e' mouth!)
        const eyes = pet.eyes || []
        function isEyeSocketPixel(sx, sy) {
            for (let i = 0; i < eyes.length; i++) {
                if (Math.abs(sx - eyes[i][0]) <= 1 && Math.abs(sy - eyes[i][1]) <= 1) {
                    return true
                }
            }
            return false
        }

        // Detect true surrounding face color behind any eye pixel (preserves Panda patches, Soot white eyes, etc.)
        function eyeBgAt(sx, sy) {
            const offsets = [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1]]
            for (let k = 0; k < offsets.length; k++) {
                const nx = sx + offsets[k][0]
                const ny = sy + offsets[k][1]
                const ch = cellCharAt(nx, ny)
                if (ch && ch !== "." && ch !== "e" && ch !== "o") {
                    const c = resolvePaletteColor(ch)
                    if (c) return c
                }
            }
            return resolvePaletteColor("1") || "#f8fafc"
        }

        const expr = expression || "idle"
        const outlineCol = pet.palette["o"] || "#1e1b2e"
        const baseEyeCol = resolvePaletteColor("e") || outlineCol
        const accentHex = accentColor.toString()

        // Expressions that replace the sprite's original eye pixels completely (zero ghost eyes!)
        const replaceEyes = (expr !== "idle") || isBlinking

        // 1. Render base 16x16 body sprite (replacing eye-socket 'e' cells with face bg when expressing)
        for (let y = 0; y < 16; y++) {
            const rowStr = pet.grid[y] || ""
            for (let x = 0; x < 16; x++) {
                const ch = rowStr.charAt(x)
                if (!ch || ch === ".") continue
                let col = resolvePaletteColor(ch)
                if (!col) continue

                if (ch === "e" && replaceEyes && isEyeSocketPixel(x, y)) {
                    col = eyeBgAt(x, y)
                }

                let drawY = y
                if (walkStep === 1 && y >= 14 && x < 8) {
                    drawY = y - 1
                }
                drawSpritePx(x, drawY, col)
            }
        }

        function strokeForBg(bgHex) {
            if (isDarkHex(bgHex)) {
                return !isDarkHex(baseEyeCol) ? baseEyeCol : "#f8fafc"
            }
            return outlineCol
        }

        // Draw a crisp 2-px horizontal closed eyelid strictly inside the face (never leaves an eye missing!)
        function drawClosedEyelid(ex, ey, isLeft, sc) {
            drawSpritePx(ex, ey, sc)
            const outerX = isLeft ? (ex - 1) : (ex + 1)
            const innerX = isLeft ? (ex + 1) : (ex - 1)
            const outerCh = cellCharAt(outerX, ey)
            const innerCh = cellCharAt(innerX, ey)
            if (outerCh !== "." && outerCh !== "o" && outerCh !== "e") {
                drawSpritePx(outerX, ey, sc)
            } else if (innerCh !== "." && innerCh !== "o" && innerCh !== "e") {
                drawSpritePx(innerX, ey, sc)
            }
        }

        // Check whether (sx, sy) is a safe contrasting face pixel to draw an eye pixel on
        function canDrawAccentPx(sx, sy, drawCol) {
            const ch = cellCharAt(sx, sy)
            if (ch === "." || ch === "o") return false
            if (ch === "e") return true
            const existing = resolvePaletteColor(ch)
            return existing ? hasContrast(drawCol, existing) : false
        }

        // 2. Pure 1:1 Pixel-Art Facial Eyes (EXACT same cell*cell pixel size as body, high-contrast on ALL 44 pets!)
        for (let i = 0; i < eyes.length; i++) {
            const ex = eyes[i][0]
            const ey = eyes[i][1]
            const isLeft = (i === 0)
            const outerX = isLeft ? (ex - 1) : (ex + 1)
            const bg = eyeBgAt(ex, ey)
            const darkBg = isDarkHex(bg)
            const sc = strokeForBg(bg)

            if (isBlinking && (expr === "idle" || expr === "curious")) {
                // Blink: both eyes show crisp 2-px closed horizontal lines
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "idle") {
                // Keep native sprite eyes untouched
            } else if (expr === "sleepy" || expr === "low_battery") {
                // Drowsy closed horizontal eyelids
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "happy" || expr === "music") {
                // Crisp upturned 8-bit happy arch (^ ^); always visible even when ey-1 touches bangs/outline
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, sc) && canDrawAccentPx(outerX, ey, sc)) {
                    drawSpritePx(ex, ey - 1, sc)
                    drawSpritePx(outerX, ey, sc)
                } else {
                    drawClosedEyelid(ex, ey, isLeft, sc)
                }
            } else if (expr === "love") {
                // High-contrast rose-crimson pixel eyes (pops even on pink Kirby / Axolotl!)
                drawSpritePx(ex, ey, darkBg ? "#fb7185" : "#e11d48")
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, "#fb7185")) {
                    drawSpritePx(ex, ey - 1, "#fb7185")
                }
            } else if (expr === "wink") {
                // Left eye open, right eye closed wink line!
                if (isLeft) {
                    drawSpritePx(ex, ey, hasContrast(baseEyeCol, bg) ? baseEyeCol : sc)
                } else {
                    drawClosedEyelid(ex, ey, isLeft, sc)
                }
            } else if (expr === "cheeky") {
                // Left eye closed wink line, right eye open!
                if (isLeft) {
                    drawClosedEyelid(ex, ey, isLeft, sc)
                } else {
                    drawSpritePx(ex, ey, hasContrast(baseEyeCol, bg) ? baseEyeCol : sc)
                }
            } else if (expr === "shy" || expr === "tickled") {
                // Anchored squinted laughing/shy eyes (never disappears on Baymax bridge or collides on Kirby!)
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "spin" || expr === "excited") {
                // High-contrast golden star eyes (rich amber on white/yellow faces, bright gold on dark faces!)
                const starCol = darkBg ? "#fde047" : (hasContrast("#d97706", bg) ? "#d97706" : sc)
                drawSpritePx(ex, ey, starCol)
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, darkBg ? "#fef08a" : "#f59e0b")) {
                    drawSpritePx(ex, ey - 1, darkBg ? "#fef08a" : "#f59e0b")
                }
            } else if (expr === "surprised" || expr === "lifted" || expr === "falling") {
                // High-contrast wide shocked eyes on BOTH light and dark faces
                if (darkBg) {
                    drawSpritePx(ex, ey, "#ffffff")
                    if (ey > 0 && canDrawAccentPx(ex, ey - 1, "#e2e8f0")) {
                        drawSpritePx(ex, ey - 1, "#e2e8f0")
                    }
                } else {
                    drawSpritePx(ex, ey, sc)
                    if (ey > 0 && canDrawAccentPx(ex, ey - 1, sc)) {
                        drawSpritePx(ex, ey - 1, sc)
                    }
                }
            } else if (expr === "grumpy") {
                // Proper inward-slanted angry brows (\ /) + sharp eyes
                drawSpritePx(ex, ey, sc)
                if (ey > 0 && canDrawAccentPx(outerX, ey - 1, sc)) {
                    drawSpritePx(outerX, ey - 1, sc)
                }
            } else if (expr === "proud") {
                // Smug half-lidded cool eyes (clearly visible on every pet)
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "curious") {
                // Curious look: open eyes + raised left brow pixel
                drawSpritePx(ex, ey, hasContrast(baseEyeCol, bg) ? baseEyeCol : sc)
                if (isLeft && ey >= 2 && canDrawAccentPx(ex, ey - 2, sc)) {
                    drawSpritePx(ex, ey - 2, sc)
                }
            } else if (expr === "dizzy" || expr === "landed") {
                // Classic 8-bit dizzy mismatched eyes (guarded so left eye never vanishes into dark bangs!)
                const leftY = (isLeft && ey > 0 && canDrawAccentPx(ex, ey - 1, sc)) ? (ey - 1) : ey
                drawSpritePx(ex, leftY, sc)
                if (!isLeft && canDrawAccentPx(outerX, ey, sc)) {
                    drawSpritePx(outerX, ey, sc)
                }
            } else if (expr === "hot") {
                // Tired squinted eyes
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "heavy") {
                // Determined glowing eyes (high contrast on both light and dark faces)
                const glowCol = darkBg ? "#fde047" : (hasContrast("#d97706", bg) ? "#d97706" : sc)
                drawSpritePx(ex, ey, glowCol)
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, sc)) {
                    drawSpritePx(ex, ey - 1, sc)
                }
            }
        }

        // 3. Pure 1:1 Pixel-Art Mouth / Tongue / Deal-With-It Sunglasses
        if (eyes.length >= 2) {
            const leftX = Math.min(eyes[0][0], eyes[1][0])
            const rightX = Math.max(eyes[0][0], eyes[1][0])
            const midX = Math.floor((leftX + rightX) / 2)
            const eyeY = eyes[0][1]
            const mouthY = Math.min(14, eyeY + 1)

            if (expr === "cool") {
                // Iconic 1:1 pixel-art sunglasses across both eyes with 1-px white lens glints (visible on dark faces too!)
                const frameCol = isDarkHex(eyeBgAt(leftX, eyeY)) ? "#334155" : "#0f172a"
                for (let x = Math.max(1, leftX - 1); x <= Math.min(14, rightX + 1); x++) {
                    drawSpritePx(x, eyeY, frameCol)
                }
                drawSpritePx(leftX, eyeY, "#e2e8f0")
                drawSpritePx(rightX, eyeY, "#e2e8f0")
            } else if (expr === "cheeky") {
                // Cute 1-px pink tongue sticking out below mouth!
                drawSpritePx(midX, Math.min(14, mouthY + 1), "#fb7185")
            } else if (expr === "surprised" || expr === "lifted" || expr === "falling") {
                // 1-px shocked "o" mouth
                drawSpritePx(midX, mouthY, outlineCol)
            } else if (expr === "tickled" || expr === "excited") {
                // Happy open pink laugh mouth
                drawSpritePx(midX, mouthY, "#fb7185")
                if (midX + 1 < rightX) {
                    drawSpritePx(midX + 1, mouthY, "#fb7185")
                }
            }
        }

        // 4. Pure 1:1 Pixel-Art Blush Cheeks
        if (expr === "shy" || expr === "love" || expr === "happy" || expr === "wink"
            || expr === "cheeky" || expr === "hot" || expr === "tickled") {
            const blush = pet.blush || []
            const intense = (expr === "shy" || expr === "love" || expr === "hot" || expr === "tickled")
            const blushCol = intense ? "#fb7185" : "#fda4af"
            for (let i = 0; i < blush.length; i++) {
                drawSpritePx(blush[i][0], blush[i][1], blushCol)
            }
        }

        // 5. Pure 1:1 Pixel-Art Above-Head / Side Emotion Sprites (EXACT same cell*cell pixels!)
        if (expr === "hot") {
            // 2-pixel sweat drop
            drawCanvasPx(15, 4, "#bae6fd")
            drawCanvasPx(15, 5, "#38bdf8")
        } else if (expr === "grumpy") {
            // Classic 1:1 pixel red anger mark in top-right corner
            drawCanvasPx(14, 1, "#ef4444")
            drawCanvasPx(16, 1, "#ef4444")
            drawCanvasPx(15, 2, "#fca5a5")
            drawCanvasPx(14, 3, "#ef4444")
            drawCanvasPx(16, 3, "#ef4444")
        } else if (expr === "love") {
            // Classic 1:1 pixel heart floating top-right
            drawCanvasPx(14, 1, "#f43f5e")
            drawCanvasPx(16, 1, "#f43f5e")
            drawCanvasPx(14, 2, "#f43f5e")
            drawCanvasPx(15, 2, "#fb7185")
            drawCanvasPx(16, 2, "#f43f5e")
            drawCanvasPx(15, 3, "#f43f5e")
        } else if (expr === "spin" || expr === "excited" || expr === "proud" || expr === "wink") {
            // Crisp 1:1 pixel yellow sparkle
            drawCanvasPx(15, 1, "#fde047")
            drawCanvasPx(14, 2, "#fde047")
            drawCanvasPx(15, 2, "#ffffff")
            drawCanvasPx(16, 2, "#fde047")
            drawCanvasPx(15, 3, "#fde047")
            if (expr === "spin" || expr === "excited") {
                drawCanvasPx(2, 2, "#fde047")
                drawCanvasPx(1, 3, "#fde047")
                drawCanvasPx(2, 3, "#ffffff")
                drawCanvasPx(3, 3, "#fde047")
                drawCanvasPx(2, 4, "#fde047")
            }
        } else if (expr === "dizzy" || expr === "landed") {
            // 1:1 pixel stars orbiting above head
            drawCanvasPx(5, 1, "#fde047")
            drawCanvasPx(9, 0, accentHex)
            drawCanvasPx(13, 1, "#fde047")
        } else if (expr === "curious") {
            // Crisp 1:1 pixel "?" above right
            drawCanvasPx(14, 0, accentHex)
            drawCanvasPx(15, 0, accentHex)
            drawCanvasPx(16, 1, accentHex)
            drawCanvasPx(15, 2, accentHex)
            drawCanvasPx(15, 4, accentHex)
        } else if (expr === "surprised") {
            // Crisp 1:1 pixel "!" above right
            drawCanvasPx(15, 0, "#fde047")
            drawCanvasPx(15, 1, "#fde047")
            drawCanvasPx(15, 2, "#fde047")
            drawCanvasPx(15, 4, "#fde047")
        } else if (expr === "heavy") {
            // Crisp 1:1 pixel lightning bolt
            drawCanvasPx(16, 0, "#fde047")
            drawCanvasPx(15, 1, "#fde047")
            drawCanvasPx(14, 2, "#fde047")
            drawCanvasPx(15, 2, "#fde047")
            drawCanvasPx(16, 2, "#fde047")
            drawCanvasPx(15, 3, "#f59e0b")
            drawCanvasPx(14, 4, "#f59e0b")
        } else if (expr === "sleepy" || expr === "low_battery") {
            // Crisp 1:1 pixel "z"
            drawCanvasPx(14, 1, accentHex)
            drawCanvasPx(15, 1, accentHex)
            drawCanvasPx(16, 1, accentHex)
            drawCanvasPx(15, 2, accentHex)
            drawCanvasPx(14, 3, accentHex)
            drawCanvasPx(15, 3, accentHex)
            drawCanvasPx(16, 3, accentHex)
        }

        // 6. Pure 1:1 Pixel-Art Headphones whenever music is playing (persists across ALL expressions!)
        if (wearingHeadphones || expr === "music") {
            for (let hx = 5; hx <= 12; hx++) {
                drawCanvasPx(hx, 3, accentHex)
            }
            drawCanvasPx(4, 4, accentHex)
            drawCanvasPx(13, 4, accentHex)
            for (let hy = 5; hy <= 9; hy++) {
                drawCanvasPx(3, hy, accentHex)
                drawCanvasPx(14, hy, accentHex)
            }
        }
    }
}
