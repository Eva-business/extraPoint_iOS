import SwiftUI

// MARK: - Irregular egg white shape
struct EggWhiteShape: Shape {
    var roughness: CGFloat = 0.12
    var bumps: CGFloat = 9
    var seed: CGFloat = 1.0

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let baseR = min(rect.width, rect.height) * 0.48

        var p = Path()
        let steps = 240

        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let a = t * .pi * 2

            // Edge wobble
            let wobble1 = sin(a * bumps + seed) * roughness
            let wobble2 = cos(a * (bumps * 0.6) + seed * 2.3) * (roughness * 0.6)
            let r = baseR * (1 + wobble1 + wobble2)

            let x = center.x + cos(a) * r
            let y = center.y + sin(a) * r * 0.92
            let pt = CGPoint(x: x, y: y)

            if i == 0 { p.move(to: pt) }
            else { p.addLine(to: pt) }
        }

        p.closeSubpath()
        return p
    }
}

// MARK: - Deterministic random
struct LCRandom {
    private var state: UInt64
    init(seed: UInt64) { self.state = seed &* 6364136223846793005 &+ 1 }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1
        return state
    }

    mutating func nextCGFloat(_ min: CGFloat, _ max: CGFloat) -> CGFloat {
        let v = Double(next() % 10_000) / 10_000.0
        return min + CGFloat(v) * (max - min)
    }
}

// MARK: - Background effects
struct BackgroundEffectView: View {
    let isHappy: Bool
    let centerInView: CGPoint
    let seed: UInt64

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                if isHappy {
                    drawRays(context: &context, size: size, time: t)
                } else {
                    drawRain(context: &context, size: size, time: t)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func drawRays(context: inout GraphicsContext, size: CGSize, time t: TimeInterval) {
        var rng = LCRandom(seed: seed ^ 0xA11CEB0B)
        let count = 26

        for _ in 0..<count {
            let angle = rng.nextCGFloat(0, .pi * 2)
            let baseLen = rng.nextCGFloat(220, 520)
            let width = rng.nextCGFloat(2, 7)
            let phase = rng.nextCGFloat(0, .pi * 2)
            let wobble = 0.55 + 0.45 * sin(CGFloat(t) * rng.nextCGFloat(1.2, 2.4) + phase)

            let len = baseLen * wobble
            let start = centerInView
            let end = CGPoint(x: start.x + cos(angle) * len, y: start.y + sin(angle) * len)

            var path = Path()
            path.move(to: start)
            path.addLine(to: end)

            let alpha = 0.12 + 0.22 * Double(wobble)
            context.stroke(path, with: .color(Color.yellow.opacity(alpha)),
                           style: StrokeStyle(lineWidth: width, lineCap: .round))

            let glowAlpha = 0.06 + 0.12 * Double(wobble)
            context.stroke(path, with: .color(Color.orange.opacity(glowAlpha)),
                           style: StrokeStyle(lineWidth: width * 2.3, lineCap: .round))
        }

        var rng2 = LCRandom(seed: seed ^ 0x51A51A51)
        for _ in 0..<24 {
            let x = rng2.nextCGFloat(0, size.width)
            let y = rng2.nextCGFloat(0, size.height)
            let r = rng2.nextCGFloat(1, 3)
            let flicker = 0.15 + 0.35 * abs(sin(CGFloat(t) * rng2.nextCGFloat(1.5, 3.2) + rng2.nextCGFloat(0, 6.28)))
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)),
                         with: .color(Color.yellow.opacity(Double(flicker) * 0.35)))
        }
    }

    private func drawRain(context: inout GraphicsContext, size: CGSize, time t: TimeInterval) {
        var rng = LCRandom(seed: seed ^ 0xD00DCAFE)
        let dropCount = 70

        for i in 0..<dropCount {
            let x = rng.nextCGFloat(0, size.width)
            let speed = rng.nextCGFloat(120, 420)
            let length = rng.nextCGFloat(18, 44)
            let thickness = rng.nextCGFloat(2, 6)
            let drift = rng.nextCGFloat(-20, 20)
            let phase = rng.nextCGFloat(0, 10_000)

            let y = CGFloat((t * Double(speed) + Double(phase)).truncatingRemainder(dividingBy: Double(size.height + 120))) - 80
            let wobble = sin(CGFloat(t) * rng.nextCGFloat(1.2, 2.2) + CGFloat(i)) * rng.nextCGFloat(0, 10)
            let xx = x + drift + wobble

            let top = CGPoint(x: xx, y: y)
            let bottom = CGPoint(x: xx + rng.nextCGFloat(-6, 6), y: y + length)

            let bulge = rng.nextCGFloat(4, 10)
            let left = CGPoint(x: xx - bulge, y: y + rng.nextCGFloat(4, 10))
            let right = CGPoint(x: xx + bulge, y: y + rng.nextCGFloat(4, 10))

            var p = Path()
            p.move(to: top)
            p.addQuadCurve(to: bottom, control: left)
            p.addQuadCurve(to: top, control: right)
            p.closeSubpath()

            let alpha = 0.08 + 0.12 * abs(sin(CGFloat(t) * 1.7 + CGFloat(i)))
            context.fill(p, with: .color(Color.blue.opacity(Double(alpha))))

            var streak = Path()
            streak.move(to: CGPoint(x: xx, y: y - 8))
            streak.addLine(to: CGPoint(x: xx, y: y + length + 10))
            context.stroke(streak, with: .color(Color.blue.opacity(0.08)),
                           style: StrokeStyle(lineWidth: thickness, lineCap: .round))
        }
    }
}

// MARK: - Main
struct ContentView: View {

    @State private var isHappy = true
    @State private var seed: UInt64 = 0x12345678ABCDEF00

    var body: some View {
        GeometryReader { geo in
            let screenCenter = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

            ZStack {
                Color.white.ignoresSafeArea()

                BackgroundEffectView(
                    isHappy: isHappy,
                    centerInView: screenCenter,
                    seed: seed
                )

                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    
                    // ✅ 慢慢旋轉（蛋白為主）
                    let rotation = Angle(degrees: (t * 6).truncatingRemainder(dividingBy: 360)) // 6°/sec

                    let tt = timeline.date.timeIntervalSinceReferenceDate
                    
                    // ✅ 不規則形狀緩慢變化（seed/roughness/bumps 隨時間微動）
                    let seedF = CGFloat(t) * 0.9
                    let rough = 0.12 + 0.05 * abs(sin(CGFloat(t) * 0.35))     // 0.12 ~ 0.17
                    let bumps = 9 + 2 * abs(sin(CGFloat(t) * 0.22))           // 9 ~ 11
                    eggView(
                        roughness: rough,
                        bumps: bumps,
                        seed: seedF,
                        rotation: rotation
                    )
                    .frame(width: 320, height: 260)
                    .position(x: screenCenter.x, y: screenCenter.y)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        seed &+= 0x9E3779B97F4A7C15
                        withAnimation(.easeInOut(duration: 0.28)) {
                            isHappy.toggle()
                        }
                    }
                }
                .overlay(alignment: .bottom) {
                    TimelineView(.animation) { timeline in
                        let tt = timeline.date.timeIntervalSinceReferenceDate
                        emotionText
                            .offset(y: sin(tt * 1.2) * 4)   // 漂浮感
                            .padding(.bottom, 40)           // 離底部距離
                    }
                }

            }
        }
    }

    // egg + face (蛋白旋轉 & 形狀變形；臉不跟著轉：用 counter-rotation 抵消)
    private func eggView(roughness: CGFloat, bumps: CGFloat, seed: CGFloat, rotation: Angle) -> some View {
        ZStack {
            let egg = EggWhiteShape(roughness: roughness, bumps: bumps, seed: seed)

            // 蛋白（旋轉）
            ZStack {
                egg
                    .fill(Color.white)
                    .shadow(radius: 8, y: 6)

                egg
                    .stroke(Color.brown.opacity(0.35), lineWidth: 18)
                    .blur(radius: 10)
                    .clipShape(egg)
                    .opacity(0.9)
            }
            .rotationEffect(rotation)

            // 蛋黃（跟著蛋白轉比較自然）
            yolk
                .rotationEffect(rotation)

            // 表情（不跟著轉，看起來更像貼紙臉）
            faceOverlay
                .rotationEffect(-rotation)
        }
    }

    private var yolk: some View {
        ZStack {
            Circle()
                .fill(Color.yellow)
                .frame(width: 125, height: 125)
                .shadow(radius: 3, y: 2)

            Circle()
                .fill(Color.white.opacity(0.25))
                .frame(width: 32, height: 32)
                .offset(x: -18, y: -18)
        }
        .offset(y: -6)
    }

    // MARK: - Face overlay (kept)
    private var faceOverlay: some View {
        VStack(spacing: 10) {
            HStack(spacing: 28) { eye; eye }
                .offset(y: 16)

            ZStack {
                if isHappy {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.black)
                        .frame(width: 42, height: 6)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.black)
                        .frame(width: 42, height: 6)
                        .rotationEffect(.degrees(180))
                        .offset(y: 6)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .offset(y: 16)

            HStack(spacing: 66) { blush; blush }
                .offset(y: -10)
        }
        .offset(y: 6)
        .animation(.easeInOut(duration: 0.28), value: isHappy)
    }

    private var eye: some View {
        Group {
            if isHappy {
                Circle()
                    .fill(Color.black)
                    .frame(width: 12, height: 12)
                    .transition(.opacity)
            } else {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.black)
                    .frame(width: 14, height: 4)
                    .transition(.opacity)
            }
        }
    }

    private var blush: some View {
        Circle()
            .fill(isHappy ? Color.pink.opacity(0.35) : Color.blue.opacity(0.25))
            .frame(width: 20, height: 20)
            .transition(.opacity)
    }
    
    private var emotionText: some View {
        Text(isHappy ? "荷包蛋感到平靜" : "荷包蛋感到不快")
            .font(.system(size: 18, weight: .medium, design: .rounded))
            .foregroundColor(isHappy ? Color.orange : Color.blue)
            .opacity(0.88)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.78))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(
                        isHappy ? Color.orange.opacity(0.35) : Color.blue.opacity(0.35),
                        lineWidth: 1
                    )
            )
            .shadow(radius: 6, y: 3)
    }

}



#Preview {
    ContentView()
}
