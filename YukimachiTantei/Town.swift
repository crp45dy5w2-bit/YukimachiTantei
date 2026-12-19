import SwiftUI

/// 雪の通りと、灯りを持った探偵
enum Town {
    /// 通りを渡りきるまでの秒数と、一歩の秒数
    static let crossing = 8.4
    static let stride = 0.56
    static let street: CGFloat = 58
    static let left = 0.17, right = 0.62

    static func place(_ walk: Casebook.Walk, at date: Date) -> (x: Double, moving: Bool, t: Double) {
        guard let s = walk.start else { return (left, false, 0) }
        let t = date.timeIntervalSince(s), k = min(1, max(0, t / crossing))
        return (walk.toRight ? left + (right - left) * k : right + (left - right) * k, k < 1, t)
    }
}

struct StreetView: View {
    let walk: Casebook.Walk
    let walking: Bool
    let night: Bool

    var body: some View {
        // 止まっているあいだは描き直さない
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !walking)) { time in
            Canvas { ctx, size in draw(&ctx, size, time.date) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ now: Date) {
        let p = Town.place(walk, at: walking ? now : .distantFuture)
        let dir: CGFloat = walk.toRight ? 1 : -1
        let ground = size.height - Town.street + 24
        let x = size.width * p.x

        // 通りに積もった雪
        var snow = Path()
        snow.move(to: CGPoint(x: 0, y: size.height - Town.street + 5))
        snow.addCurve(to: CGPoint(x: size.width, y: size.height - Town.street + 2),
                      control1: CGPoint(x: size.width * 0.3, y: size.height - Town.street - 8),
                      control2: CGPoint(x: size.width * 0.65, y: size.height - Town.street + 12))
        snow.addLine(to: CGPoint(x: size.width, y: size.height))
        snow.addLine(to: CGPoint(x: 0, y: size.height))
        snow.closeSubpath()
        let top = night ? Color(red: 0.45, green: 0.51, blue: 0.67) : .white
        let low = night ? Color(red: 0.25, green: 0.30, blue: 0.44) : Color(red: 0.86, green: 0.90, blue: 0.96)
        ctx.fill(snow, with: .linearGradient(Gradient(colors: [top, low]), startPoint: CGPoint(x: 0, y: size.height - Town.street), endPoint: CGPoint(x: 0, y: size.height)))

        // 足あと
        if walk.start != nil {
            let from = size.width * (walk.toRight ? Town.left : Town.right)
            let pace = size.width * (Town.right - Town.left) / (Town.crossing / Town.stride)
            let done = Int(abs(x - from) / pace)
            for i in 0..<max(0, done) {
                let fx = from + dir * pace * (CGFloat(i) + 0.3), fy = ground + (i % 2 == 0 ? 1 : 6)
                ctx.fill(Path(ellipseIn: CGRect(x: fx - 4, y: fy - 1.6, width: 8, height: 3.4)),
                         with: .color((night ? Color(red: 0.14, green: 0.18, blue: 0.30) : Color(red: 0.55, green: 0.63, blue: 0.76)).opacity(0.55)))
            }
        }

        // 灯り
        let phase = p.moving ? p.t / Town.stride * .pi : 0
        let bob = p.moving ? abs(sin(phase)) * 1.8 : 0
        let sway = p.moving ? sin(phase) * 2 : 0
        let lamp = CGPoint(x: x + dir * (25 + sway), y: ground - 33 - bob)
        let warm = Color(red: 1, green: 0.80, blue: 0.46)
        let r: CGFloat = night ? 92 : 46
        ctx.fill(Path(ellipseIn: CGRect(x: lamp.x - r, y: lamp.y - r, width: r * 2, height: r * 2)),
                 with: .radialGradient(Gradient(colors: [warm.opacity(night ? 0.62 : 0.5), warm.opacity(0.16), warm.opacity(0)]), center: lamp, startRadius: 2, endRadius: r))

        // 探偵（影絵）
        var d = ctx
        d.translateBy(x: x, y: ground - bob)
        d.scaleBy(x: dir, y: 1)
        let ink = night ? Color(red: 0.07, green: 0.09, blue: 0.16) : Color(red: 0.33, green: 0.40, blue: 0.53)
        // 足
        for side in [0.0, Double.pi] {
            let s = p.moving ? sin(phase + side) : (side == 0 ? 0.25 : -0.25)
            let lift = p.moving ? max(0, cos(phase + side)) * 3 : 0
            var leg = Path()
            leg.move(to: CGPoint(x: 0, y: -24))
            leg.addQuadCurve(to: CGPoint(x: s * 9, y: -1 - lift + bob), control: CGPoint(x: s * 5 + 2, y: -12))
            leg.addLine(to: CGPoint(x: s * 9 + 5, y: -1 - lift + bob))
            d.stroke(leg, with: .color(ink), style: StrokeStyle(lineWidth: 5.5, lineCap: .round, lineJoin: .round))
        }
        // コート
        var coat = Path()
        coat.move(to: CGPoint(x: -6, y: -54))
        coat.addQuadCurve(to: CGPoint(x: -14 - sway, y: -13), control: CGPoint(x: -11, y: -34))
        coat.addQuadCurve(to: CGPoint(x: 12 - sway * 0.6, y: -13), control: CGPoint(x: -1, y: -9))
        coat.addQuadCurve(to: CGPoint(x: 7, y: -54), control: CGPoint(x: 10, y: -34))
        coat.closeSubpath()
        d.fill(coat, with: .color(ink))
        // 立てた襟と顔
        d.fill(Path { q in
            q.move(to: CGPoint(x: -9, y: -50)); q.addLine(to: CGPoint(x: -8, y: -61)); q.addLine(to: CGPoint(x: 5, y: -56)); q.addLine(to: CGPoint(x: 9, y: -50)); q.closeSubpath()
        }, with: .color(ink))
        d.fill(Path(ellipseIn: CGRect(x: -6, y: -69, width: 14, height: 15)), with: .color(ink))
        // 中折れ帽
        d.fill(Path { q in
            q.move(to: CGPoint(x: -8, y: -66)); q.addQuadCurve(to: CGPoint(x: -4, y: -78), control: CGPoint(x: -8, y: -77))
            q.addQuadCurve(to: CGPoint(x: 6, y: -77), control: CGPoint(x: 1, y: -75)); q.addQuadCurve(to: CGPoint(x: 10, y: -66), control: CGPoint(x: 10, y: -76)); q.closeSubpath()
        }, with: .color(ink))
        d.fill(Path(ellipseIn: CGRect(x: -14, y: -69, width: 30, height: 5.5)), with: .color(ink))
        // 帽子と肩の雪
        let cap = night ? Color(red: 0.80, green: 0.86, blue: 0.97) : .white
        d.stroke(Path { q in q.move(to: CGPoint(x: -5, y: -78)); q.addQuadCurve(to: CGPoint(x: 7, y: -77), control: CGPoint(x: 1, y: -76)) },
                 with: .color(cap), style: StrokeStyle(lineWidth: 2, lineCap: .round))
        // 腕と、手さげの灯り
        d.stroke(Path { q in q.move(to: CGPoint(x: 2, y: -48)); q.addQuadCurve(to: CGPoint(x: 24 + sway, y: -44), control: CGPoint(x: 12, y: -38)) },
                 with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        let l = CGPoint(x: 25 + sway, y: -33)
        d.stroke(Path { q in q.move(to: CGPoint(x: l.x - 1, y: -44)); q.addLine(to: CGPoint(x: l.x, y: l.y - 6)) }, with: .color(ink), lineWidth: 1.2)
        d.fill(Path(roundedRect: CGRect(x: l.x - 5, y: l.y - 6, width: 10, height: 13), cornerRadius: 2.5), with: .color(ink))
        d.fill(Path(roundedRect: CGRect(x: l.x - 3, y: l.y - 4, width: 6, height: 9), cornerRadius: 1.5), with: .color(Color(red: 1, green: 0.90, blue: 0.62)))
    }
}
