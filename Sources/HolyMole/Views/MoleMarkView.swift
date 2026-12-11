import AppKit
import SwiftUI

struct MoleMarkView: View {
    var size: CGFloat = 24

    var body: some View {
        Canvas { ctx, s in
            let w = s.width
            let h = s.height

            // Floating coral halo
            let haloRect = CGRect(x: w * 0.25, y: h * 0.12, width: w * 0.50, height: h * 0.14)
            ctx.stroke(
                Path(ellipseIn: haloRect),
                with: .color(Theme.warn),
                lineWidth: max(1.4, w * 0.075)
            )

            // Mole dome head
            var dome = Path()
            let left = w * 0.20
            let right = w * 0.80
            let top = h * 0.34
            let bottom = h * 0.84
            dome.move(to: CGPoint(x: left, y: bottom))
            dome.addLine(to: CGPoint(x: left, y: h * 0.58))
            dome.addQuadCurve(to: CGPoint(x: w * 0.5, y: top), control: CGPoint(x: left, y: top))
            dome.addQuadCurve(to: CGPoint(x: right, y: h * 0.58), control: CGPoint(x: right, y: top))
            dome.addLine(to: CGPoint(x: right, y: bottom))
            dome.closeSubpath()
            ctx.fill(dome, with: .color(Theme.fg))

            // Dot eyes
            let eyeR = max(1.2, w * 0.055)
            ctx.fill(
                Path(ellipseIn: CGRect(x: w * 0.36 - eyeR, y: h * 0.58 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                with: .color(Theme.bg)
            )
            ctx.fill(
                Path(ellipseIn: CGRect(x: w * 0.64 - eyeR, y: h * 0.58 - eyeR, width: eyeR * 2, height: eyeR * 2)),
                with: .color(Theme.bg)
            )

            // Coral nose
            let noseW = w * 0.20
            let noseH = h * 0.13
            ctx.fill(
                Path(ellipseIn: CGRect(x: w * 0.5 - noseW / 2, y: h * 0.68 - noseH / 2, width: noseW, height: noseH)),
                with: .color(Theme.warn)
            )
        }
        .frame(width: size, height: size)
    }
}

/// Animated HolyMole hero mascot with levitating halo and sonar pulse when scanning/cleaning.
struct HolyMoleHeroMascot: View {
    let isActive: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let floatY = sin(t * 2.2) * 3.0
            let pulse = (t * 0.85).truncatingRemainder(dividingBy: 1.0)

            ZStack {
                if isActive {
                    Circle()
                        .stroke(Theme.warn.opacity((1.0 - pulse) * 0.45), lineWidth: 1.5)
                        .frame(width: 68 + pulse * 68, height: 68 + pulse * 68)
                    let pulse2 = ((t * 0.85) + 0.5).truncatingRemainder(dividingBy: 1.0)
                    Circle()
                        .stroke(Theme.warn.opacity((1.0 - pulse2) * 0.30), lineWidth: 1.0)
                        .frame(width: 68 + pulse2 * 68, height: 68 + pulse2 * 68)
                }

                // Ambient halo glow behind capsule
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Theme.warn.opacity(isActive ? 0.28 : 0.14), .clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 56
                        )
                    )
                    .frame(width: 112, height: 112)

                // Tactile glass squircle capsule (uses bundled Nano Banana mascot.png if present)
                Group {
                    if let url = Bundle.main.url(forResource: "mascot", withExtension: "png"),
                       let nsImg = NSImage(contentsOf: url)
                    {
                        Image(nsImage: nsImg)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 84, height: 84)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.24), Color.white.opacity(0.06)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                            )
                            .shadow(color: Color.black.opacity(0.45), radius: 14, y: 6)
                            .offset(y: floatY * 0.6)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color(hex: 0x1F222B), Color(hex: 0x12141A)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                                        .stroke(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1
                                        )
                                )
                                .shadow(color: Color.black.opacity(0.45), radius: 14, y: 6)

                            Ellipse()
                                .stroke(Theme.warn, lineWidth: 3.0)
                                .frame(width: 30, height: 9)
                                .shadow(color: Theme.warn.opacity(0.75), radius: 6)
                                .offset(y: -22 + floatY * 0.7)

                            VStack(spacing: 0) {
                                Spacer().frame(height: 18)
                                ZStack {
                                    HStack(spacing: 28) {
                                        Circle().fill(Theme.fg).frame(width: 10, height: 10)
                                        Circle().fill(Theme.fg).frame(width: 10, height: 10)
                                    }
                                    .offset(y: -4)

                                    UnevenRoundedRectangle(
                                        topLeadingRadius: 20,
                                        bottomLeadingRadius: 4,
                                        bottomTrailingRadius: 4,
                                        topTrailingRadius: 20
                                    )
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: 0xF5F6F9), Color(hex: 0xCFD4DF)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 38, height: 34)

                                    HStack(spacing: 12) {
                                        Circle().fill(Theme.bg).frame(width: 4.5, height: 4.5)
                                        Circle().fill(Theme.bg).frame(width: 4.5, height: 4.5)
                                    }
                                    .offset(y: -2)

                                    Capsule()
                                        .fill(Theme.warn)
                                        .frame(width: 10, height: 6.5)
                                        .offset(y: 6)
                                }
                                .offset(y: floatY * 0.25)

                                Capsule()
                                    .fill(Color.white.opacity(0.18))
                                    .frame(width: 48, height: 3)
                            }
                        }
                        .frame(width: 76, height: 76)
                    }
                }
            }
            .frame(width: 124, height: 112)
        }
    }
}

/// Clean monochrome icon badge for KPIs and categories (uses bundled matte PNG if present).
struct KPIIconBadge: View {
    let systemName: String
    let tint: Color
    var assetName: String? = nil
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            if let assetName,
               let url = Bundle.main.url(forResource: assetName, withExtension: "png"),
               let nsImg = NSImage(contentsOf: url)
            {
                Image(nsImage: nsImg)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )
            } else {
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(Theme.elevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )

                Image(systemName: systemName)
                    .font(.system(size: size * 0.44, weight: .medium))
                    .foregroundStyle(tint)
            }
        }
        .frame(width: size, height: size)
    }
}

@MainActor
enum HolyMoleMenuBarIcon {
    private static let barHeight: CGFloat = 22

    static func render(status: MoleStatusSnapshot?, mode: MenuBarMode) -> NSImage {
        switch mode {
        case .icon:
            return templateImage()
        case .metrics:
            guard let s = status else { return templateImage() }
            let cpu = Int(s.cpu.usage.rounded())
            let mem = Int(s.memory.usedPercent.rounded())
            let dsk = Int((s.primaryDisk?.usedPercent ?? 0).rounded())
            return metricsImage(text: "CPU \(cpu)%  RAM \(mem)%  DSK \(dsk)%")
        }
    }

    /// Crisp 22pt monochrome template Mole + Halo silhouette for macOS menu bar.
    static func templateImage() -> NSImage {
        let size = NSSize(width: 20, height: barHeight)
        let img = NSImage(size: size, flipped: false) { _ in
            drawMoleSilhouette(offsetX: 0)
            return true
        }
        img.isTemplate = true
        return img
    }

    private static func metricsImage(text: String) -> NSImage {
        let font = NSFont(name: "PaperMono-Medium", size: 11.0)
            ?? NSFont.monospacedSystemFont(ofSize: 11.0, weight: .medium)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
        ]
        let attrStr = NSAttributedString(string: text, attributes: attrs)
        let textSize = attrStr.size()
        let iconW: CGFloat = 18
        let gap: CGFloat = 5
        let padX: CGFloat = 2
        let totalW = padX * 2 + iconW + gap + ceil(textSize.width)

        let img = NSImage(size: NSSize(width: totalW, height: barHeight), flipped: false) { _ in
            drawMoleSilhouette(offsetX: padX - 1)
            let drawY = (barHeight - font.capHeight) / 2.0 + font.descender
            attrStr.draw(at: NSPoint(x: padX + iconW + gap, y: drawY))
            return true
        }
        img.isTemplate = true
        return img
    }

    private static func drawMoleSilhouette(offsetX: CGFloat) {
        NSColor.black.setFill()
        NSColor.black.setStroke()

        let halo = NSBezierPath(ovalIn: NSRect(x: offsetX + 5.0, y: 15.6, width: 10.0, height: 3.0))
        halo.lineWidth = 1.35
        halo.stroke()

        let dome = NSBezierPath()
        dome.move(to: NSPoint(x: offsetX + 4.0, y: 4.5))
        dome.line(to: NSPoint(x: offsetX + 4.0, y: 9.2))
        dome.curve(
            to: NSPoint(x: offsetX + 16.0, y: 9.2),
            controlPoint1: NSPoint(x: offsetX + 4.0, y: 14.5),
            controlPoint2: NSPoint(x: offsetX + 16.0, y: 14.5)
        )
        dome.line(to: NSPoint(x: offsetX + 16.0, y: 4.5))
        dome.close()
        dome.fill()

        NSGraphicsContext.current?.cgContext.setBlendMode(.clear)
        NSBezierPath(ovalIn: NSRect(x: offsetX + 7.2, y: 8.6, width: 1.7, height: 1.7)).fill()
        NSBezierPath(ovalIn: NSRect(x: offsetX + 11.1, y: 8.6, width: 1.7, height: 1.7)).fill()
        NSGraphicsContext.current?.cgContext.setBlendMode(.normal)
    }
}
