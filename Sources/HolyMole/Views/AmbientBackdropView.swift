import SwiftUI

/// Calm, monochrome architectural ambient light + subtle dot-matrix texture (zero neon).
struct AmbientBackdropView: View {
    let accentActive: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 20.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let w = size.width
                let h = size.height

                // Soft monochrome top-right sheen
                let x1 = w * (0.76 + 0.05 * sin(t * 0.18))
                let y1 = h * (0.14 + 0.04 * cos(t * 0.15))
                let r1 = max(w, h) * 0.48
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x1 - r1, y: y1 - r1, width: r1 * 2, height: r1 * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(accentActive ? 0.05 : 0.03),
                            Color.white.opacity(0.0),
                        ]),
                        center: CGPoint(x: x1, y: y1),
                        startRadius: 0,
                        endRadius: r1
                    )
                )

                // Very quiet warm-white counter-sheen bottom-left
                let x2 = w * (0.26 + 0.04 * cos(t * 0.14))
                let y2 = h * (0.86 + 0.04 * sin(t * 0.16))
                let r2 = max(w, h) * 0.40
                ctx.fill(
                    Path(ellipseIn: CGRect(x: x2 - r2, y: y2 - r2, width: r2 * 2, height: r2 * 2)),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.022),
                            Color.white.opacity(0.0),
                        ]),
                        center: CGPoint(x: x2, y: y2),
                        startRadius: 0,
                        endRadius: r2
                    )
                )

                // Subtle static dot-matrix texture
                let step: CGFloat = 24
                var y: CGFloat = 14
                while y < h {
                    var x: CGFloat = 14
                    while x < w {
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: x, y: y, width: 1.0, height: 1.0)),
                            with: .color(Color.white.opacity(0.028))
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
