import QtQuick
import "../stages/pixelPets.js" as PixelPets

Canvas {
    id: canvas

    property string speciesId: "cat"
    // "idle" | "lifted" | "falling" | "happy" | "love" | "wink" | "cheeky" | "cool"
    // | "surprised" | "shy" | "grumpy" | "proud" | "curious" | "spin" | "excited"
    // | "sleepy" | "landed" | "dizzy" | "tickled" | "hot" | "low_battery" | "heavy" | "music" | "watching"
    property string expression: "idle"
    property bool wearingHeadphones: false
    property bool isBlinking: false
    property bool facingRight: true
    property int walkStep: 0 // 0 or 1 subtle pixel paw toggle
    property bool isDancing: false
    property int danceMove: 0 // 0: side-step, 1: rhythm-hop, 2: disco-wave, 3: double-hop
    property int danceBeat: 0 // 0..3 discrete 8-bit beat step
    property int tabletFrame: 0 // animated pixel-art tablet video frame (only ticks while watching)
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
    onFacingRightChanged: if (expression === "sleepy" || expression === "low_battery") requestPaint()
    onWalkStepChanged: requestPaint()
    onIsDancingChanged: requestPaint()
    onDanceMoveChanged: requestPaint()
    onDanceBeatChanged: requestPaint()
    onTabletFrameChanged: if (expression === "watching") requestPaint()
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
        const primaryCol = resolvePaletteColor("1") || "#f8fafc"

        const watchingActive = (expr === "watching")
        const dancingActive = isDancing && (expr === "music")

        // Compute pure integer 1:1 pixel offsets for dance steps or sitting posture
        let bodyShiftX = 0
        let bodyShiftY = 0
        let upperBounceY = 0
        let leftPawLift = 0
        let rightPawLift = 0
        let sitShiftY = 0

        if (watchingActive) {
            let maxEyeY = 8
            for (let i = 0; i < eyes.length; i++) {
                if (eyes[i][1] > maxEyeY) maxEyeY = eyes[i][1]
            }
            // Sit visibly lower while guaranteeing eyes ALWAYS stay clearly above the tablet top rim (cy = 12)
            sitShiftY = (maxEyeY >= 10) ? -2 : ((maxEyeY >= 9) ? 0 : 1)
        } else if (dancingActive) {
            const mv = danceMove % 4
            const bt = danceBeat % 4
            if (mv === 0) {
                // Move 0: Side-Step Shuffle (step left -> groove bounce -> step right -> groove bounce)
                if (bt === 0) { bodyShiftX = -1; leftPawLift = 1 }
                else if (bt === 1) { upperBounceY = 1 }
                else if (bt === 2) { bodyShiftX = 1; rightPawLift = 1 }
                else { upperBounceY = 1 }
            } else if (mv === 1) {
                // Move 1: Rhythm Hop & Alternating Kick (paired with rhythmic facingRight turns in PetStage)
                if (bt === 0) { bodyShiftY = -1; leftPawLift = 1 }
                else if (bt === 1) { upperBounceY = 1 }
                else if (bt === 2) { bodyShiftY = -1; rightPawLift = 1 }
                else { upperBounceY = 1 }
            } else if (mv === 2) {
                // Move 2: Disco Paw Wave & Side-Sway Groove
                if (bt === 0) { bodyShiftX = 1; upperBounceY = 1 }
                else if (bt === 1) { bodyShiftX = 0; leftPawLift = 1 }
                else if (bt === 2) { bodyShiftX = -1; upperBounceY = 1 }
                else { bodyShiftY = -1 }
            } else {
                // Move 3: Happy Double-Hop (crouch -> 2px pixel jump -> crouch -> 2px pixel jump)
                if (bt === 0 || bt === 2) { upperBounceY = 1 }
                else { bodyShiftY = -2; leftPawLift = 1; rightPawLift = 1 }
            }
        }

        // Helper for sprite-local (sx, sy) with current posture/dance integer pixel offset
        function spriteOffsetY(sy) {
            if (watchingActive) {
                // Keep bottom rows anchored to the ground so the pet looks seated
                return (sy >= 14) ? 0 : sitShiftY
            }
            if (dancingActive) {
                if (sy <= 11) return bodyShiftY + upperBounceY
                return bodyShiftY
            }
            return 0
        }

        function drawPosePx(sx, sy, color) {
            drawSpritePx(sx + bodyShiftX, sy + spriteOffsetY(sy), color)
        }

        // Expressions that replace the sprite's original eye pixels completely (zero ghost eyes!)
        const replaceEyes = (expr !== "idle" && !watchingActive) || isBlinking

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

                let drawY = y + spriteOffsetY(y)
                if (dancingActive) {
                    if (leftPawLift > 0 && y >= 14 && x < 8) {
                        drawY -= leftPawLift
                    } else if (rightPawLift > 0 && y >= 14 && x >= 8) {
                        drawY -= rightPawLift
                    }
                } else if (!watchingActive && walkStep === 1 && y >= 14 && x < 8) {
                    drawY = y - 1
                }
                drawSpritePx(x + bodyShiftX, drawY, col)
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
            drawPosePx(ex, ey, sc)
            const outerX = isLeft ? (ex - 1) : (ex + 1)
            const innerX = isLeft ? (ex + 1) : (ex - 1)
            const outerCh = cellCharAt(outerX, ey)
            const innerCh = cellCharAt(innerX, ey)
            if (outerCh !== "." && outerCh !== "o" && outerCh !== "e") {
                drawPosePx(outerX, ey, sc)
            } else if (innerCh !== "." && innerCh !== "o" && innerCh !== "e") {
                drawPosePx(innerX, ey, sc)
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

            if (isBlinking && (expr === "idle" || expr === "curious" || watchingActive)) {
                // Blink: both eyes show crisp 2-px closed horizontal lines
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "idle" || watchingActive) {
                // Keep native sprite eyes untouched (focused watching gaze when seated with tablet)
            } else if (expr === "sleepy" || expr === "low_battery") {
                // Drowsy closed horizontal eyelids
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "happy" || expr === "music") {
                // Crisp upturned 8-bit happy arch (^ ^); always visible even when ey-1 touches bangs/outline
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, sc) && canDrawAccentPx(outerX, ey, sc)) {
                    drawPosePx(ex, ey - 1, sc)
                    drawPosePx(outerX, ey, sc)
                } else {
                    drawClosedEyelid(ex, ey, isLeft, sc)
                }
            } else if (expr === "love") {
                // High-contrast rose-crimson pixel eyes (pops even on pink Kirby / Axolotl!)
                drawPosePx(ex, ey, darkBg ? "#fb7185" : "#e11d48")
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, "#fb7185")) {
                    drawPosePx(ex, ey - 1, "#fb7185")
                }
            } else if (expr === "wink") {
                // Left eye open, right eye closed wink line!
                if (isLeft) {
                    drawPosePx(ex, ey, hasContrast(baseEyeCol, bg) ? baseEyeCol : sc)
                } else {
                    drawClosedEyelid(ex, ey, isLeft, sc)
                }
            } else if (expr === "cheeky") {
                // Left eye closed wink line, right eye open!
                if (isLeft) {
                    drawClosedEyelid(ex, ey, isLeft, sc)
                } else {
                    drawPosePx(ex, ey, hasContrast(baseEyeCol, bg) ? baseEyeCol : sc)
                }
            } else if (expr === "shy" || expr === "tickled") {
                // Anchored squinted laughing/shy eyes (never disappears on Baymax bridge or collides on Kirby!)
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "spin" || expr === "excited") {
                // High-contrast golden star eyes (rich amber on white/yellow faces, bright gold on dark faces!)
                const starCol = darkBg ? "#fde047" : (hasContrast("#d97706", bg) ? "#d97706" : sc)
                drawPosePx(ex, ey, starCol)
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, darkBg ? "#fef08a" : "#f59e0b")) {
                    drawPosePx(ex, ey - 1, darkBg ? "#fef08a" : "#f59e0b")
                }
            } else if (expr === "surprised" || expr === "lifted" || expr === "falling") {
                // High-contrast wide shocked eyes on BOTH light and dark faces
                if (darkBg) {
                    drawPosePx(ex, ey, "#ffffff")
                    if (ey > 0 && canDrawAccentPx(ex, ey - 1, "#e2e8f0")) {
                        drawPosePx(ex, ey - 1, "#e2e8f0")
                    }
                } else {
                    drawPosePx(ex, ey, sc)
                    if (ey > 0 && canDrawAccentPx(ex, ey - 1, sc)) {
                        drawPosePx(ex, ey - 1, sc)
                    }
                }
            } else if (expr === "grumpy") {
                // Proper inward-slanted angry brows (\ /) + sharp eyes
                drawPosePx(ex, ey, sc)
                if (ey > 0 && canDrawAccentPx(outerX, ey - 1, sc)) {
                    drawPosePx(outerX, ey - 1, sc)
                }
            } else if (expr === "proud") {
                // Smug half-lidded cool eyes (clearly visible on every pet)
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "curious") {
                // Curious look: open eyes + raised left brow pixel
                drawPosePx(ex, ey, hasContrast(baseEyeCol, bg) ? baseEyeCol : sc)
                if (isLeft && ey >= 2 && canDrawAccentPx(ex, ey - 2, sc)) {
                    drawPosePx(ex, ey - 2, sc)
                }
            } else if (expr === "dizzy" || expr === "landed") {
                // Classic 8-bit dizzy mismatched eyes (guarded so left eye never vanishes into dark bangs!)
                const leftY = (isLeft && ey > 0 && canDrawAccentPx(ex, ey - 1, sc)) ? (ey - 1) : ey
                drawPosePx(ex, leftY, sc)
                if (!isLeft && canDrawAccentPx(outerX, ey, sc)) {
                    drawPosePx(outerX, ey, sc)
                }
            } else if (expr === "hot") {
                // Tired squinted eyes
                drawClosedEyelid(ex, ey, isLeft, sc)
            } else if (expr === "heavy") {
                // Determined glowing eyes (high contrast on both light and dark faces)
                const glowCol = darkBg ? "#fde047" : (hasContrast("#d97706", bg) ? "#d97706" : sc)
                drawPosePx(ex, ey, glowCol)
                if (ey > 0 && canDrawAccentPx(ex, ey - 1, sc)) {
                    drawPosePx(ex, ey - 1, sc)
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
                    drawPosePx(x, eyeY, frameCol)
                }
                drawPosePx(leftX, eyeY, "#e2e8f0")
                drawPosePx(rightX, eyeY, "#e2e8f0")
            } else if (expr === "cheeky") {
                // Cute 1-px pink tongue sticking out below mouth!
                drawPosePx(midX, Math.min(14, mouthY + 1), "#fb7185")
            } else if (expr === "surprised" || expr === "lifted" || expr === "falling") {
                // 1-px shocked "o" mouth
                drawPosePx(midX, mouthY, outlineCol)
            } else if (expr === "tickled" || expr === "excited") {
                // Happy open pink laugh mouth
                drawPosePx(midX, mouthY, "#fb7185")
                if (midX + 1 < rightX) {
                    drawPosePx(midX + 1, mouthY, "#fb7185")
                }
            } else if (dancingActive && (danceBeat === 1 || danceBeat === 3)) {
                // Subtle upbeat singing/happy mouth pulse on off-beats while dancing
                drawPosePx(midX, mouthY, "#fb7185")
            }
        }

        // 4. Pure 1:1 Pixel-Art Blush Cheeks
        if (expr === "shy" || expr === "love" || expr === "happy" || expr === "wink"
            || expr === "cheeky" || expr === "hot" || expr === "tickled" || dancingActive) {
            const blush = pet.blush || []
            const intense = (expr === "shy" || expr === "love" || expr === "hot" || expr === "tickled")
            const blushCol = intense ? "#fb7185" : "#fda4af"
            for (let i = 0; i < blush.length; i++) {
                drawPosePx(blush[i][0], blush[i][1], blushCol)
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
            // Crisp 4x4 1:1 pixel "Z" with diagonal (mirror-compensated so it always reads forward!)
            const zTopDiagX = facingRight ? 16 : 15
            const zBotDiagX = facingRight ? 15 : 16
            drawCanvasPx(14, 0, accentHex)
            drawCanvasPx(15, 0, accentHex)
            drawCanvasPx(16, 0, accentHex)
            drawCanvasPx(17, 0, accentHex)
            drawCanvasPx(zTopDiagX, 1, accentHex)
            drawCanvasPx(zBotDiagX, 2, accentHex)
            drawCanvasPx(14, 3, accentHex)
            drawCanvasPx(15, 3, accentHex)
            drawCanvasPx(16, 3, accentHex)
            drawCanvasPx(17, 3, accentHex)
        }

        // 5B. Pure 1:1 Pixel-Art Dance Accents (raised paws, beat sparkles, hop lines!)
        if (dancingActive) {
            const mv = danceMove % 4
            const bt = danceBeat % 4

            if (mv === 2) {
                // Move 2: Disco raised pixel paws waving in the air!
                if (bt === 0 || bt === 3) {
                    drawCanvasPx(16, 10, outlineCol)
                    drawCanvasPx(15, 11, primaryCol)
                    drawCanvasPx(16, 11, primaryCol)
                }
                if (bt === 2 || bt === 3) {
                    drawCanvasPx(1, 10, outlineCol)
                    drawCanvasPx(1, 11, primaryCol)
                    drawCanvasPx(2, 11, primaryCol)
                }
            }

            // Crisp beat-synced 1:1 pixel sparkles & jump-dust puffs
            if (mv === 3 && (bt === 1 || bt === 3)) {
                // Jump motion pips underneath lifted feet
                drawCanvasPx(5, 17, accentHex)
                drawCanvasPx(12, 17, accentHex)
                drawCanvasPx(2, 1, "#fde047")
                drawCanvasPx(15, 1, "#fde047")
            } else if (bt === 0) {
                drawCanvasPx(2, 2, accentHex)
                drawCanvasPx(1, 3, "#fde047")
            } else if (bt === 2) {
                drawCanvasPx(15, 2, accentHex)
                drawCanvasPx(16, 3, "#fde047")
            } else if (bt === 3) {
                drawCanvasPx(15, 1, "#fde047")
                drawCanvasPx(14, 2, "#fde047")
                drawCanvasPx(15, 2, "#ffffff")
                drawCanvasPx(16, 2, "#fde047")
                drawCanvasPx(15, 3, "#fde047")
            }
        }

        // 6. Pure 1:1 Pixel-Art Headphones whenever music is playing (persists across ALL expressions!)
        if (wearingHeadphones || expr === "music") {
            const hpShiftY = dancingActive ? (bodyShiftY + upperBounceY) : 0
            const hpPulse = dancingActive && (danceBeat === 1 || danceBeat === 3)
            const earCol = hpPulse ? Qt.lighter(accentColor, 1.28).toString() : accentHex

            for (let hx = 5; hx <= 12; hx++) {
                drawCanvasPx(hx + bodyShiftX, 3 + hpShiftY, accentHex)
            }
            drawCanvasPx(4 + bodyShiftX, 4 + hpShiftY, accentHex)
            drawCanvasPx(13 + bodyShiftX, 4 + hpShiftY, accentHex)
            for (let hy = 5; hy <= 9; hy++) {
                drawCanvasPx(3 + bodyShiftX, hy + hpShiftY, earCol)
                drawCanvasPx(14 + bodyShiftX, hy + hpShiftY, earCol)
            }
            if (hpPulse) {
                drawCanvasPx(3 + bodyShiftX, 7 + hpShiftY, "#ffffff")
                drawCanvasPx(14 + bodyShiftX, 7 + hpShiftY, "#ffffff")
            }
        }

        // 7. Pure 1:1 Pixel-Art Tablet & Animated 8-Bit Mini-Show while Watching Video!
        if (watchingActive) {
            const f = Math.abs(tabletFrame) % 36
            const showIdx = Math.floor(f / 12) // 0: Platformer, 1: Space Rocket, 2: Sunset Ocean
            const sf = f % 12

            // Outer tablet bezel (10x6 widescreen tablet at cx=4..13, cy=12..17)
            for (let tx = 4; tx <= 13; tx++) {
                drawCanvasPx(tx, 12, (tx >= 5 && tx <= 12) ? "#475569" : "#0f172a")
                drawCanvasPx(tx, 17, "#0f172a")
            }
            for (let ty = 13; ty <= 16; ty++) {
                drawCanvasPx(4, ty, "#1e293b")
                drawCanvasPx(13, ty, "#1e293b")
            }
            // Tiny glowing tablet indicator LED on right bezel
            drawCanvasPx(13, 13, (f % 4 < 2) ? "#38bdf8" : "#4ade80")

            // Helper to draw inside the 8x4 glowing pixel screen (sx=0..7, sy=0..3)
            function drawScreenPx(sx, sy, col) {
                if (sx < 0 || sx > 7 || sy < 0 || sy > 3) return
                drawCanvasPx(5 + sx, 13 + sy, col)
            }

            if (showIdx === 0) {
                // Show 0: 8-bit Pixel Platformer Runner!
                for (let sx = 0; sx < 8; sx++) {
                    drawScreenPx(sx, 0, "#0c4a6e")
                    drawScreenPx(sx, 1, "#0284c7")
                    drawScreenPx(sx, 2, "#0369a1")
                    drawScreenPx(sx, 3, ((sx + sf) % 2 === 0) ? "#22c55e" : "#16a34a")
                }
                // Drifting pixel cloud on row 0
                const cloudX = (7 - Math.floor(sf / 2)) % 8
                drawScreenPx(cloudX, 0, "#e0f2fe")
                drawScreenPx((cloudX + 1) % 8, 0, "#bae6fd")

                // Scrolling red obstacle on row 2
                const obsX = 7 - (sf % 8)
                drawScreenPx(obsX, 2, "#f43f5e")

                // Yellow pixel hero at x=2 jumping over obstacle!
                const heroY = (obsX >= 1 && obsX <= 3) ? 1 : 2
                drawScreenPx(2, heroY, "#fde047")
                if (heroY === 1) {
                    drawScreenPx(1, 1, "#fef08a")
                }
            } else if (showIdx === 1) {
                // Show 1: 8-bit Pixel Space Rocket & Starfield!
                for (let sx = 0; sx < 8; sx++) {
                    for (let sy = 0; sy < 4; sy++) {
                        drawScreenPx(sx, sy, (sy === 0 || sy === 3) ? "#0f172a" : "#1e1b4b")
                    }
                }
                // Scrolling twinkling stars
                drawScreenPx((7 - (sf % 8)), 0, "#e2e8f0")
                drawScreenPx((10 - sf) % 8, 3, "#38bdf8")
                drawScreenPx((13 - sf) % 8, 1, "#cbd5e1")

                // Bobbing mini pixel rocket on left + laser bolt!
                const rocketY = (sf % 4 < 2) ? 1 : 2
                drawScreenPx(0, rocketY, (sf % 2 === 0) ? "#f97316" : "#fde047")
                drawScreenPx(1, rocketY, "#f8fafc")
                drawScreenPx(2, rocketY, "#38bdf8")
                const laserX = 3 + (sf % 5)
                drawScreenPx(laserX, rocketY, (sf % 2 === 0) ? "#f472b6" : "#38bdf8")
            } else {
                // Show 2: Retro Pixel Sunset Ocean!
                for (let sx = 0; sx < 8; sx++) {
                    drawScreenPx(sx, 0, "#f43f5e")
                    drawScreenPx(sx, 1, "#fb923c")
                    drawScreenPx(sx, 2, ((sx + sf) % 3 === 0) ? "#38bdf8" : "#0284c7")
                    drawScreenPx(sx, 3, ((sx + sf + 1) % 3 === 0) ? "#7dd3fc" : "#0369a1")
                }
                // Glowing golden pixel sun & shimmering ocean reflection
                const sunX = 5
                drawScreenPx(sunX, 0, "#fde047")
                drawScreenPx(sunX + 1, 0, "#fde047")
                drawScreenPx(sunX, 1, "#fef08a")
                drawScreenPx(sunX + 1, 1, "#fef08a")
                drawScreenPx((sf % 2 === 0) ? sunX : (sunX + 1), 2, "#fef08a")
                drawScreenPx((sf % 2 === 0) ? (sunX + 1) : sunX, 3, "#fde047")
                // Tiny silhouette pixel bird/boat drifting left
                drawScreenPx(sf % 5, 1, "#1e1b2e")
            }

            // Two character-colored 1:1 pixel paws gripping left & right sides of the tablet!
            drawCanvasPx(3, 14, outlineCol)
            drawCanvasPx(3, 15, outlineCol)
            drawCanvasPx(4, 14, primaryCol)
            drawCanvasPx(4, 15, primaryCol)

            drawCanvasPx(14, 14, outlineCol)
            drawCanvasPx(14, 15, outlineCol)
            drawCanvasPx(13, 14, primaryCol)
            drawCanvasPx(13, 15, primaryCol)
        }
    }
}
