import QtQuick
import "../components"

Item {
    id: root

    property string petName: "Kumo"
    // "kumo" | any pixel-art id from pixelPets.js ("cat", "dog", "fox", ...) | "custom"
    property string avatarMode: "kumo"
    property string customImagePath: ""
    property int petSize: 88
    property bool autoWander: true
    property bool reactToHealth: true
    property bool reactToMusic: true
    property bool showBubbles: true

    // Free-roam screen mode: petX/petY live in full-screen coordinates while visualX/visualY position inside the floating window
    property bool freeMode: false
    property bool renderFloatingEffects: !freeMode
    property bool surfaceIsFullScreen: false
    property real floorMargin: 6
    property real worldWidth: width
    property real worldHeight: height
    property real windowOriginX: 0
    property real windowOriginY: 0

    // Live signals from HealthEngine & MusicBridge
    property string healthMood: "calm" // "calm" | "charging" | "heavy" | "hot" | "low_battery"
    property int healthTempC: -1
    property bool musicPlaying: false
    property bool videoPlaying: false

    property string uiFontFamily: ""
    property color textColor: "#f8fafc"
    property color accentColor: "#c4b5fd"

    // Physics & animation state
    property real petX: 0
    property real petY: 0
    property real vx: 0
    property real vy: 0
    property bool initializedPos: false
    property bool isGrabbed: false
    property bool isLifted: false
    property bool isAirborne: false
    property bool isThrown: false
    property bool landedBubbleShown: false
    property bool facingRight: true
    property bool isBlinking: false
    property real liftTilt: 0
    Behavior on liftTilt {
        NumberAnimation {
            duration: 85
            easing.type: Easing.OutQuad
        }
    }
    property real squashX: 1.0
    property real squashY: 1.0
    property real spinAngle: 0
    property real spinScale: 1.0
    property real grooveOffsetY: 0
    property real danceTilt: 0
    Behavior on danceTilt {
        NumberAnimation {
            duration: 110
            easing.type: Easing.OutQuad
        }
    }
    property int danceMove: 0
    property int danceBeat: 0
    property int danceCycleCount: 0
    property bool danceBurstActive: false
    property int tabletFrame: 0
    property real walkBobY: 0
    property real dropPeakY: 0
    property int walkStep: 0

    // Reaction & bubble state
    property string reactionState: "none" // "none" | "happy" | "love" | "wink" | "cheeky" | "cool" | "surprised" | "shy" | "grumpy" | "proud" | "curious" | "spin" | "excited" | "sleepy" | "landed" | "dizzy" | "tickled"
    property string bubbleText: ""
    property int lastReactionIndex: -1
    property int lastIdleActionIndex: -1
    property int rapidPokeCount: 0
    property double lastPokeMs: 0
    property int lookStepsRemaining: 0

    // Auto-fit pet size if desktop widget box is compact so pet is ALWAYS visible
    readonly property real effectivePetSize: freeMode
        ? Math.max(48, Math.min(180, petSize))
        : (height > 0 ? Math.max(44, Math.min(petSize, height - 10)) : petSize)
    readonly property bool isPixelAvatar: avatarMode !== "kumo" && avatarMode !== "custom"

    readonly property real stageWidth: freeMode ? Math.max(effectivePetSize + 40, worldWidth) : width
    readonly property real stageHeight: freeMode ? Math.max(effectivePetSize + 40, worldHeight) : height
    readonly property real floorY: Math.max(0, stageHeight - effectivePetSize - floorMargin)
    readonly property real maxX: Math.max(0, stageWidth - effectivePetSize)
    readonly property real altitude: Math.max(0, floorY - petY)

    // Visual position inside this Item (integer-snapped against windowOrigin in freeMode to prevent 1-px Wayland jitter)
    readonly property real visualPetX: freeMode ? (Math.round(petX) - windowOriginX) : petX
    readonly property real visualPetY: freeMode ? (Math.round(petY) - windowOriginY) : petY

    readonly property bool wearingHeadphones: reactToMusic && musicPlaying
    readonly property bool showMusicNotes: reactToMusic && musicPlaying && !isLifted
    readonly property bool musicModeActive: reactToMusic && musicPlaying
    readonly property bool videoActivityLock: reactToMusic && videoPlaying && !musicPlaying
    // While music plays with autoWander enabled, combine brief dance bursts with roaming & random expressions!
    readonly property bool isDancing: showMusicNotes && (danceBurstActive || !autoWander) && !isGrabbed && !isAirborne && !wanderMoveAnim.running && reactionState === "none"
    readonly property bool isGrooving: isDancing
    readonly property bool isWatchingVideo: videoActivityLock && !isGrabbed && !isLifted && !isAirborne && !wanderMoveAnim.running && reactionState === "none"
    // Render speech bubble directly inside PetStage in embedded mode OR while freeMode covers the full screen
    // (gives 0ms instant "¡plop!" on landing impact with zero shrinkDelayTimer lag!)
    readonly property bool showInlineBubble: renderFloatingEffects || (freeMode && surfaceIsFullScreen)

    readonly property string effectiveExpression: {
        if (isLifted) return "lifted"
        if (reactionState === "landed") return "landed"
        if (isThrown && isAirborne) return "falling"
        if (reactionState !== "none") return reactionState
        if (isAirborne) return "excited"
        if (reactToHealth) {
            if (healthMood === "hot") return "hot"
            if (healthMood === "low_battery") return "low_battery"
            if (healthMood === "heavy") return "heavy"
        }
        if (isDancing) return "music"
        if (isWatchingVideo) return "watching"
        return "idle"
    }

    function startDanceBurst(durationMs) {
        if (!musicModeActive || isGrabbed || isLifted || isAirborne || reactionState !== "none") return
        if (reactToHealth && (healthMood === "hot" || healthMood === "low_battery")) return
        danceBurstActive = true
        if (wanderMoveAnim.running) {
            wanderMoveAnim.stop()
        }
        danceMove = (danceMove + 1 + Math.floor(Math.random() * 3)) % 4
        danceBeat = 0
        danceCycleCount = 0
        danceBurstTimer.interval = durationMs || (9500 + Math.floor(Math.random() * 6000))
        danceBurstTimer.restart()
    }

    onMusicModeActiveChanged: {
        if (musicModeActive) {
            if (!isGrabbed && !isLifted && !isAirborne && reactionState === "none") {
                startDanceBurst(10500)
            }
        } else {
            danceBurstActive = false
            danceBurstTimer.stop()
        }
    }

    onVideoActivityLockChanged: {
        if (videoActivityLock) {
            danceBurstActive = false
            danceBurstTimer.stop()
            if (wanderMoveAnim.running) {
                wanderMoveAnim.stop()
            }
        }
    }

    function toFileUrl(rawPath) {
        const s = (rawPath || "").trim()
        if (!s) return ""
        if (s.startsWith("file://") || s.startsWith("http://") || s.startsWith("https://")) {
            return s
        }
        return "file://" + s
    }

    function ensureBounds() {
        if (stageWidth <= 0 || stageHeight <= 0) return
        if (!initializedPos) {
            petX = Math.round(maxX * 0.5)
            petY = floorY
            initializedPos = true
            return
        }
        petX = Math.max(0, Math.min(maxX, petX))
        if (!isLifted && !isAirborne) {
            petY = floorY
        } else {
            petY = Math.max(0, Math.min(floorY, petY))
        }
    }

    function showBubble(msg, durationMs) {
        if (!showBubbles || !msg) return
        const clean = String(msg).trim()
        // Only show speech bubbles for real words/onomatopoeias (e.g. "hmph", "¡plop!", "¡ey!"), never bare symbols/kaomojis
        if (!/[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]{2,}/.test(clean)) return
        bubbleText = clean
        bubbleHideTimer.interval = durationMs || 2200
        bubbleHideTimer.restart()
    }

    function triggerSquash(sx, sy) {
        squashAnim.stop()
        if (freeMode && !surfaceIsFullScreen) {
            squashX = Math.max(0.94, Math.min(1.06, sx))
            squashY = Math.max(0.94, Math.min(1.04, sy))
        } else {
            squashX = sx
            squashY = sy
        }
        squashAnim.restart()
    }

    function triggerPokeReaction() {
        const now = Date.now()
        if (now - lastPokeMs < 1100) {
            rapidPokeCount += 1
        } else {
            rapidPokeCount = 1
        }
        lastPokeMs = now

        // Easter egg for rapid pokes
        if (rapidPokeCount >= 4) {
            rapidPokeCount = 0
            reactionState = "tickled"
            showBubble("¡jajaja!", 2300)
            triggerSquash(1.18, 0.84)
            vy = -265
            vx = freeMode ? 0 : (Math.random() - 0.5) * 140
            dropPeakY = petY
            isAirborne = true
            reactionResetTimer.interval = 2100
            reactionResetTimer.restart()
            return
        }

        const reactions = [
            { id: "happy", bubble: "", hopVy: -240, spin: false },
            { id: "love", bubble: "", hopVy: -250, spin: false },
            { id: "wink", bubble: "", hopVy: -180, spin: false },
            { id: "cheeky", bubble: "", hopVy: -210, spin: false },
            { id: "cool", bubble: "", hopVy: -150, spin: false },
            { id: "surprised", bubble: "", hopVy: -310, spin: false },
            { id: "shy", bubble: "", hopVy: -150, spin: false },
            { id: "grumpy", bubble: "¡ey!", hopVy: -170, spin: false },
            { id: "proud", bubble: "", hopVy: -140, spin: false },
            { id: "spin", bubble: "", hopVy: -320, spin: true },
            { id: "dizzy", bubble: "", hopVy: -190, spin: true },
            { id: "sleepy", bubble: "zzz", hopVy: 0, spin: false }
        ]

        let idx = Math.floor(Math.random() * reactions.length)
        if (idx === lastReactionIndex) {
            idx = (idx + 1) % reactions.length
        }
        lastReactionIndex = idx
        const chosen = reactions[idx]

        reactionState = chosen.id
        if (chosen.bubble) {
            showBubble(chosen.bubble, 2000)
        }

        if (chosen.hopVy < 0 && !isAirborne) {
            if (!chosen.spin) {
                triggerSquash(0.86, 1.16)
            }
            vy = freeMode ? Math.max(-275, chosen.hopVy) : chosen.hopVy
            vx = freeMode ? 0 : (Math.random() - 0.5) * 90
            dropPeakY = petY
            isAirborne = true
        } else if (!chosen.spin) {
            triggerSquash(1.14, 0.88)
        }

        if (chosen.spin) {
            spinAnim.restart()
        }

        reactionResetTimer.interval = 1900
        reactionResetTimer.restart()
    }

    function triggerSpontaneousAction(fromArrival) {
        if (isGrabbed || isLifted || isAirborne || reactionState !== "none") return
        // Do not override urgent laptop-health warnings with random chatter
        if (reactToHealth && (healthMood === "hot" || healthMood === "low_battery")) return

        const actions = [
            { id: "curious", bubble: "", duration: 2400, type: "look" },
            { id: "happy", bubble: "", duration: 2200, type: "bounce" },
            { id: "wink", bubble: "", duration: 2300, type: "wiggle" },
            { id: "love", bubble: "", duration: 2400, type: "bounce" },
            { id: "proud", bubble: "", duration: 2500, type: "stretch" },
            { id: "sleepy", bubble: "zzz", duration: 3000, type: "cozy" },
            { id: "cheeky", bubble: "", duration: 2300, type: "wiggle" },
            { id: "cool", bubble: "", duration: 2800, type: "stretch" },
            { id: "shy", bubble: "", duration: 2100, type: "cozy" },
            { id: "excited", bubble: "", duration: 2100, type: "minihop" },
            { id: "spin", bubble: "", duration: 2000, type: "spin" },
            { id: "grumpy", bubble: "hmph", duration: 2100, type: "wiggle" },
            { id: "surprised", bubble: "", duration: 1800, type: "minihop" }
        ]

        // On stroll arrival, cycle through the richer calm/expressive poses (first 8)
        const poolSize = fromArrival ? 8 : actions.length
        let idx = Math.floor(Math.random() * poolSize)
        if (idx === lastIdleActionIndex) {
            idx = (idx + 1) % poolSize
        }
        lastIdleActionIndex = idx
        const act = actions[idx]

        reactionState = act.id
        if (act.bubble) {
            showBubble(act.bubble, act.duration)
        }

        if (act.type === "look") {
            lookStepsRemaining = 2
            facingRight = !facingRight
            triggerSquash(1.06, 0.95)
            lookAroundTimer.restart()
        } else if (act.type === "bounce") {
            triggerSquash(1.14, 0.87)
        } else if (act.type === "cozy") {
            triggerSquash(1.15, 0.86)
        } else if (act.type === "wiggle") {
            triggerSquash(0.92, 1.09)
        } else if (act.type === "stretch") {
            triggerSquash(0.86, 1.17)
        } else if (act.type === "spin") {
            spinAnim.restart()
            if (!isAirborne) {
                vy = -245
                vx = 0
                dropPeakY = petY
                isAirborne = true
            }
        } else if (act.type === "minihop") {
            triggerSquash(0.87, 1.15)
            if (!isAirborne) {
                vy = -220
                vx = freeMode ? 0 : (facingRight ? 1 : -1) * (35 + Math.random() * 45)
                dropPeakY = petY
                isAirborne = true
            }
        }

        reactionResetTimer.interval = act.duration
        reactionResetTimer.restart()
    }

    function startAutonomousStroll() {
        if (maxX <= 14 || isGrabbed || isLifted || isAirborne) return

        // In free-roam mode, pick engaging stroll distances across the screen (120..460px) so walks feel natural
        let targetX
        if (freeMode) {
            const stride = 110 + Math.random() * Math.min(380, maxX * 0.35)
            const goRight = (petX < 120) ? true : ((petX > maxX - 120) ? false : Math.random() < 0.5)
            targetX = Math.max(0, Math.min(maxX, petX + (goRight ? stride : -stride)))
        } else {
            targetX = Math.random() * maxX
            const minTravel = Math.min(maxX * 0.45, Math.max(28, maxX * 0.24))
            if (Math.abs(targetX - petX) < minTravel) {
                const spaceRight = maxX - petX
                const spaceLeft = petX
                if (spaceRight >= spaceLeft) {
                    targetX = Math.min(maxX, petX + minTravel + Math.random() * Math.max(10, spaceRight - minTravel))
                } else {
                    targetX = Math.max(0, petX - minTravel - Math.random() * Math.max(10, spaceLeft - minTravel))
                }
            }
        }

        const dist = Math.abs(targetX - petX)
        if (dist < 10) return

        facingRight = targetX >= petX
        wanderMoveAnim.duration = Math.max(580, Math.min(3400, Math.round(dist * 8.5)))
        wanderMoveAnim.to = Math.round(targetX)
        wanderMoveAnim.restart()
        triggerSquash(1.07, 0.94)
    }

    function startAutonomousHop() {
        if (maxX <= 20 || isGrabbed || isLifted || isAirborne) return
        if (freeMode) {
            // In Wayland LayerShell freeMode, hop joyfully in place inside the stationary window
            // (zero horizontal margin churn while jumping!)
            vx = 0
            vy = -(220 + Math.random() * 65)
        } else {
            const goRight = (petX < maxX * 0.25) ? true : ((petX > maxX * 0.75) ? false : Math.random() < 0.5)
            facingRight = goRight
            vx = (goRight ? 1 : -1) * (95 + Math.random() * 85)
            vy = -(225 + Math.random() * 75)
        }
        dropPeakY = petY
        landedBubbleShown = false
        triggerSquash(0.86, 1.16)
        isAirborne = true
    }

    onWidthChanged: if (!freeMode) ensureBounds()
    onHeightChanged: if (!freeMode) ensureBounds()
    onWorldWidthChanged: ensureBounds()
    onWorldHeightChanged: ensureBounds()
    onPetSizeChanged: ensureBounds()
    onFloorMarginChanged: ensureBounds()
    Component.onCompleted: {
        ensureBounds()
        if (musicModeActive) {
            startDanceBurst(10500)
        }
    }

    onHealthMoodChanged: {
        if (!reactToHealth || isLifted || isAirborne) return
        if (healthMood === "hot") {
            const t = healthTempC > 0 ? (" " + healthTempC + "°C") : ""
            showBubble("¡calor!" + t, 3600)
        } else if (healthMood === "low_battery") {
            showBubble("batería baja...", 3600)
        } else if (healthMood === "heavy") {
            showBubble("¡a tope!", 2600)
        }
    }

    // Strict Idle = 0 FPS physics loop: ONLY runs while Kumo is falling/bouncing
    FrameAnimation {
        id: physicsLoop
        running: root.isAirborne && !root.isLifted
        onTriggered: {
            const dt = Math.min(0.035, Math.max(0.004, frameTime))
            const gravity = 1650.0

            root.vy += gravity * dt
            root.petX += root.vx * dt
            root.petY += root.vy * dt

            if (root.petY < root.dropPeakY) {
                root.dropPeakY = root.petY
            }

            // Soft bounce off left/right stage walls
            if (root.petX <= 0) {
                root.petX = 0
                root.vx = Math.abs(root.vx) * 0.55
                root.facingRight = true
            } else if (root.petX >= root.maxX) {
                root.petX = root.maxX
                root.vx = -Math.abs(root.vx) * 0.55
                root.facingRight = false
            }

            // Ceiling clamp
            if (root.petY < 0) {
                root.petY = 0
                root.vy = Math.abs(root.vy) * 0.35
            }

            // Floor landing + squash/bounce
            if (root.petY >= root.floorY) {
                root.petY = root.floorY
                const impact = Math.abs(root.vy)
                const fallDistance = root.floorY - root.dropPeakY

                // Trigger "¡plop!" immediately on the very first floor impact (no bounce or window-shrink delay!)
                if (!root.landedBubbleShown && fallDistance > 55 && root.reactionState === "none") {
                    root.landedBubbleShown = true
                    root.reactionState = "landed"
                    root.showBubble("¡plop!", 1500)
                    reactionResetTimer.interval = 1250
                    reactionResetTimer.restart()
                }

                if (impact > 210) {
                    const squashRatio = Math.min(0.14, impact / 3600)
                    root.triggerSquash(1.0 + squashRatio, 1.0 - squashRatio * 0.85)
                    root.vy = -impact * 0.36
                    root.vx = root.vx * 0.72
                } else {
                    root.vy = 0
                    root.vx = 0
                    root.isAirborne = false
                    root.isThrown = false
                    root.liftTilt = 0
                    root.landedBubbleShown = false

                    if (fallDistance > 55 && root.reactionState === "landed") {
                        root.triggerSquash(1.08, 0.92)
                    } else {
                        root.triggerSquash(1.04, 0.96)
                    }
                }
            }
        }
    }

    // Smooth non-overshooting spring return for squash-and-stretch (zero zoom/scale bounce on landing)
    ParallelAnimation {
        id: squashAnim
        NumberAnimation {
            target: root
            property: "squashX"
            to: 1.0
            duration: 210
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: root
            property: "squashY"
            to: 1.0
            duration: 210
            easing.type: Easing.OutCubic
        }
    }

    // Playful centered 360° somersault with gentle mid-flip tuck so full body never clips inside compact window
    SequentialAnimation {
        id: spinAnim
        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "spinAngle"
                from: 0
                to: 360
                duration: 460
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                NumberAnimation {
                    target: root
                    property: "spinScale"
                    to: 0.72
                    duration: 150
                    easing.type: Easing.OutQuad
                }
                PauseAnimation {
                    duration: 140
                }
                NumberAnimation {
                    target: root
                    property: "spinScale"
                    to: 1.0
                    duration: 170
                    easing.type: Easing.OutCubic
                }
            }
        }
        PropertyAction {
            target: root
            property: "spinAngle"
            value: 0
        }
        PropertyAction {
            target: root
            property: "spinScale"
            value: 1.0
        }
    }

    // Gentle rhythmic bounce ONLY for non-pixel avatars (pixel-art pets use crisp integer 1:1 dance steps!)
    SequentialAnimation {
        id: musicGrooveAnim
        running: root.isDancing && !root.isPixelAvatar
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "grooveOffsetY"
            to: root.freeMode ? -3 : -7
            duration: 235
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "grooveOffsetY"
            to: 0
            duration: 235
            easing.type: Easing.InQuad
        }

        onRunningChanged: {
            if (!running) {
                root.grooveOffsetY = 0
            }
        }
    }

    // Discrete 8-bit pixel-art dance choreographer (4 moves x 4 beats, ~4.25 Hz -> ultra-low CPU, 0 FPS at rest!)
    Timer {
        id: danceTimer
        interval: 235
        repeat: true
        running: root.isDancing
        onTriggered: {
            root.danceBeat = (root.danceBeat + 1) % 4
            if (root.danceBeat === 0) {
                root.danceCycleCount += 1
                if (root.danceCycleCount % 2 === 0) {
                    root.danceMove = (root.danceMove + 1) % 4
                }
            }
            // Move 1 performs rhythmic left/right turn-hops
            if (root.danceMove === 1 && (root.danceBeat === 0 || root.danceBeat === 2)) {
                root.facingRight = !root.facingRight
            }
            // Subtle tilt sway ONLY for non-pixel avatars (keeps 1:1 pixel-art pixels razor-sharp and unrotated!)
            if (!root.isPixelAvatar) {
                root.danceTilt = (root.danceBeat === 0) ? -5.5 : ((root.danceBeat === 2) ? 5.5 : 0)
            } else {
                root.danceTilt = 0
            }
        }
        onRunningChanged: {
            if (!running) {
                root.danceBeat = 0
                root.danceTilt = 0
            }
        }
    }

    // One-shot burst timer so the pet stops to dance for ~9.5–15.5s, then resumes roaming & random expressions!
    Timer {
        id: danceBurstTimer
        interval: 11000
        repeat: false
        onTriggered: {
            root.danceBurstActive = false
        }
    }

    // Cozy 8-bit pixel-art tablet mini-show ticker (~2.6 FPS ONLY while watching a video; 0 FPS otherwise!)
    Timer {
        id: tabletAnimTimer
        interval: 380
        repeat: true
        running: root.isWatchingVideo
        onTriggered: {
            root.tabletFrame = (root.tabletFrame + 1) % 36
        }
    }

    // Autonomous roaming stroll across the stage (0 FPS when idle at rest)
    NumberAnimation {
        id: wanderMoveAnim
        target: root
        property: "petX"
        duration: 1100
        easing.type: Easing.InOutSine
        onRunningChanged: {
            if (!running) {
                root.walkStep = 0
                root.walkBobY = 0
                // On arrival: mix dance bursts (while music plays) and spontaneous expressions!
                if (root.autoWander && !root.isGrabbed && !root.isLifted && !root.isAirborne
                    && !root.videoActivityLock && !root.danceBurstActive && root.reactionState === "none") {
                    const r = Math.random()
                    if (root.musicModeActive && r < 0.42) {
                        root.startDanceBurst()
                    } else if (r < 0.66) {
                        root.triggerSpontaneousAction(true)
                    }
                }
            }
        }
    }

    // Subtle rhythmic step bounce ONLY while actively walking (0 FPS when stopped)
    SequentialAnimation {
        id: walkBobAnim
        running: wanderMoveAnim.running
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "walkBobY"
            to: root.freeMode ? -2.0 : -3.5
            duration: 150
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: root
            property: "walkBobY"
            to: 0
            duration: 150
            easing.type: Easing.InQuad
        }

        onRunningChanged: {
            if (!running) {
                root.walkBobY = 0
            }
        }
    }

    Timer {
        id: walkStepTimer
        interval: 155
        repeat: true
        running: wanderMoveAnim.running && root.isPixelAvatar
        onTriggered: root.walkStep = (root.walkStep === 0 ? 1 : 0)
    }

    Timer {
        id: lookAroundTimer
        interval: 680
        repeat: true
        running: false
        onTriggered: {
            if (root.isGrabbed || root.isLifted || root.lookStepsRemaining <= 0) {
                stop()
                return
            }
            root.facingRight = !root.facingRight
            root.lookStepsRemaining -= 1
            if (root.lookStepsRemaining <= 0) {
                stop()
            }
        }
    }

    // Autonomous AI scheduler: strolls across the zone, hops playfully, makes spontaneous expressions,
    // and mixes in pixel-art dance bursts while music plays (paused only during active dance burst or video-tablet mode)
    Timer {
        id: wanderTimer
        interval: 2600
        repeat: true
        running: root.autoWander && !root.isGrabbed && !root.isLifted && !root.isAirborne && !wanderMoveAnim.running && !root.videoActivityLock && !root.danceBurstActive
        onTriggered: {
            // Next action in 3.4–7.2 seconds (calm, organic rhythm)
            interval = 3400 + Math.floor(Math.random() * 3800)
            if (root.reactionState !== "none" || root.healthMood === "low_battery" || root.videoActivityLock || root.danceBurstActive) {
                return
            }

            const canMove = root.maxX > 18
            const roll = Math.random()
            if (root.musicModeActive) {
                if (canMove && roll < 0.34) {
                    root.startAutonomousStroll()
                } else if (roll < 0.72) {
                    root.startDanceBurst()
                } else if (canMove && roll < 0.82) {
                    root.startAutonomousHop()
                } else {
                    root.triggerSpontaneousAction(false)
                }
            } else {
                if (canMove && roll < 0.44) {
                    root.startAutonomousStroll()
                } else if (canMove && roll < 0.58) {
                    root.startAutonomousHop()
                } else {
                    root.triggerSpontaneousAction(false)
                }
            }
        }
    }

    // Natural eye blink (low-frequency timer)
    Timer {
        id: blinkScheduler
        interval: 4600
        repeat: true
        running: (root.avatarMode === "kumo" || root.isPixelAvatar) && !root.isGrabbed && !root.isLifted
        onTriggered: {
            interval = 3800 + Math.floor(Math.random() * 3400)
            if (root.effectiveExpression === "idle" || root.effectiveExpression === "curious" || root.effectiveExpression === "watching") {
                root.isBlinking = true
                blinkEndTimer.restart()
            }
        }
    }

    Timer {
        id: blinkEndTimer
        interval: 135
        repeat: false
        onTriggered: root.isBlinking = false
    }

    Timer {
        id: reactionResetTimer
        interval: 1800
        repeat: false
        onTriggered: root.reactionState = "none"
    }

    Timer {
        id: bubbleHideTimer
        interval: 2200
        repeat: false
        onTriggered: root.bubbleText = ""
    }

    // Smoothly relax dangling tilt back to vertical when user holds the pet still in mid-air
    Timer {
        id: liftTiltDecayTimer
        interval: 110
        repeat: false
        onTriggered: {
            if (root.isLifted) {
                root.liftTilt = 0
            }
        }
    }

    // Soft elliptical floor shadow beneath pet (hidden when lifted or far above the floor in free-roam mode)
    Rectangle {
        id: floorShadow
        readonly property real heightFactor: Math.max(0.35, 1.0 - (root.altitude / Math.max(120, root.stageHeight * 0.35)))
        visible: !root.freeMode || (root.altitude < 12 && !root.isLifted)
        width: root.effectivePetSize * 0.68 * heightFactor
        height: Math.max(4, root.effectivePetSize * 0.11 * heightFactor)
        radius: height / 2
        x: root.visualPetX + (root.effectivePetSize - width) / 2
        y: Math.min(root.height - height, (root.freeMode ? (root.floorY - root.windowOriginY) : root.floorY) + root.effectivePetSize - height * 0.6)
        color: Qt.rgba(0, 0, 0, 0.34 * heightFactor)
    }

    // Discreet floating emotion / status bubble above pet
    // Renders in embedded mode AND inside full-screen Wayland surface (0ms instant "¡plop!" on landing impact!)
    Rectangle {
        id: speechBubble
        visible: root.showInlineBubble && opacity > 0.01
        opacity: (root.showInlineBubble && root.showBubbles && root.bubbleText.length > 0) ? 1.0 : 0.0
        implicitWidth: bubbleLabel.implicitWidth + 16
        implicitHeight: bubbleLabel.implicitHeight + 8
        radius: root.isPixelAvatar ? 3 : Math.round(implicitHeight / 2)
        x: Math.max(4, Math.min(root.width - width - 4, root.visualPetX + (root.effectivePetSize - width) / 2))
        y: Math.max(2, root.visualPetY + root.grooveOffsetY + root.walkBobY - height - 4)
        z: 10
        color: Qt.rgba(0.06, 0.07, 0.13, root.isPixelAvatar ? 0.88 : 0.78)
        border.width: root.isPixelAvatar ? 2 : 1
        border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, root.isPixelAvatar ? 0.72 : 0.48)

        Behavior on opacity {
            NumberAnimation {
                duration: 60
                easing.type: Easing.OutQuad
            }
        }

        Text {
            id: bubbleLabel
            anchors.centerIn: parent
            text: root.bubbleText
            color: root.textColor
            font.family: root.isPixelAvatar ? "monospace" : root.uiFontFamily
            font.pointSize: root.isPixelAvatar ? 8.5 : 9
            font.weight: Font.Bold
        }
    }

    // Floating musical notes that organically appear, drift upward, and fade out in the air while grooving
    // Strict Idle = 0 FPS: animations ONLY run while root.isGrooving is true
    Repeater {
        id: musicNotesRepeater
        model: 4

        Text {
            id: musicNote
            required property int index

            readonly property var glyphs: ["♪", "♫", "♬", "♩"]
            readonly property real sideSign: (index % 2 === 0) ? 1 : -1

            property real progress: 0
            property real spawnOffsetX: sideSign > 0 ? 0.72 : 0.16
            property real targetDriftX: sideSign * 14
            property real targetDriftY: -34
            property real swayAmp: sideSign * 6
            property real noteTilt: sideSign * 11
            property string noteGlyph: glyphs[index % glyphs.length]

            // Smooth ease-out rise + soft air sway + appear-linger-fade opacity curve
            readonly property real easedRise: 1.0 - Math.pow(1.0 - progress, 2.4)
            readonly property real noteOpacity: {
                if (!root.showMusicNotes || progress <= 0.001 || progress >= 0.999) return 0
                if (progress < 0.22) return (progress / 0.22) * 0.94
                if (progress < 0.56) return 0.94
                return Math.max(0, ((1.0 - progress) / 0.44) * 0.94)
            }
            readonly property real noteScale: {
                if (progress < 0.26) return 0.62 + (progress / 0.26) * 0.46
                return 1.08 - ((progress - 0.26) / 0.74) * 0.26
            }

            visible: root.renderFloatingEffects && noteOpacity > 0.01
            text: noteGlyph
            color: (index % 2 === 0) ? root.accentColor : Qt.tint(root.textColor, Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.45))
            font.pointSize: (index % 2 === 0) ? 12 : 10.5
            font.weight: Font.Bold
            opacity: noteOpacity
            scale: noteScale
            rotation: -noteTilt * 0.55 + noteTilt * 1.55 * progress
            z: 9

            x: Math.max(4, Math.min(root.width - width - 4,
                root.visualPetX + root.effectivePetSize * spawnOffsetX
                + targetDriftX * progress
                + Math.sin(progress * Math.PI * 1.6) * swayAmp))
            y: Math.max(2, root.visualPetY + root.grooveOffsetY + root.walkBobY - 4 + targetDriftY * easedRise)

            SequentialAnimation {
                id: noteCycleAnim
                running: root.renderFloatingEffects && root.showMusicNotes
                loops: Animation.Infinite

                PauseAnimation {
                    duration: musicNote.index * 680
                }

                ScriptAction {
                    script: {
                        musicNote.spawnOffsetX = musicNote.sideSign > 0
                            ? (0.64 + Math.random() * 0.24)
                            : (0.04 + Math.random() * 0.24)
                        musicNote.targetDriftX = musicNote.sideSign * (10 + Math.random() * 14)
                        musicNote.targetDriftY = -(26 + Math.random() * 18)
                        musicNote.swayAmp = musicNote.sideSign * (4 + Math.random() * 5)
                        musicNote.noteTilt = musicNote.sideSign * (7 + Math.random() * 10)
                        musicNote.noteGlyph = musicNote.glyphs[Math.floor(Math.random() * musicNote.glyphs.length)]
                    }
                }

                NumberAnimation {
                    target: musicNote
                    property: "progress"
                    from: 0.0
                    to: 1.0
                    duration: 1600
                    easing.type: Easing.Linear
                }

                PropertyAction {
                    target: musicNote
                    property: "progress"
                    value: 0.0
                }

                PauseAnimation {
                    duration: (3 - musicNote.index) * 680
                }

                onRunningChanged: {
                    if (!running) {
                        musicNote.progress = 0.0
                    }
                }
            }
        }
    }

    // Interactive Pet Container (Kumo, Pixel-Art Animal, or Custom Sprite/GIF)
    Item {
        id: petActor
        width: root.effectivePetSize
        height: root.effectivePetSize
        x: root.visualPetX
        y: root.visualPetY + root.grooveOffsetY + root.walkBobY
        z: 5

        transform: [
            Scale {
                origin.x: petActor.width / 2
                origin.y: petActor.height
                xScale: root.squashX
                yScale: root.squashY
            },
            Scale {
                origin.x: petActor.width / 2
                origin.y: petActor.height / 2
                xScale: root.spinScale
                yScale: root.spinScale
            },
            Rotation {
                origin.x: petActor.width / 2
                origin.y: petActor.height * 0.25
                angle: root.isLifted ? root.liftTilt : (root.isPixelAvatar ? 0 : root.danceTilt)
            },
            Rotation {
                origin.x: petActor.width / 2
                origin.y: petActor.height / 2
                angle: root.spinAngle
            }
        ]

        // Option A: Built-in Lightweight Vector Kumo (Cloud Spirit — 0 KB textures)
        Item {
            id: builtInKumo
            anchors.fill: parent
            visible: root.avatarMode === "kumo"
                || (root.avatarMode === "custom" && customAvatarLoader.status !== Loader.Ready)

            readonly property real u: width / 100.0
            readonly property color cloudBase: Qt.rgba(0.96, 0.97, 1.0, 0.97)
            readonly property color cloudTint: Qt.tint(cloudBase, Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.14))
            readonly property color outlineColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.55)
            readonly property color eyeColor: "#1e1b2e"

            // Cute headphones band whenever music is playing (persists across ALL expressions!)
            Rectangle {
                visible: root.wearingHeadphones
                x: 16 * builtInKumo.u
                y: 12 * builtInKumo.u
                width: 68 * builtInKumo.u
                height: 46 * builtInKumo.u
                radius: 34 * builtInKumo.u
                color: "transparent"
                border.width: Math.max(2.5, 4 * builtInKumo.u)
                border.color: root.accentColor
            }

            // Little fluffy ears / cloud tufts
            Rectangle {
                x: 20 * builtInKumo.u
                y: 16 * builtInKumo.u
                width: 24 * builtInKumo.u
                height: 24 * builtInKumo.u
                radius: width / 2
                color: builtInKumo.cloudTint
                border.width: Math.max(1, 1.6 * builtInKumo.u)
                border.color: builtInKumo.outlineColor
            }
            Rectangle {
                x: 56 * builtInKumo.u
                y: 16 * builtInKumo.u
                width: 24 * builtInKumo.u
                height: 24 * builtInKumo.u
                radius: width / 2
                color: builtInKumo.cloudTint
                border.width: Math.max(1, 1.6 * builtInKumo.u)
                border.color: builtInKumo.outlineColor
            }

            // Side cloud puffs
            Rectangle {
                x: 8 * builtInKumo.u
                y: 40 * builtInKumo.u
                width: 34 * builtInKumo.u
                height: 34 * builtInKumo.u
                radius: width / 2
                color: builtInKumo.cloudTint
                border.width: Math.max(1, 1.5 * builtInKumo.u)
                border.color: builtInKumo.outlineColor
            }
            Rectangle {
                x: 58 * builtInKumo.u
                y: 40 * builtInKumo.u
                width: 34 * builtInKumo.u
                height: 34 * builtInKumo.u
                radius: width / 2
                color: builtInKumo.cloudTint
                border.width: Math.max(1, 1.5 * builtInKumo.u)
                border.color: builtInKumo.outlineColor
            }

            // Main fluffy Kumo cloud body
            Rectangle {
                id: kumoBody
                x: 15 * builtInKumo.u
                y: 22 * builtInKumo.u
                width: 70 * builtInKumo.u
                height: 62 * builtInKumo.u
                radius: 30 * builtInKumo.u
                color: builtInKumo.cloudTint
                border.width: Math.max(1.2, 1.8 * builtInKumo.u)
                border.color: builtInKumo.outlineColor
            }

            // Soft inner merge mask so cloud puffs blend seamlessly
            Rectangle {
                x: 17 * builtInKumo.u
                y: 26 * builtInKumo.u
                width: 66 * builtInKumo.u
                height: 54 * builtInKumo.u
                radius: 26 * builtInKumo.u
                color: builtInKumo.cloudTint
            }

            // Headphone ear-cups whenever music is playing (persists across ALL expressions!)
            Rectangle {
                visible: root.wearingHeadphones
                x: 9 * builtInKumo.u
                y: 41 * builtInKumo.u
                width: 11 * builtInKumo.u
                height: 19 * builtInKumo.u
                radius: 5 * builtInKumo.u
                color: root.accentColor
            }
            Rectangle {
                visible: root.wearingHeadphones
                x: 80 * builtInKumo.u
                y: 41 * builtInKumo.u
                width: 11 * builtInKumo.u
                height: 19 * builtInKumo.u
                radius: 5 * builtInKumo.u
                color: root.accentColor
            }

            // Little dangling feet (drop lower when lifted!)
            Rectangle {
                x: 31 * builtInKumo.u
                y: (root.isLifted ? 82 : 78) * builtInKumo.u
                width: 12 * builtInKumo.u
                height: (root.isLifted ? 14 : 10) * builtInKumo.u
                radius: 6 * builtInKumo.u
                color: builtInKumo.cloudTint
                border.width: Math.max(1, 1.3 * builtInKumo.u)
                border.color: builtInKumo.outlineColor
            }
            Rectangle {
                x: 57 * builtInKumo.u
                y: (root.isLifted ? 82 : 78) * builtInKumo.u
                width: 12 * builtInKumo.u
                height: (root.isLifted ? 14 : 10) * builtInKumo.u
                radius: 6 * builtInKumo.u
                color: builtInKumo.cloudTint
                border.width: Math.max(1, 1.3 * builtInKumo.u)
                border.color: builtInKumo.outlineColor
            }

            // Soft rosy cheeks
            Rectangle {
                x: 24 * builtInKumo.u
                y: 55 * builtInKumo.u
                width: 11 * builtInKumo.u
                height: 6 * builtInKumo.u
                radius: 3 * builtInKumo.u
                color: (root.effectiveExpression === "shy" || root.effectiveExpression === "hot" || root.effectiveExpression === "love" || root.effectiveExpression === "tickled")
                    ? Qt.rgba(0.98, 0.45, 0.56, 0.76)
                    : Qt.rgba(0.98, 0.62, 0.72, 0.45)
            }
            Rectangle {
                x: 65 * builtInKumo.u
                y: 55 * builtInKumo.u
                width: 11 * builtInKumo.u
                height: 6 * builtInKumo.u
                radius: 3 * builtInKumo.u
                color: (root.effectiveExpression === "shy" || root.effectiveExpression === "hot" || root.effectiveExpression === "love" || root.effectiveExpression === "tickled")
                    ? Qt.rgba(0.98, 0.45, 0.56, 0.76)
                    : Qt.rgba(0.98, 0.62, 0.72, 0.45)
            }

            // Face Layer (shifts slightly toward facing direction — explicit size avoids anchors.fill vs x conflict)
            Item {
                id: faceGroup
                width: parent.width
                height: parent.height
                y: 0
                x: root.facingRight ? (2 * builtInKumo.u) : (-2 * builtInKumo.u)

                Behavior on x {
                    NumberAnimation { duration: 160; easing.type: Easing.OutQuad }
                }

                // Standard / Blinking / Surprised / Watching Eyes
                Item {
                    visible: root.effectiveExpression === "idle"
                        || root.effectiveExpression === "curious"
                        || root.effectiveExpression === "watching"
                        || root.effectiveExpression === "lifted"
                        || root.effectiveExpression === "falling"
                        || root.effectiveExpression === "surprised"
                        || root.effectiveExpression === "heavy"
                        || root.effectiveExpression === "hot"
                    anchors.fill: parent

                    readonly property real eyeW: (root.effectiveExpression === "surprised" || root.effectiveExpression === "lifted")
                        ? 10.5 * builtInKumo.u
                        : 8.5 * builtInKumo.u
                    readonly property real eyeH: root.isBlinking
                        ? 2.2 * builtInKumo.u
                        : ((root.effectiveExpression === "surprised" || root.effectiveExpression === "lifted")
                            ? 11.5 * builtInKumo.u
                            : 9.5 * builtInKumo.u)

                    Rectangle {
                        x: 33 * builtInKumo.u - width / 2
                        y: 48 * builtInKumo.u - height / 2
                        width: parent.eyeW
                        height: parent.eyeH
                        radius: height / 2
                        color: builtInKumo.eyeColor

                        Rectangle {
                            visible: !root.isBlinking
                            x: 2 * builtInKumo.u
                            y: 1.6 * builtInKumo.u
                            width: 2.8 * builtInKumo.u
                            height: 2.8 * builtInKumo.u
                            radius: width / 2
                            color: "#ffffff"
                        }
                    }

                    Rectangle {
                        x: 67 * builtInKumo.u - width / 2
                        y: 48 * builtInKumo.u - height / 2
                        width: parent.eyeW
                        height: parent.eyeH
                        radius: height / 2
                        color: builtInKumo.eyeColor

                        Rectangle {
                            visible: !root.isBlinking
                            x: 2 * builtInKumo.u
                            y: 1.6 * builtInKumo.u
                            width: 2.8 * builtInKumo.u
                            height: 2.8 * builtInKumo.u
                            radius: width / 2
                            color: "#ffffff"
                        }
                    }
                }

                // Expressive Text-Glyph Eyes for Happy / Love / Wink / Cheeky / Proud / Music / Shy / Grumpy / Sleepy / Dizzy / Tickled / Excited
                Row {
                    visible: root.effectiveExpression === "happy"
                        || root.effectiveExpression === "love"
                        || root.effectiveExpression === "wink"
                        || root.effectiveExpression === "cheeky"
                        || root.effectiveExpression === "proud"
                        || root.effectiveExpression === "music"
                        || root.effectiveExpression === "spin"
                        || root.effectiveExpression === "excited"
                        || root.effectiveExpression === "shy"
                        || root.effectiveExpression === "grumpy"
                        || root.effectiveExpression === "sleepy"
                        || root.effectiveExpression === "low_battery"
                        || root.effectiveExpression === "landed"
                        || root.effectiveExpression === "dizzy"
                        || root.effectiveExpression === "tickled"
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 40 * builtInKumo.u
                    spacing: 16 * builtInKumo.u

                    readonly property string leftEye: {
                        const e = root.effectiveExpression
                        if (e === "happy" || e === "music") return "^"
                        if (e === "love") return "♥"
                        if (e === "wink") return "●"
                        if (e === "cheeky") return ">"
                        if (e === "proud") return "¬"
                        if (e === "spin" || e === "excited") return "★"
                        if (e === "shy" || e === "grumpy" || e === "tickled") return ">"
                        if (e === "sleepy" || e === "low_battery") return "u"
                        if (e === "landed" || e === "dizzy") return "@"
                        return "^"
                    }

                    readonly property string rightEye: {
                        const e = root.effectiveExpression
                        if (e === "happy" || e === "music") return "^"
                        if (e === "love") return "♥"
                        if (e === "wink") return "<"
                        if (e === "cheeky") return "●"
                        if (e === "proud") return "¬"
                        if (e === "spin" || e === "excited") return "★"
                        if (e === "shy" || e === "grumpy" || e === "tickled") return "<"
                        if (e === "sleepy" || e === "low_battery") return "u"
                        if (e === "landed" || e === "dizzy") return "@"
                        return "^"
                    }

                    readonly property color glyphColor: {
                        const e = root.effectiveExpression
                        if (e === "love") return "#f43f5e"
                        if (e === "spin" || e === "excited") return "#f59e0b"
                        return builtInKumo.eyeColor
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.leftEye
                        color: parent.glyphColor
                        font.pixelSize: Math.max(10, Math.round(15 * builtInKumo.u))
                        font.weight: Font.Bold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: parent.rightEye
                        color: parent.glyphColor
                        font.pixelSize: Math.max(10, Math.round(15 * builtInKumo.u))
                        font.weight: Font.Bold
                    }
                }

                // Cool Sunglasses overlay on Kumo!
                Item {
                    visible: root.effectiveExpression === "cool"
                    anchors.fill: parent

                    Rectangle {
                        x: 20 * builtInKumo.u
                        y: 43 * builtInKumo.u
                        width: 60 * builtInKumo.u
                        height: 4 * builtInKumo.u
                        radius: 2 * builtInKumo.u
                        color: "#0f172a"
                    }
                    Rectangle {
                        x: 23 * builtInKumo.u
                        y: 42 * builtInKumo.u
                        width: 22 * builtInKumo.u
                        height: 13 * builtInKumo.u
                        radius: 3.5 * builtInKumo.u
                        color: "#0f172a"

                        Rectangle {
                            x: 3 * builtInKumo.u
                            y: 2.5 * builtInKumo.u
                            width: 7 * builtInKumo.u
                            height: 2.5 * builtInKumo.u
                            radius: 1 * builtInKumo.u
                            color: "#e2e8f0"
                        }
                    }
                    Rectangle {
                        x: 55 * builtInKumo.u
                        y: 42 * builtInKumo.u
                        width: 22 * builtInKumo.u
                        height: 13 * builtInKumo.u
                        radius: 3.5 * builtInKumo.u
                        color: "#0f172a"

                        Rectangle {
                            x: 3 * builtInKumo.u
                            y: 2.5 * builtInKumo.u
                            width: 7 * builtInKumo.u
                            height: 2.5 * builtInKumo.u
                            radius: 1 * builtInKumo.u
                            color: "#e2e8f0"
                        }
                    }
                }

                // Mouth expression
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 52 * builtInKumo.u
                    color: builtInKumo.eyeColor
                    font.pixelSize: Math.max(9, Math.round(13 * builtInKumo.u))
                    font.weight: Font.DemiBold
                    text: {
                        const e = root.effectiveExpression
                        if (e === "surprised" || e === "falling" || e === "lifted") return "o"
                        if (e === "happy" || e === "love" || e === "music" || e === "spin" || e === "excited" || e === "tickled") return "◡"
                        if (e === "wink" || e === "cool" || e === "proud") return "‿"
                        if (e === "cheeky") return "ω"
                        if (e === "grumpy") return "︿"
                        if (e === "sleepy" || e === "low_battery") return "–"
                        if (e === "hot") return "﹏"
                        if (e === "landed" || e === "dizzy") return "~"
                        if (e === "curious" || e === "watching") return "·"
                        return "ω"
                    }
                }

                // Sitting Tablet & Mini Pixel-Style Screen for Built-in Vector Kumo when watching a video
                Item {
                    visible: root.effectiveExpression === "watching"
                    x: 20 * builtInKumo.u
                    y: 62 * builtInKumo.u
                    width: 60 * builtInKumo.u
                    height: 32 * builtInKumo.u
                    z: 6

                    // Tablet bezel
                    Rectangle {
                        anchors.fill: parent
                        radius: 4 * builtInKumo.u
                        color: "#0f172a"
                        border.width: Math.max(1.5, 2 * builtInKumo.u)
                        border.color: "#475569"

                        // Mini animated pixel screen
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4 * builtInKumo.u
                            radius: 2 * builtInKumo.u
                            color: {
                                const showIdx = Math.floor((root.tabletFrame % 36) / 12)
                                if (showIdx === 0) return "#0284c7"
                                if (showIdx === 1) return "#1e1b4b"
                                return "#fb923c"
                            }

                            // Ground / ocean bar
                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: parent.height * 0.34
                                color: {
                                    const showIdx = Math.floor((root.tabletFrame % 36) / 12)
                                    if (showIdx === 0) return "#22c55e"
                                    if (showIdx === 1) return "#0f172a"
                                    return "#0284c7"
                                }
                            }

                            // Moving pixel actor on Kumo's tablet screen
                            Rectangle {
                                width: 6 * builtInKumo.u
                                height: 6 * builtInKumo.u
                                x: (6 + ((root.tabletFrame * 5) % 34)) * builtInKumo.u
                                y: ((root.tabletFrame % 4 < 2) ? 5 : 9) * builtInKumo.u
                                color: "#fde047"
                            }
                        }
                    }

                    // Two fluffy cloud paws gripping left & right sides of the tablet
                    Rectangle {
                        x: -4 * builtInKumo.u
                        y: 11 * builtInKumo.u
                        width: 10 * builtInKumo.u
                        height: 11 * builtInKumo.u
                        radius: 5 * builtInKumo.u
                        color: builtInKumo.cloudTint
                        border.width: Math.max(1, 1.3 * builtInKumo.u)
                        border.color: builtInKumo.outlineColor
                    }
                    Rectangle {
                        x: parent.width - 6 * builtInKumo.u
                        y: 11 * builtInKumo.u
                        width: 10 * builtInKumo.u
                        height: 11 * builtInKumo.u
                        radius: 5 * builtInKumo.u
                        color: builtInKumo.cloudTint
                        border.width: Math.max(1, 1.3 * builtInKumo.u)
                        border.color: builtInKumo.outlineColor
                    }
                }

                // Cute pink tongue when cheeky!
                Rectangle {
                    visible: root.effectiveExpression === "cheeky"
                    x: 47 * builtInKumo.u
                    y: 61 * builtInKumo.u
                    width: 6.5 * builtInKumo.u
                    height: 7.5 * builtInKumo.u
                    radius: 3.2 * builtInKumo.u
                    color: "#fb7185"
                    border.width: Math.max(0.8, 1 * builtInKumo.u)
                    border.color: builtInKumo.eyeColor
                }

                // Pure vector anger mark when grumpy (no mismatched system emoji)
                Item {
                    visible: root.effectiveExpression === "grumpy"
                    x: 71 * builtInKumo.u
                    y: 25 * builtInKumo.u
                    width: 12 * builtInKumo.u
                    height: 12 * builtInKumo.u

                    Rectangle {
                        x: 1 * builtInKumo.u
                        y: 4.5 * builtInKumo.u
                        width: 10 * builtInKumo.u
                        height: 2.2 * builtInKumo.u
                        radius: 1 * builtInKumo.u
                        color: "#ef4444"
                    }
                    Rectangle {
                        x: 4.5 * builtInKumo.u
                        y: 1 * builtInKumo.u
                        width: 2.2 * builtInKumo.u
                        height: 10 * builtInKumo.u
                        radius: 1 * builtInKumo.u
                        color: "#ef4444"
                    }
                }

                // Sweat droplet when laptop CPU temperature is high
                Rectangle {
                    visible: root.effectiveExpression === "hot"
                    x: 73 * builtInKumo.u
                    y: 30 * builtInKumo.u
                    width: 6 * builtInKumo.u
                    height: 9 * builtInKumo.u
                    radius: 3 * builtInKumo.u
                    color: "#38bdf8"
                }
            }
        }

        // Option B: Pixel-Art Character Catalog (lazy-loaded crisp 16x16 Canvas, 0 FPS at rest)
        Loader {
            id: pixelAvatarLoader
            anchors.fill: parent
            active: root.isPixelAvatar
            sourceComponent: PixelPetCanvas {
                speciesId: root.avatarMode
                expression: root.effectiveExpression
                wearingHeadphones: root.wearingHeadphones
                isBlinking: root.isBlinking
                facingRight: root.facingRight
                walkStep: root.walkStep
                isDancing: root.isDancing
                danceMove: root.danceMove
                danceBeat: root.danceBeat
                tabletFrame: root.tabletFrame
                accentColor: root.accentColor
            }
        }

        // Option C: Custom User Sprite / Image / Animated GIF (lazy-loaded only when selected)
        Loader {
            id: customAvatarLoader
            anchors.fill: parent
            active: root.avatarMode === "custom" && root.customImagePath.trim().length > 0
            sourceComponent: AnimatedImage {
                source: root.toFileUrl(root.customImagePath)
                fillMode: Image.PreserveAspectFit
                smooth: true
                asynchronous: true
                cache: false
                playing: true
                mirror: !root.facingRight
            }
        }
    }

    // Un-rotated, un-scaled sibling Grab / Drag / Throw / Poke Pointer Handler
    // Lives OUTSIDE petActor so liftTilt, spinAngle, and squashX/Y NEVER distort pointer coordinates!
    // Covers the full stationary canvas while lifted so pointer coordinates stay 100% absolute & jitter-free.
    MouseArea {
        id: petMouse
        z: 8
        x: root.isLifted ? 0 : root.visualPetX
        y: root.isLifted ? 0 : (root.visualPetY + (root.isGrabbed ? 0 : (root.grooveOffsetY + root.walkBobY)))
        width: root.isLifted ? root.width : root.effectivePetSize
        height: root.isLifted ? root.height : root.effectivePetSize
        acceptedButtons: Qt.LeftButton
        cursorShape: root.isLifted ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        property real grabOffsetX: 0
        property real grabOffsetY: 0
        property real pressRootX: 0
        property real pressRootY: 0
        property real liftTriggerRootX: 0
        property real liftTriggerRootY: 0
        property real liftTriggerScreenX: 0
        property real liftTriggerScreenY: 0
        property real liftOriginShift: 0
        property double liftStartedMs: 0
        property real lastRootX: 0
        property real lastRootY: 0
        property bool fullDragSynced: false
        property double lastMoveMs: 0

        onPressed: function(mouse) {
            // Set isGrabbed FIRST so stopping wanderMoveAnim never triggers a spontaneous arrival action!
            root.isGrabbed = true
            root.isLifted = false
            root.isAirborne = false
            root.isThrown = false
            root.landedBubbleShown = false
            root.danceBurstActive = false
            danceBurstTimer.stop()

            wanderMoveAnim.stop()
            spinAnim.stop()
            squashAnim.stop()
            lookAroundTimer.stop()
            reactionResetTimer.stop()
            liftTiltDecayTimer.stop()
            physicsLoop.stop()

            root.reactionState = "none"
            root.spinAngle = 0
            root.spinScale = 1.0
            root.squashX = 1.0
            root.squashY = 1.0
            root.walkBobY = 0
            root.walkStep = 0
            root.grooveOffsetY = 0
            root.vx = 0
            root.vy = 0
            fullDragSynced = false
            liftOriginShift = 0

            const pt = mapToItem(root, mouse.x, mouse.y)
            pressRootX = pt.x
            pressRootY = pt.y
            lastRootX = pt.x
            lastRootY = pt.y
            grabOffsetX = Math.max(8, Math.min(root.effectivePetSize - 8, pt.x - root.visualPetX))
            grabOffsetY = Math.max(8, Math.min(root.effectivePetSize - 8, pt.y - root.visualPetY))
            lastMoveMs = Date.now()
        }

        onPositionChanged: function(mouse) {
            if (!root.isGrabbed) return

            const pt = mapToItem(root, mouse.x, mouse.y)

            if (!root.isLifted) {
                // Measure drag distance in stationary root coordinates -> ZERO false drags from squash/bob!
                const distFromPress = Math.hypot(pt.x - pressRootX, pt.y - pressRootY)
                if (distFromPress < 10) return
                liftTriggerRootX = pt.x
                liftTriggerRootY = pt.y
                liftTriggerScreenX = root.windowOriginX + pt.x
                liftTriggerScreenY = root.windowOriginY + pt.y
                liftOriginShift = Math.hypot(root.windowOriginX, root.windowOriginY)
                liftStartedMs = Date.now()
                root.isLifted = true
                root.reactionState = "none"
                root.showBubble("¡eh!", 900)
                // If already on the stationary full-screen surface (e.g. rapid consecutive throws), sync immediately!
                fullDragSynced = root.freeMode && root.surfaceIsFullScreen
                lastRootX = pt.x
                lastRootY = pt.y
                lastMoveMs = liftStartedMs
                return
            }

            if (root.freeMode) {
                // Wait until Wayland/X11 has actually committed the stationary full-screen drag surface
                if (!root.surfaceIsFullScreen) return

                // First sample on expanded stationary canvas: reject stale pre-configure compact-local pointer
                // coordinates on Wayland so the pet NEVER flashes/teleports to top-left on grab!
                if (!fullDragSynced) {
                    if (liftOriginShift > 100) {
                        const distToOldLocal = Math.hypot(pt.x - liftTriggerRootX, pt.y - liftTriggerRootY)
                        const distToExpectedScreen = Math.hypot(pt.x - liftTriggerScreenX, pt.y - liftTriggerScreenY)
                        if (distToOldLocal < distToExpectedScreen && distToOldLocal < 140 && (Date.now() - liftStartedMs) < 180) {
                            return
                        }
                    }
                    fullDragSynced = true
                    root.petX = Math.max(0, Math.min(root.maxX, pt.x - grabOffsetX))
                    root.petY = Math.max(0, Math.min(root.floorY, pt.y - grabOffsetY))
                    root.vx = 0
                    root.vy = 0
                    lastRootX = pt.x
                    lastRootY = pt.y
                    lastMoveMs = Date.now()
                    return
                }

                const now = Date.now()
                const dt = Math.max(0.016, Math.min(0.08, (now - lastMoveMs) / 1000.0))
                const dx = pt.x - lastRootX
                const dy = pt.y - lastRootY

                root.petX = Math.max(0, Math.min(root.maxX, pt.x - grabOffsetX))
                root.petY = Math.max(0, Math.min(root.floorY, pt.y - grabOffsetY))

                // Ignore impossible single-frame pointer jumps (e.g. monitor/surface handoff) for throw velocity
                if (Math.hypot(dx, dy) < 360) {
                    const instVx = dx / dt
                    const instVy = dy / dt
                    root.vx = Math.max(-750, Math.min(750, root.vx * 0.6 + instVx * 0.4))
                    root.vy = Math.max(-750, Math.min(680, root.vy * 0.6 + instVy * 0.4))
                }

                // Require deliberate horizontal motion before flipping facingRight (eliminates hand-jitter flip flicker!)
                if (Math.abs(root.vx) > 95) {
                    root.facingRight = root.vx > 0
                }
                root.liftTilt = Math.max(-20, Math.min(20, -root.vx * 0.022))
                liftTiltDecayTimer.restart()
                lastRootX = pt.x
                lastRootY = pt.y
                lastMoveMs = now
                return
            }

            // Embedded widget mode drag
            const now = Date.now()
            const dt = Math.max(0.016, Math.min(0.08, (now - lastMoveMs) / 1000.0))
            const dx = pt.x - lastRootX
            const dy = pt.y - lastRootY

            root.petX = Math.max(0, Math.min(root.maxX, pt.x - grabOffsetX))
            root.petY = Math.max(0, Math.min(root.floorY, pt.y - grabOffsetY))

            if (Math.hypot(dx, dy) < 360) {
                root.vx = Math.max(-750, Math.min(750, root.vx * 0.6 + (dx / dt) * 0.4))
                root.vy = Math.max(-750, Math.min(680, root.vy * 0.6 + (dy / dt) * 0.4))
            }

            if (Math.abs(root.vx) > 95) {
                root.facingRight = root.vx > 0
            }
            root.liftTilt = Math.max(-20, Math.min(20, -root.vx * 0.022))
            liftTiltDecayTimer.restart()
            lastRootX = pt.x
            lastRootY = pt.y
            lastMoveMs = now
        }

        onReleased: {
            if (!root.isGrabbed) return
            root.isGrabbed = false
            fullDragSynced = false
            liftTiltDecayTimer.stop()

            if (!root.isLifted) {
                // Clean click / poke
                root.triggerPokeReaction()
                // Guard: if poked while caught mid-air and reaction has hopVy === 0 (sleepy), resume gravity!
                if (root.petY < root.floorY - 1 && !root.isAirborne) {
                    root.dropPeakY = root.petY
                    root.isAirborne = true
                }
            } else {
                // If user paused cursor briefly before letting go, drop gently straight down instead of flinging
                if (Date.now() - lastMoveMs > 75) {
                    root.vx = 0
                    root.vy = 0
                }
                root.isLifted = false
                root.liftTilt = 0
                root.dropPeakY = root.petY
                root.landedBubbleShown = false
                if (root.bubbleText === "¡eh!") {
                    root.bubbleText = ""
                    bubbleHideTimer.stop()
                }
                root.isThrown = true
                root.isAirborne = true
            }
        }

        onCanceled: {
            root.isGrabbed = false
            root.isLifted = false
            root.liftTilt = 0
            root.isThrown = false
            root.landedBubbleShown = false
            root.reactionState = "none"
            fullDragSynced = false
            liftTiltDecayTimer.stop()
            if (root.petY < root.floorY - 1) {
                root.dropPeakY = root.petY
                root.isAirborne = true
            }
        }
    }
}
