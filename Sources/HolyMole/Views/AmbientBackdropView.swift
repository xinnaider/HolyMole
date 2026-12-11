import SwiftUI

/// Subtle GPU-accelerated animated ambient mesh + dot-matrix field for the dark obsidian workspace.
struct AmbientBackdropView: View {
    let accentActive: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 24.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let w = size.width
                let h = size.height

                // Orb 1 — warm coral drift (top-right)
                let x1 = w * (0.78 + 0.08 * sin(t * 0.28))
                let y1 = h * (0.18 + 0.07 * cos(t * 0.22))
                let r1 = max(w, h) * (accentActive ? 0.52 : 0.44)
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x1 - r1, y: y1 - r1, width: r1 * 2, height: r1 * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            Theme.warn.opacity(accentActive ? 0.14 : 0.075),
                            Theme.warn.opacity(0.0),
                        ]),
                        center: CGPoint(x: x1, y: y1),
                        startRadius: 0,
                        endRadius: r1
                    )
                )

                // Orb 2 — deep violet drift (bottom-left)
                let x2 = w * (0.24 + 0.07 * cos(t * 0.21))
                let y2 = h * (0.82 + 0.06 * sin(t * 0.25))
                let r2 = max(w, h) * 0.46
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x2 - r2, y: y2 - r2, width: r2 * 2, height: r2 * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color(hex: 0x7C5CFF).opacity(0.07),
                            Color(hex: 0x7C5CFF).opacity(0.0),
                        ]),
                        center: CGPoint(x: x2, y: y2),
                        startRadius: 0,
                        endRadius: r2
                    )
                )

                // Orb 3 — cool cyan whisper (center-right)
                let x3 = w * (0.62 + 0.06 * sin(t * 0.17 + 1.4))
                let y3 = h * (0.72 + 0.05 * cos(t * 0.19 + 0.8))
                let r3 = max(w, h) * 0.34
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x3 - r3, y: y3 - r3, width: r3 * 2, height: r3 * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color(hex: 0x38BDF8).opacity(0.045),
                            Color(hex: 0x38BDF8).opacity(0.0),
                        ]),
                        center: CGPoint(x: x3, y: y3),
                        startRadius: 0,
                        endRadius: r3
                    )
                )

                // Subtle static dot-matrix texture
                let step: CGFloat = 22
                var y: CGFloat = 14
                while y < h {
                    var x: CGFloat = 14
                    while x < w {
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: x, y: y, width: 1.1, height: 1.1)),
                            with: .color(Color.white.opacity(0.032))
                        )
                        x += step
                    }
                    y += step
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
