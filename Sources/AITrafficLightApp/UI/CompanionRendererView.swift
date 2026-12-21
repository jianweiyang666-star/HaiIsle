import AppKit
import SwiftUI

struct MascotActionSprites {
    let run: [NSImage]
    let dance: [NSImage]
    let think: [NSImage]
    let pour: [NSImage]
    let code: [NSImage]
    let nap: [NSImage]
    let music: [NSImage]
    let stretch: [NSImage]
}

enum CompanionSpriteStore {
    static let haiyuSprites: [IslandMood: NSImage] = loadSet(prefix: "haiyu")
    static let haiyuActions: MascotActionSprites = loadActionSet(prefix: "haiyu")

    static func avatarImage(for theme: IslandTheme = .haiyu) -> NSImage? {
        _ = theme
        return haiyuSprites[.done] ?? haiyuSprites[.working]
    }

    static func prewarmAll() {
        _ = haiyuSprites
        _ = haiyuActions
    }

    static func prewarmAvatars() {
        prewarmAll()
    }

    /// Clean, feet-anchored 120Hz crossfade sprite renderer.
    static func drawFluidSprite(
        ctx: inout GraphicsContext,
        sprite: NSImage,
        nextSprite: NSImage? = nil,
        blend: Double = 0,
        center: CGPoint,
        drawSide: CGFloat,
        scaleX: CGFloat = 1,
        scaleY: CGFloat = 1,
        tiltRad: Double = 0,
        flipX: CGFloat = 1,
        nextFlipX: CGFloat? = nil,
        echoOffset: CGPoint = .zero,
        echoOpacity: Double = 0
    ) {
        _ = echoOffset
        _ = echoOpacity
        let clampedBlend = min(max(blend, 0), 1)
        let shouldBlend = (nextSprite != nil && nextSprite !== sprite && clampedBlend > 0.01)
        let pivotY = drawSide * 0.42
        let drawRect = CGRect(x: -drawSide * 0.5, y: -drawSide * 0.5 - pivotY, width: drawSide, height: drawSide)

        let smoothB = clampedBlend * clampedBlend * (3.0 - 2.0 * clampedBlend)
        ctx.drawLayer { layerCtx in
            if shouldBlend {
                layerCtx.opacity = 1.0 - smoothB * 0.42
            }
            layerCtx.translateBy(x: center.x, y: center.y + pivotY)
            layerCtx.rotate(by: Angle(radians: tiltRad))
            layerCtx.scaleBy(x: scaleX * flipX, y: scaleY)
            let resolved = layerCtx.resolve(Image(nsImage: sprite))
            layerCtx.draw(resolved, in: drawRect)
        }

        if shouldBlend, let target = nextSprite {
            let targetFlip = nextFlipX ?? flipX
            ctx.drawLayer { nextCtx in
                nextCtx.opacity = smoothB
                nextCtx.translateBy(x: center.x, y: center.y + pivotY)
                nextCtx.rotate(by: Angle(radians: tiltRad))
                nextCtx.scaleBy(x: scaleX * targetFlip, y: scaleY)
                let resolvedNext = nextCtx.resolve(Image(nsImage: target))
                nextCtx.draw(resolvedNext, in: drawRect)
            }
        }
    }

    private static func loadActionSet(prefix: String) -> MascotActionSprites {
        let dance = (1...4).compactMap { loadImage(named: "\(prefix)_dance_\($0)") }
        let think = (1...4).compactMap { loadImage(named: "\(prefix)_think_\($0)") }
        let pour = (1...4).compactMap { loadImage(named: "\(prefix)_pour_\($0)") }
        let code = (1...4).compactMap { loadImage(named: "\(prefix)_code_\($0)") }
        let nap = (1...4).compactMap { loadImage(named: "\(prefix)_nap_\($0)") }
        let music = (1...4).compactMap { loadImage(named: "\(prefix)_music_\($0)") }
        let stretch = (1...4).compactMap { loadImage(named: "\(prefix)_stretch_\($0)") }
        return MascotActionSprites(
            run: [],
            dance: dance,
            think: think,
            pour: pour,
            code: code,
            nap: nap,
            music: music,
            stretch: stretch
        )
    }

    private static func loadSet(prefix: String) -> [IslandMood: NSImage] {
        var map: [IslandMood: NSImage] = [:]
        let names: [(IslandMood, String)] = [
            (.idle, "\(prefix)_idle"),
            (.working, "\(prefix)_working"),
            (.attention, "\(prefix)_attention"),
            (.done, "\(prefix)_done")
        ]
        for (mood, name) in names {
            if let img = loadImage(named: name) {
                map[mood] = img
            }
        }
        return map
    }

    private static func loadImage(named name: String) -> NSImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        if let resourceURL = Bundle.main.resourceURL {
            for bundleName in ["HaiIsle_HaiIsle.bundle"] {
                let nested = resourceURL
                    .appendingPathComponent(bundleName, isDirectory: true)
                    .appendingPathComponent("\(name).png")
                if let img = NSImage(contentsOf: nested) {
                    return img
                }
            }
        }
        if let url = Bundle.module.url(forResource: name, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }
        return nil
    }
}

/// Default calm 4-state artisan pour-over coffee cup, with HaiYu as a click-to-summon
/// & occasional in-wing Easter Egg cameo (strictly inside the notch/pill, never dropping downward).
struct CompanionRendererView: View {
    let theme: IslandTheme
    let mood: IslandMood
    let size: CGFloat
    var stageWidth: CGFloat? = nil
    var isCompactStage: Bool = false
    var allowExcursionHandoff: Bool = false
    var pokeNonce: Int = 0
    var sharedLastPokeTime: TimeInterval? = nil
    var sharedLastMoodCameoTime: TimeInterval? = nil
    var sharedLastDoneEnteredTime: TimeInterval? = nil
    var isPaused: Bool = false
    var timelineInterval: TimeInterval? = nil
    var useCustomTimelineInterval: Bool = false
    var staticTime: Double? = nil
    var forceEasterEgg: Bool = false

    @State private var localLastPokeTime: TimeInterval = -100
    @State private var localLastMoodCameoTime: TimeInterval = -100
    @State private var localLastDoneEnteredTime: TimeInterval = -100

    private static let pokeCameoDuration: Double = 4.2
    private static let moodCameoDuration: Double = 3.8
    private static let autoCameoCycle: Double = 48.0
    private static let autoCameoWindow: Double = 5.5

    var body: some View {
        let effectiveWidth = stageWidth ?? size
        Group {
            if let staticTime {
                canvasView(
                    time: staticTime,
                    pokeAge: forceEasterEgg ? 0.8 : 99,
                    moodCameoAge: 99,
                    doneAge: mood == .done ? 0.52 : 99
                )
            } else {
                let resolvedInterval = useCustomTimelineInterval
                    ? timelineInterval
                    : (mood == .idle ? 0.033 : nil)
                TimelineView(.animation(minimumInterval: resolvedInterval, paused: isPaused)) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    let pokeOrigin = sharedLastPokeTime ?? localLastPokeTime
                    let moodOrigin = sharedLastMoodCameoTime ?? localLastMoodCameoTime
                    let doneOrigin = sharedLastDoneEnteredTime ?? localLastDoneEnteredTime
                    canvasView(
                        time: now,
                        pokeAge: now - pokeOrigin,
                        moodCameoAge: now - moodOrigin,
                        doneAge: now - doneOrigin
                    )
                }
            }
        }
        .frame(width: effectiveWidth, height: size)
        .onChange(of: pokeNonce) { _, _ in
            if sharedLastPokeTime == nil {
                localLastPokeTime = Date().timeIntervalSinceReferenceDate
            }
        }
        .onChange(of: mood) { oldMood, newMood in
            if oldMood != newMood {
                let now = Date().timeIntervalSinceReferenceDate
                if sharedLastMoodCameoTime == nil && isCompactStage && (newMood == .attention || newMood == .done) {
                    localLastMoodCameoTime = now
                }
                if sharedLastDoneEnteredTime == nil && newMood == .done {
                    localLastDoneEnteredTime = now
                }
            }
        }
    }

    private enum CameoAction {
        case moodPose
        case coffeeSip
        case thinking
        case pourOver
        case coding
        case napStartle
        case musicVibe
        case stretchRefresh
    }

    private struct CameoState {
        let alpha: Double
        let entryProgress: Double
        let exitProgress: Double
        let localProgress: Double
        let isClickSummoned: Bool
        let action: CameoAction
    }

    private static func smoothstep(_ t: Double) -> Double {
        let x = min(1, max(0, t))
        return x * x * (3.0 - 2.0 * x)
    }

    /// Restrained Apple-like underdamped spring curve (`0 -> ~1.06 -> 1.0`) for tactile cameo pop-in.
    private static func springEntryScale(_ progress: Double) -> CGFloat {
        let p = min(1, max(0, progress))
        if p >= 1 { return 1.0 }
        let damped = 1.0 - exp(-6.8 * p) * cos(p * 8.4)
        return CGFloat(0.74 + 0.26 * damped)
    }

    private func evaluateCameo(time: Double, pokeAge: Double, moodCameoAge: Double, w: CGFloat, s: CGFloat) -> CameoState {
        func buildState(
            age: Double,
            duration: Double,
            fadeIn: Double,
            fadeOut: Double,
            isClick: Bool,
            action: CameoAction
        ) -> CameoState? {
            guard age >= 0 && age < duration else { return nil }
            let entry = min(1.0, age / max(0.01, fadeIn))
            let exit = age > (duration - fadeOut)
                ? min(1.0, max(0.0, (age - (duration - fadeOut)) / max(0.01, fadeOut)))
                : 0.0
            let alpha: Double
            if age < fadeIn {
                alpha = Self.smoothstep(entry)
            } else if exit > 0 {
                alpha = 1.0 - Self.smoothstep(exit)
            } else {
                alpha = 1.0
            }
            guard alpha > 0.008 else { return nil }
            return CameoState(
                alpha: alpha,
                entryProgress: entry,
                exitProgress: exit,
                localProgress: min(1, max(0, age / duration)),
                isClickSummoned: isClick,
                action: action
            )
        }

        if forceEasterEgg {
            let action: CameoAction
            let progress: Double
            if isCompactStage && mood == .working {
                action = .pourOver
                progress = 0.62
            } else if !isCompactStage && pokeNonce > 0 {
                let slot = ((pokeNonce - 1) % 7) + 1
                switch slot {
                case 1: (action, progress) = (.coffeeSip, 0.56)
                case 2: (action, progress) = (.thinking, 0.62)
                case 3: (action, progress) = (.pourOver, 0.62)
                case 4: (action, progress) = (.coding, 0.62)
                case 5: (action, progress) = (.musicVibe, 0.58)
                case 6: (action, progress) = (.stretchRefresh, 0.36)
                default: (action, progress) = (.napStartle, 0.84)
                }
            } else {
                switch mood {
                case .idle: (action, progress) = (.napStartle, 0.62)
                case .working: (action, progress) = (.pourOver, 0.62)
                case .attention: (action, progress) = (.thinking, 0.62)
                case .done: (action, progress) = (.coffeeSip, 0.56)
                }
            }
            return CameoState(
                alpha: 1.0,
                entryProgress: 1.0,
                exitProgress: 0.0,
                localProgress: progress,
                isClickSummoned: !isCompactStage,
                action: action
            )
        }

        // 1. User click-to-summon Easter Egg cycles cleanly through all 7 animated 4-frame stories:
        //    1: Coffee Sip | 2: Thinking Lightbulb | 3: Pour-Over Brew | 4: Focused Coding
        //    5: Headphones Music | 6: Big Stretch | 7: Drowsy Nap & Startle
        let clickSlot = pokeNonce <= 1 ? 1 : (((pokeNonce - 1) % 7) + 1)
        let clickAction: CameoAction = switch clickSlot {
        case 1: .coffeeSip
        case 2: .thinking
        case 3: .pourOver
        case 4: .coding
        case 5: .musicVibe
        case 6: .stretchRefresh
        default: .napStartle
        }
        if let pokeState = buildState(
            age: pokeAge,
            duration: Self.pokeCameoDuration,
            fadeIn: 0.30,
            fadeOut: 0.46,
            isClick: true,
            action: clickAction
        ) {
            return pokeState
        }

        // 2. Status-change brief greeting cameo in compact notch bar
        if isCompactStage {
            let moodGreetingAction: CameoAction = switch mood {
            case .attention: .thinking
            case .done: .coffeeSip
            case .working: .pourOver
            case .idle: .napStartle
            }
            if let moodState = buildState(
                age: moodCameoAge,
                duration: Self.moodCameoDuration,
                fadeIn: 0.32,
                fadeOut: 0.48,
                isClick: false,
                action: moodGreetingAction
            ) {
                return moodState
            }

            // 3. Occasional automatic cameo inside the left notch wing (every 48s for 5.5s)
            let cycle = Self.autoCameoCycle
            let win = Self.autoCameoWindow
            let mod = time.truncatingRemainder(dividingBy: cycle)
            let c = mod < 0 ? mod + cycle : mod
            let start = cycle - win
            if c >= start {
                let age = c - start
                let cycleIdx = abs(Int(floor(time / cycle)))
                let autoAction: CameoAction = switch mood {
                case .attention:
                    .thinking
                case .working:
                    switch cycleIdx % 3 {
                    case 0: .pourOver
                    case 1: .coding
                    default: .thinking
                    }
                case .idle:
                    switch cycleIdx % 4 {
                    case 0: .napStartle
                    case 1: .musicVibe
                    case 2: .stretchRefresh
                    default: .coffeeSip
                    }
                case .done:
                    switch cycleIdx % 4 {
                    case 0: .coffeeSip
                    case 1: .stretchRefresh
                    case 2: .musicVibe
                    default: .moodPose
                    }
                }
                if let autoState = buildState(
                    age: age,
                    duration: win,
                    fadeIn: 0.38,
                    fadeOut: 0.48,
                    isClick: false,
                    action: autoAction
                ) {
                    return autoState
                }
            }
        }

        return CameoState(
            alpha: 0,
            entryProgress: 0,
            exitProgress: 0,
            localProgress: 0,
            isClickSummoned: false,
            action: .moodPose
        )
    }

    private func canvasView(time: Double, pokeAge: Double, moodCameoAge: Double, doneAge: Double) -> some View {
        Canvas(opaque: false, rendersAsynchronously: staticTime == nil) { ctx, canvasSize in
            let s = min(canvasSize.width, canvasSize.height)
            let w = canvasSize.width
            let u = s / 36.0
            let cameo = evaluateCameo(time: time, pokeAge: pokeAge, moodCameoAge: moodCameoAge, w: w, s: s)

            // 1. Default 4-State Minimalist Apple-Grade Mouse Logo (gently settles downward as HaiYu rises)
            let logoAlpha = max(0, 1.0 - cameo.alpha * 1.25)
            if logoAlpha > 0.01 {
                ctx.drawLayer { logoCtx in
                    logoCtx.opacity = logoAlpha
                    let retreat = CGFloat(cameo.alpha)
                    let scaleDown = 1.0 - retreat * 0.20
                    let dropY = retreat * 2.4 * u
                    logoCtx.translateBy(x: w * 0.5, y: s * 0.54 + dropY)
                    logoCtx.scaleBy(x: scaleDown, y: scaleDown)
                    logoCtx.translateBy(x: -w * 0.5, y: -s * 0.54)
                    drawMinimalMouseLogo(
                        ctx: &logoCtx,
                        cx: w * 0.5,
                        cy: s * 0.55,
                        s: s,
                        t: time,
                        mood: mood,
                        doneAge: doneAge
                    )
                }
            }

            // 2. Occasional / Click-Summoned HaiYu Easter Egg (100% strictly inside the notch/card box!)
            if cameo.alpha > 0.01 {
                // Soft ocean-teal halo bloom during entrance
                if cameo.entryProgress > 0.02 && cameo.entryProgress < 0.98 {
                    let haloEnv = sin(cameo.entryProgress * .pi)
                    let haloR = s * CGFloat(0.32 + 0.18 * cameo.entryProgress)
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: w * 0.5 - haloR, y: s * 0.52 - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color(red: 0.42, green: 0.88, blue: 0.92).opacity(0.22 * haloEnv),
                                .clear
                            ]),
                            center: CGPoint(x: w * 0.5, y: s * 0.52),
                            startRadius: s * 0.04,
                            endRadius: haloR
                        )
                    )
                }

                let hopPop: CGFloat = cameo.isClickSummoned && pokeAge >= 0 && pokeAge < 0.58
                    ? CGFloat(sin((pokeAge / 0.58) * .pi)) * 0.075
                    : 0
                let entryScale = Self.springEntryScale(cameo.entryProgress)
                let exitScale = CGFloat(1.0 - 0.16 * Self.smoothstep(cameo.exitProgress))
                let combinedScale = entryScale * exitScale
                let entryRiseY = CGFloat((1.0 - Self.smoothstep(cameo.entryProgress)) * 3.0) * u
                let exitDropY = CGFloat(Self.smoothstep(cameo.exitProgress) * 2.2) * u

                ctx.drawLayer { petCtx in
                    petCtx.opacity = cameo.alpha
                    petCtx.translateBy(x: w * 0.5, y: s * 0.54 + entryRiseY + exitDropY)
                    petCtx.scaleBy(x: combinedScale, y: combinedScale)
                    petCtx.translateBy(x: -w * 0.5, y: -s * 0.54)
                    drawHaiYuCameo(
                        ctx: &petCtx,
                        w: w,
                        s: s,
                        t: time,
                        mood: mood,
                        cameo: cameo,
                        pokeHop: hopPop
                    )
                }
            }
        }
    }

    // MARK: - 4-State Minimalist Pure-White Wireless Mouse Logo

    private func drawMinimalMouseLogo(
        ctx: inout GraphicsContext,
        cx: CGFloat,
        cy: CGFloat,
        s: CGFloat,
        t: Double,
        mood: IslandMood,
        doneAge: Double
    ) {
        let u = s / 36.0 // normalized unit scale (1.0 at 36pt)

        // Restrained physical motion per mood (exact ZhiIsle cadence)
        var rattleRad: Double = 0
        var rattleX: CGFloat = 0
        var bobY: CGFloat = 0
        switch mood {
        case .idle:
            bobY = 0
        case .working:
            bobY = CGFloat(sin(t * 2.1)) * 0.45 * u
        case .attention:
            let c = t.truncatingRemainder(dividingBy: 2.4)
            let pos = c < 0 ? c + 2.4 : c
            if pos < 0.36 {
                let env = sin((pos / 0.36) * .pi)
                rattleRad = sin(pos * 42.0) * 0.055 * env
                rattleX = CGFloat(sin(pos * 42.0) * env) * 0.8 * u
            }
        case .done:
            bobY = CGFloat(sin(t * 2.3)) * 0.55 * u
        }

        // Soft diffused mood backlight behind the pure-white sculpted mouse
        let idleBreath = 0.045 + 0.025 * (0.5 + 0.5 * sin(t * 0.78))
        let glowColor: Color = switch mood {
        case .idle: Color.white.opacity(idleBreath)
        case .working: Color(red: 1.0, green: 0.86, blue: 0.58).opacity(0.17)
        case .attention: Color(red: 1.0, green: 0.38, blue: 0.40).opacity(0.22)
        case .done: Color(red: 0.30, green: 0.88, blue: 0.62).opacity(0.20)
        }
        let glowR = s * 0.45
        ctx.fill(
            Path(ellipseIn: CGRect(x: cx - glowR, y: cy - glowR * 0.86, width: glowR * 2, height: glowR * 1.72)),
            with: .radialGradient(
                Gradient(colors: [glowColor, .clear]),
                center: CGPoint(x: cx, y: cy),
                startRadius: s * 0.04,
                endRadius: glowR
            )
        )

        let mouseCenter = CGPoint(x: cx + rattleX, y: cy + 1.1 * u + bobY)
        let mouseW: CGFloat = 13.6 * u
        let mouseH: CGFloat = 18.2 * u
        let topY = mouseCenter.y - mouseH * 0.5
        let botY = mouseCenter.y + mouseH * 0.5
        let splitY = topY + 7.2 * u

        // Grounding minimalist desk hairline beneath mouse
        var groundLine = Path()
        groundLine.move(to: CGPoint(x: cx - 7.6 * u, y: botY + 1.55 * u))
        groundLine.addLine(to: CGPoint(x: cx + 7.6 * u, y: botY + 1.55 * u))
        ctx.stroke(
            groundLine,
            with: .color(Color.white.opacity(mood == .idle ? 0.17 : 0.32)),
            style: StrokeStyle(lineWidth: max(0.8, 1.05 * u), lineCap: .round)
        )

        let idleDim = 0.58 + 0.06 * (0.5 + 0.5 * sin(t * 0.78))

        ctx.drawLayer { mCtx in
            mCtx.translateBy(x: mouseCenter.x, y: botY)
            mCtx.rotate(by: .radians(rattleRad))
            mCtx.translateBy(x: -mouseCenter.x, y: -botY)

            // 1. Pure-white sculpted ergonomic mouse shell
            let bodyRect = CGRect(x: mouseCenter.x - mouseW * 0.5, y: topY, width: mouseW, height: mouseH)
            let bodyPath = Path(roundedRect: bodyRect, cornerRadii: RectangleCornerRadii(
                topLeading: 6.1 * u,
                bottomLeading: 6.7 * u,
                bottomTrailing: 6.7 * u,
                topTrailing: 6.1 * u
            ))
            let shellLeft: Color = (mood == .idle)
                ? Color(white: 0.75).opacity(idleDim)
                : Color(red: 0.99, green: 0.99, blue: 1.0)
            let shellRight: Color = (mood == .idle)
                ? Color(white: 0.55).opacity(idleDim)
                : Color(red: 0.85, green: 0.86, blue: 0.89)
            mCtx.fill(
                bodyPath,
                with: .linearGradient(
                    Gradient(colors: [shellLeft, shellRight]),
                    startPoint: CGPoint(x: bodyRect.minX, y: bodyRect.minY),
                    endPoint: CGPoint(x: bodyRect.maxX, y: bodyRect.maxY)
                )
            )

            // 2. Interior details clipped cleanly to the mouse shell
            mCtx.drawLayer { innerCtx in
                innerCtx.clip(to: bodyPath)

                // Soft cylindrical left-side specular sheen on glossy white shell
                let sheenRect = CGRect(x: bodyRect.minX + 1.5 * u, y: topY, width: 2.1 * u, height: mouseH)
                innerCtx.fill(Path(sheenRect), with: .color(Color.white.opacity(mood == .idle ? 0.10 : 0.38)))

                // Active left-click button semantic micro-tint (working amber tap / attention coral flash)
                if mood == .working {
                    let clickGlow = 0.10 + 0.12 * (0.5 + 0.5 * sin(t * 3.4))
                    let leftBtnRect = CGRect(x: bodyRect.minX, y: topY, width: mouseW * 0.5, height: splitY - topY + 0.6 * u)
                    innerCtx.fill(Path(leftBtnRect), with: .color(Color(red: 1.0, green: 0.78, blue: 0.36).opacity(clickGlow)))
                } else if mood == .attention {
                    let alertGlow = 0.14 + 0.12 * (0.5 + 0.5 * sin(t * 5.0))
                    let leftBtnRect = CGRect(x: bodyRect.minX, y: topY, width: mouseW * 0.5, height: splitY - topY + 0.6 * u)
                    innerCtx.fill(Path(leftBtnRect), with: .color(Color(red: 1.0, green: 0.38, blue: 0.40).opacity(alertGlow)))
                }

                // Refined dark T-split seam dividing Left-Click, Right-Click & Palm Rest
                let seamColor = Color(red: 0.15, green: 0.16, blue: 0.19).opacity(mood == .idle ? 0.62 : 0.84)
                var hSplit = Path()
                hSplit.move(to: CGPoint(x: bodyRect.minX - 0.5 * u, y: splitY))
                hSplit.addQuadCurve(
                    to: CGPoint(x: bodyRect.maxX + 0.5 * u, y: splitY),
                    control: CGPoint(x: mouseCenter.x, y: splitY + 1.15 * u)
                )
                innerCtx.stroke(hSplit, with: .color(seamColor), style: StrokeStyle(lineWidth: max(0.75, 0.98 * u)))

                var vSplit = Path()
                vSplit.move(to: CGPoint(x: mouseCenter.x, y: topY - 0.5 * u))
                vSplit.addLine(to: CGPoint(x: mouseCenter.x, y: splitY + 0.55 * u))
                innerCtx.stroke(vSplit, with: .color(seamColor), style: StrokeStyle(lineWidth: max(0.75, 0.98 * u)))

                // Matte dark recessed center scroll-wheel housing + semantic status scroll wheel
                let wheelHousingW = 3.0 * u
                let wheelHousingH = 5.1 * u
                let wheelCy = topY + 4.1 * u
                let housingRect = CGRect(
                    x: mouseCenter.x - wheelHousingW * 0.5,
                    y: wheelCy - wheelHousingH * 0.5,
                    width: wheelHousingW,
                    height: wheelHousingH
                )
                innerCtx.fill(
                    Path(roundedRect: housingRect, cornerRadius: wheelHousingW * 0.5),
                    with: .color(Color(red: 0.14, green: 0.15, blue: 0.18).opacity(mood == .idle ? 0.78 : 0.96))
                )

                let wheelW = 1.72 * u
                let wheelH = 3.65 * u
                let wheelRect = CGRect(
                    x: mouseCenter.x - wheelW * 0.5,
                    y: wheelCy - wheelH * 0.5,
                    width: wheelW,
                    height: wheelH
                )
                let wheelColor: Color = switch mood {
                case .idle: Color.white.opacity(0.30)
                case .working: Color(red: 0.98, green: 0.78, blue: 0.42)
                case .attention: Color(red: 1.0, green: 0.40, blue: 0.42)
                case .done: Color(red: 0.32, green: 0.92, blue: 0.64)
                }
                if mood != .idle {
                    let glowWheelRect = wheelRect.insetBy(dx: -1.15 * u, dy: -1.0 * u)
                    innerCtx.fill(
                        Path(roundedRect: glowWheelRect, cornerRadius: glowWheelRect.width * 0.5),
                        with: .color(wheelColor.opacity(0.24))
                    )
                }
                innerCtx.fill(
                    Path(roundedRect: wheelRect, cornerRadius: wheelW * 0.5),
                    with: .color(wheelColor)
                )

                // Live animated scrolling notch highlight on wheel during .working
                if mood == .working {
                    let scrollPos = (t * 1.1).truncatingRemainder(dividingBy: 1.0)
                    let normPos = scrollPos < 0 ? scrollPos + 1.0 : scrollPos
                    let tickY = wheelRect.minY + 0.55 * u + CGFloat(normPos) * (wheelRect.height - 1.1 * u)
                    let tickRect = CGRect(x: mouseCenter.x - 0.52 * u, y: tickY - 0.38 * u, width: 1.04 * u, height: 0.76 * u)
                    innerCtx.fill(
                        Path(roundedRect: tickRect, cornerRadius: 0.38 * u),
                        with: .color(Color.white.opacity(0.88))
                    )
                }

                // Subtle status emblem dot centered cleanly in lower palm rest (mirrors ZhiIsle sleeve dot!)
                let palmY = splitY + (botY - splitY) * 0.52
                let dotPulse: CGFloat = (mood == .working || mood == .attention)
                    ? CGFloat(1.0 + 0.09 * sin(t * (mood == .attention ? 5.0 : 3.0)))
                    : 1.0
                let palmDotR = 1.25 * u * dotPulse
                let palmDotColor: Color = switch mood {
                case .idle: Color(white: 0.34).opacity(0.45)
                case .working: Color(red: 0.94, green: 0.70, blue: 0.28).opacity(0.86)
                case .attention: Color(red: 0.98, green: 0.38, blue: 0.40).opacity(0.92)
                case .done: Color(red: 0.24, green: 0.84, blue: 0.56).opacity(0.92)
                }
                innerCtx.fill(
                    Path(ellipseIn: CGRect(x: mouseCenter.x - palmDotR, y: palmY - palmDotR, width: palmDotR * 2, height: palmDotR * 2)),
                    with: .color(palmDotColor)
                )

                // Restrained champagne-gold diagonal specular shimmer sweep on completion
                if mood == .done {
                    let shimmerCycle: Double = 8.5
                    let periodicPhase = (t.truncatingRemainder(dividingBy: shimmerCycle) + shimmerCycle).truncatingRemainder(dividingBy: shimmerCycle)
                    let shimmerProgress: Double?
                    if doneAge >= 0 && doneAge < 1.15 {
                        shimmerProgress = doneAge / 1.15
                    } else if periodicPhase < 1.05 {
                        shimmerProgress = periodicPhase / 1.05
                    } else {
                        shimmerProgress = nil
                    }
                    if let sp = shimmerProgress {
                        let eased = Self.smoothstep(sp)
                        let bandCenterX = (bodyRect.minX - mouseW * 0.55) + CGFloat(eased) * (mouseW * 2.1)
                        let bandW = mouseW * 0.42
                        var sheen = Path()
                        sheen.move(to: CGPoint(x: bandCenterX - bandW * 0.5 + 3.0 * u, y: topY))
                        sheen.addLine(to: CGPoint(x: bandCenterX + bandW * 0.5 + 3.0 * u, y: topY))
                        sheen.addLine(to: CGPoint(x: bandCenterX + bandW * 0.5 - 3.0 * u, y: botY))
                        sheen.addLine(to: CGPoint(x: bandCenterX - bandW * 0.5 - 3.0 * u, y: botY))
                        sheen.closeSubpath()
                        let sheenAlpha = 0.42 * sin(sp * .pi)
                        innerCtx.fill(
                            sheen,
                            with: .linearGradient(
                                Gradient(colors: [
                                    .clear,
                                    Color(red: 1.0, green: 0.97, blue: 0.86).opacity(sheenAlpha),
                                    .clear
                                ]),
                                startPoint: CGPoint(x: bandCenterX - bandW * 0.6, y: topY),
                                endPoint: CGPoint(x: bandCenterX + bandW * 0.6, y: botY)
                            )
                        )
                    }
                }
            }
        }

        // State-specific minimalist accents above/around the mouse
        switch mood {
        case .idle:
            break

        case .working:
            // 2 silky expanding wireless/click wave arcs radiating gracefully above the mouse nose (0 -> peak -> 0, zero flicker)
            for idx in 0..<2 {
                let rawRise = (t * 0.58 + Double(idx) * 0.5).truncatingRemainder(dividingBy: 1.0)
                let rise = rawRise < 0 ? rawRise + 1.0 : rawRise
                let bell = pow(sin(rise * .pi), 1.35)
                let alpha = bell * 0.72
                if alpha > 0.02 {
                    let r = (3.4 + CGFloat(rise) * 4.4) * u
                    let arcCenter = CGPoint(x: mouseCenter.x, y: topY + 1.2 * u)
                    var wave = Path()
                    wave.addArc(
                        center: arcCenter,
                        radius: r,
                        startAngle: .degrees(-136),
                        endAngle: .degrees(-44),
                        clockwise: false
                    )
                    ctx.stroke(
                        wave,
                        with: .color(Color(red: 1.0, green: 0.88, blue: 0.62).opacity(alpha)),
                        style: StrokeStyle(lineWidth: max(0.85, 1.15 * u), lineCap: .round)
                    )
                }
            }

        case .attention:
            // Apple-style heartbeat coral dot with soft expanding radar ring at top-right shoulder
            let dotCenter = CGPoint(x: mouseCenter.x + mouseW * 0.54, y: topY + 0.6 * u)
            let beatCycle = (t.truncatingRemainder(dividingBy: 1.65) + 1.65).truncatingRemainder(dividingBy: 1.65) / 1.65
            let pulseBump: Double = beatCycle < 0.22
                ? sin((beatCycle / 0.22) * .pi) * 0.16
                : (beatCycle >= 0.28 && beatCycle < 0.48 ? sin(((beatCycle - 0.28) / 0.20) * .pi) * 0.10 : 0)
            let dotR = 2.45 * u * CGFloat(1.0 + pulseBump)

            let ringR = dotR * CGFloat(1.0 + beatCycle * 2.15)
            let ringAlpha = pow(max(0, 1.0 - beatCycle), 1.85) * 0.46
            if ringAlpha > 0.02 {
                ctx.stroke(
                    Path(ellipseIn: CGRect(x: dotCenter.x - ringR, y: dotCenter.y - ringR, width: ringR * 2, height: ringR * 2)),
                    with: .color(Color(red: 1.0, green: 0.36, blue: 0.38).opacity(ringAlpha)),
                    style: StrokeStyle(lineWidth: max(0.75, 0.98 * u))
                )
            }

            ctx.fill(
                Path(ellipseIn: CGRect(x: dotCenter.x - dotR * 1.85, y: dotCenter.y - dotR * 1.85, width: dotR * 3.7, height: dotR * 3.7)),
                with: .color(Color(red: 1.0, green: 0.34, blue: 0.36).opacity(0.24))
            )
            ctx.fill(
                Path(ellipseIn: CGRect(x: dotCenter.x - dotR, y: dotCenter.y - dotR, width: dotR * 2, height: dotR * 2)),
                with: .color(Color(red: 1.0, green: 0.36, blue: 0.38))
            )

        case .done:
            // 2 crisp twinkling completion sparkles flanking the mouse nose
            drawMiniStar(ctx: &ctx, center: CGPoint(x: mouseCenter.x - 8.6 * u, y: topY - 1.4 * u), radius: 2.5 * u, color: Color(red: 1.0, green: 0.88, blue: 0.52), t: t * 1.05)
            drawMiniStar(ctx: &ctx, center: CGPoint(x: mouseCenter.x + 8.8 * u, y: topY - 2.6 * u), radius: 2.3 * u, color: Color(red: 0.32, green: 0.90, blue: 0.64), t: t * 1.05 + 1.4)
        }
    }

    // MARK: - HaiYu Hidden Easter Egg Cameo (Strictly Inside Box!)

    private func drawHaiYuCameo(
        ctx: inout GraphicsContext,
        w: CGFloat,
        s: CGFloat,
        t: Double,
        mood: IslandMood,
        cameo: CameoState,
        pokeHop: CGFloat
    ) {
        guard let baseSprite = CompanionSpriteStore.haiyuSprites[mood] ?? CompanionSpriteStore.haiyuSprites[.done] else { return }
        let actions = CompanionSpriteStore.haiyuActions

        var sprite: NSImage = baseSprite
        var nextSprite: NSImage? = nil
        var blend: Double = 0
        let offsetX: CGFloat = 0
        var offsetY: CGFloat = -pokeHop * s
        var scaleX: CGFloat = 1.0
        var scaleY: CGFloat = 1.0
        var tiltRad: Double = 0
        let flipX: CGFloat = 1.0

        if cameo.action == .coffeeSip && actions.dance.count >= 4 {
            // Cozy 4-frame coffee-sipping sequence:
            // 0.00..0.24 Hold steaming mug -> 0.24..0.44 Raise mug -> 0.44..0.72 Sip blissfully (^ ^) -> 0.72..1.00 Satisfied smile + sparkles
            let p = cameo.localProgress
            let sipFrames = actions.dance
            if p < 0.24 {
                sprite = sipFrames[0]
                if p > 0.18 {
                    nextSprite = sipFrames[1]
                    blend = (p - 0.18) / 0.06
                }
                let breath = CGFloat(sin(t * 2.2))
                offsetY += breath * s * 0.008
                tiltRad = sin(t * 1.6) * 0.012
            } else if p < 0.44 {
                sprite = sipFrames[1]
                if p > 0.38 {
                    nextSprite = sipFrames[2]
                    blend = (p - 0.38) / 0.06
                }
                let lift = CGFloat(Self.smoothstep((p - 0.24) / 0.20))
                offsetY -= lift * s * 0.010
                tiltRad = -0.016 * Double(lift)
            } else if p < 0.72 {
                sprite = sipFrames[2]
                if p > 0.65 {
                    nextSprite = sipFrames[3]
                    blend = (p - 0.65) / 0.07
                }
                let sipSway = sin((p - 0.44) / 0.28 * .pi)
                offsetY -= CGFloat(sipSway) * s * 0.012
                scaleX = 1.0 + CGFloat(sipSway) * 0.012
                scaleY = 1.0 - CGFloat(sipSway) * 0.010
                tiltRad = -0.022 * sipSway
            } else {
                sprite = sipFrames[3]
                let glowP = min(1.0, (p - 0.72) / 0.28)
                let happySettle = sin(glowP * .pi)
                offsetY -= CGFloat(happySettle) * s * 0.012
                tiltRad = 0.018 * happySettle
            }
        } else if cameo.action == .thinking && actions.think.count >= 4 {
            // Thoughtful 4-frame eureka sequence:
            // 0.00..0.26 Ponder (3 thought dots) -> 0.26..0.50 Push up glasses -> 0.50..0.78 Eureka lightbulb -> 0.78..1.00 Confident smile + sparkles
            let p = cameo.localProgress
            let thinkFrames = actions.think
            if p < 0.26 {
                sprite = thinkFrames[0]
                if p > 0.20 {
                    nextSprite = thinkFrames[1]
                    blend = (p - 0.20) / 0.06
                }
                let ponderP = min(1.0, p / 0.26)
                offsetY += CGFloat(sin(t * 2.0)) * s * 0.007
                tiltRad = -0.016 * sin(ponderP * .pi)
            } else if p < 0.50 {
                sprite = thinkFrames[1]
                if p > 0.44 {
                    nextSprite = thinkFrames[2]
                    blend = (p - 0.44) / 0.06
                }
                let pushP = Self.smoothstep((p - 0.26) / 0.24)
                let lift = sin(pushP * .pi)
                offsetY -= CGFloat(lift) * s * 0.012
                tiltRad = 0.014 * lift
            } else if p < 0.78 {
                sprite = thinkFrames[2]
                if p > 0.71 {
                    nextSprite = thinkFrames[3]
                    blend = (p - 0.71) / 0.07
                }
                let ideaP = min(1.0, (p - 0.50) / 0.28)
                let pop = sin(min(1.0, ideaP / 0.55) * .pi)
                offsetY -= CGFloat(pop) * s * 0.022
                scaleX = 1.0 - CGFloat(pop) * 0.014
                scaleY = 1.0 + CGFloat(pop) * 0.022
                tiltRad = -0.020 * pop
            } else {
                sprite = thinkFrames[3]
                let settleP = min(1.0, (p - 0.78) / 0.22)
                let nod = sin(settleP * .pi)
                offsetY -= CGFloat(nod) * s * 0.010
                tiltRad = 0.014 * nod
            }
        } else if cameo.action == .pourOver && actions.pour.count >= 4 {
            // Artisan pour-over brewing sequence:
            // 0.00..0.24 Poised kettle & V60 -> 0.24..0.52 Pour thin stream -> 0.52..0.78 Blooming aroma (^ ^) -> 0.78..1.00 Proud steaming mug + sparkles
            let p = cameo.localProgress
            let frames = actions.pour
            if p < 0.24 {
                sprite = frames[0]
                if p > 0.18 {
                    nextSprite = frames[1]
                    blend = (p - 0.18) / 0.06
                }
                offsetY += CGFloat(sin(t * 2.1)) * s * 0.007
            } else if p < 0.52 {
                sprite = frames[1]
                if p > 0.45 {
                    nextSprite = frames[2]
                    blend = (p - 0.45) / 0.07
                }
                let pourSway = sin(t * 4.2)
                offsetY -= CGFloat(abs(pourSway)) * s * 0.008
                tiltRad = 0.014 * pourSway
            } else if p < 0.78 {
                sprite = frames[2]
                if p > 0.71 {
                    nextSprite = frames[3]
                    blend = (p - 0.71) / 0.07
                }
                let bloomP = sin((p - 0.52) / 0.26 * .pi)
                offsetY -= CGFloat(bloomP) * s * 0.011
                tiltRad = -0.015 * bloomP
            } else {
                sprite = frames[3]
                let proudP = min(1.0, (p - 0.78) / 0.22)
                let pop = sin(proudP * .pi)
                offsetY -= CGFloat(pop) * s * 0.016
                tiltRad = 0.016 * pop
            }
        } else if cameo.action == .coding && actions.code.count >= 4 {
            // Focused MacBook coding sequence:
            // 0.00..0.22 Poised over laptop -> 0.22..0.50 Typing </> -> 0.50..0.76 Deep flow { } -> 0.76..1.00 Enter press + green check
            let p = cameo.localProgress
            let frames = actions.code
            if p < 0.22 {
                sprite = frames[0]
                if p > 0.17 {
                    nextSprite = frames[1]
                    blend = (p - 0.17) / 0.05
                }
                offsetY += CGFloat(sin(t * 2.2)) * s * 0.006
            } else if p < 0.50 {
                sprite = frames[1]
                if p > 0.44 {
                    nextSprite = frames[2]
                    blend = (p - 0.44) / 0.06
                }
                let tap = CGFloat(abs(sin(t * 8.5)))
                offsetY -= tap * s * 0.009
                tiltRad = sin(t * 3.8) * 0.010
            } else if p < 0.76 {
                sprite = frames[2]
                if p > 0.70 {
                    nextSprite = frames[3]
                    blend = (p - 0.70) / 0.06
                }
                let fastTap = CGFloat(abs(sin(t * 11.0)))
                offsetY -= fastTap * s * 0.011
                tiltRad = 0.015 + sin(t * 5.0) * 0.010
            } else {
                sprite = frames[3]
                let doneP = min(1.0, (p - 0.76) / 0.24)
                let hop = sin(min(1.0, doneP / 0.55) * .pi)
                offsetY -= CGFloat(hop) * s * 0.018
                scaleY = 1.0 + CGFloat(hop) * 0.016
                tiltRad = -0.014 * hop
            }
        } else if cameo.action == .napStartle && actions.nap.count >= 4 {
            // Comedic drowsy nod-off & startled glasses-straighten wake-up:
            // 0.00..0.26 Polite yawn -> 0.26..0.52 Nodding forward -> 0.52..0.74 Sleepy zZ -> 0.74..1.00 Startled awake (!)
            let p = cameo.localProgress
            let frames = actions.nap
            if p < 0.26 {
                sprite = frames[0]
                if p > 0.20 {
                    nextSprite = frames[1]
                    blend = (p - 0.20) / 0.06
                }
                let yawn = sin(min(1.0, p / 0.26) * .pi)
                scaleY = 1.0 + CGFloat(yawn) * 0.016
                tiltRad = -0.015 * yawn
            } else if p < 0.52 {
                sprite = frames[1]
                if p > 0.46 {
                    nextSprite = frames[2]
                    blend = (p - 0.46) / 0.06
                }
                let droop = Self.smoothstep((p - 0.26) / 0.26)
                offsetY += CGFloat(droop) * s * 0.011
                tiltRad = 0.022 * droop
            } else if p < 0.74 {
                sprite = frames[2]
                if p > 0.70 {
                    nextSprite = frames[3]
                    blend = (p - 0.70) / 0.04
                }
                let sway = sin(t * 2.2)
                offsetY += CGFloat(0.012 + 0.006 * sway) * s
                tiltRad = 0.028 + 0.012 * sway
            } else {
                sprite = frames[3]
                let joltP = min(1.0, (p - 0.74) / 0.26)
                let snap = joltP < 0.45 ? sin((joltP / 0.45) * .pi) : 0
                offsetY -= CGFloat(snap) * s * 0.034
                scaleX = 1.0 - CGFloat(snap) * 0.024
                scaleY = 1.0 + CGFloat(snap) * 0.032
                tiltRad = -0.022 * snap
            }
        } else if cameo.action == .musicVibe && actions.music.count >= 4 {
            // Chill headphones groove:
            // 0.00..0.22 Put on headphones -> 0.22..0.50 Sway left ♪ -> 0.50..0.78 Sway right ♫ -> 0.78..1.00 Relaxed beat nod
            let p = cameo.localProgress
            let frames = actions.music
            let beat = CGFloat(abs(sin(t * 4.4)))
            if p < 0.22 {
                sprite = frames[0]
                if p > 0.16 {
                    nextSprite = frames[1]
                    blend = (p - 0.16) / 0.06
                }
                offsetY -= beat * s * 0.008
            } else if p < 0.50 {
                sprite = frames[1]
                if p > 0.43 {
                    nextSprite = frames[2]
                    blend = (p - 0.43) / 0.07
                }
                let groove = sin((p - 0.22) / 0.28 * .pi)
                offsetY -= beat * s * 0.014
                tiltRad = -0.028 * groove
            } else if p < 0.78 {
                sprite = frames[2]
                if p > 0.71 {
                    nextSprite = frames[3]
                    blend = (p - 0.71) / 0.07
                }
                let groove = sin((p - 0.50) / 0.28 * .pi)
                offsetY -= beat * s * 0.014
                tiltRad = 0.028 * groove
            } else {
                sprite = frames[3]
                offsetY -= beat * s * 0.010
                tiltRad = sin(t * 4.4) * 0.014
            }
        } else if cameo.action == .stretchRefresh && actions.stretch.count >= 4 {
            // Big satisfying stretch & refresh:
            // 0.00..0.22 Lift arms -> 0.22..0.54 Full overhead stretch (^ ^ + puff) -> 0.54..0.78 Relax arms -> 0.78..1.00 Refreshed sparkles
            let p = cameo.localProgress
            let frames = actions.stretch
            if p < 0.22 {
                sprite = frames[0]
                if p > 0.16 {
                    nextSprite = frames[1]
                    blend = (p - 0.16) / 0.06
                }
                let lift = Self.smoothstep(p / 0.22)
                offsetY -= CGFloat(lift) * s * 0.008
            } else if p < 0.54 {
                sprite = frames[1]
                if p > 0.47 {
                    nextSprite = frames[2]
                    blend = (p - 0.47) / 0.07
                }
                let stretchEnv = sin((p - 0.22) / 0.32 * .pi)
                offsetY -= CGFloat(stretchEnv) * s * 0.018
                scaleX = 1.0 - CGFloat(stretchEnv) * 0.020
                scaleY = 1.0 + CGFloat(stretchEnv) * 0.036
            } else if p < 0.78 {
                sprite = frames[2]
                if p > 0.71 {
                    nextSprite = frames[3]
                    blend = (p - 0.71) / 0.07
                }
                let sigh = sin((p - 0.54) / 0.24 * .pi)
                offsetY += CGFloat(sigh) * s * 0.008
                tiltRad = 0.012 * sigh
            } else {
                sprite = frames[3]
                let freshP = min(1.0, (p - 0.78) / 0.22)
                let bounce = sin(freshP * .pi)
                offsetY -= CGFloat(bounce) * s * 0.014
                tiltRad = -0.014 * bounce
            }
        } else {
            // Calm, authentic matching mood pose (sleeping / laptop / lightbulb thinking / coffee peace sign)
            switch mood {
            case .idle:
                let breath = CGFloat(sin(t * 1.9))
                offsetY += breath * s * 0.012
                scaleX = 1.0 + breath * 0.016
                scaleY = 1.0 - breath * 0.015
            case .working:
                let tap = CGFloat(abs(sin(t * 5.0)))
                offsetY -= tap * s * 0.014
                tiltRad = sin(t * 2.5) * 0.018
            case .attention:
                let nod = CGFloat(abs(sin(t * 3.0)))
                offsetY -= nod * s * 0.024
                tiltRad = sin(t * 3.0) * 0.026
            case .done:
                let bounce = CGFloat(abs(sin(t * 3.6)))
                offsetY -= bounce * s * 0.020
                tiltRad = sin(t * 1.9) * 0.026
            }
        }

        let cx = w * 0.5 + offsetX
        let cy = s * 0.54 + offsetY
        let drawSide = s * (isCompactStage ? 1.06 : 1.04)

        CompanionSpriteStore.drawFluidSprite(
            ctx: &ctx,
            sprite: sprite,
            nextSprite: nextSprite,
            blend: blend,
            center: CGPoint(x: cx, y: cy),
            drawSide: drawSide,
            scaleX: scaleX,
            scaleY: scaleY,
            tiltRad: tiltRad,
            flipX: flipX
        )
    }

    private func drawMiniStar(ctx: inout GraphicsContext, center: CGPoint, radius: CGFloat, color: Color, t: Double) {
        let twinkle = CGFloat(0.65 + 0.35 * sin(t * 4.0))
        let r = radius * twinkle
        let inner = r * 0.28
        var star = Path()
        star.move(to: CGPoint(x: center.x, y: center.y - r))
        star.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + inner, y: center.y - inner))
        star.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x + inner, y: center.y + inner))
        star.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - inner, y: center.y + inner))
        star.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x - inner, y: center.y - inner))
        star.closeSubpath()
        ctx.fill(star, with: .color(color.opacity(0.90)))
    }
}
