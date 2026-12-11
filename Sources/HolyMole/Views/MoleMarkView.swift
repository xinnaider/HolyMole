import AppKit
import SwiftUI

struct MoleMarkView: View {
    var size: CGFloat = 24

    var body: some View {
        if let url = Bundle.main.url(forResource: "app-icon", withExtension: "png"),
           let nsImg = NSImage(contentsOf: url)
        {
            Image(nsImage: nsImg)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        } else {
            Canvas { ctx, s in
                let w = s.width
                let h = s.height
                let haloRect = CGRect(x: w * 0.25, y: h * 0.12, width: w * 0.50, height: h * 0.14)
                ctx.stroke(Path(ellipseIn: haloRect), with: .color(Theme.warn), lineWidth: max(1.4, w * 0.075))
                var dome = Path()
                dome.move(to: CGPoint(x: w * 0.20, y: h * 0.84))
                dome.addLine(to: CGPoint(x: w * 0.20, y: h * 0.58))
                dome.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.34), control: CGPoint(x: w * 0.20, y: h * 0.34))
                dome.addQuadCurve(to: CGPoint(x: w * 0.80, y: h * 0.58), control: CGPoint(x: w * 0.80, y: h * 0.34))
                dome.addLine(to: CGPoint(x: w * 0.80, y: h * 0.84))
                dome.closeSubpath()
                ctx.fill(dome, with: .color(Theme.fg))
            }
            .frame(width: size, height: size)
        }
    }
}

/// Borderless floating transparent HolyMole mascot with gentle levitation and sonar rings when active.
struct HolyMoleHeroMascot: View {
    let isActive: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let floatY = sin(t * 2.1) * 3.0
            let pulse = (t * 0.75).truncatingRemainder(dividingBy: 1.0)

            ZStack {
                if isActive {
                    Circle()
                        .stroke(Theme.warn.opacity((1.0 - pulse) * 0.35), lineWidth: 1.4)
                        .frame(width: 72 + pulse * 68, height: 72 + pulse * 68)
                    let pulse2 = ((t * 0.75) + 0.5).truncatingRemainder(dividingBy: 1.0)
                    Circle()
                        .stroke(Theme.warn.opacity((1.0 - pulse2) * 0.22), lineWidth: 1.0)
                        .frame(width: 72 + pulse2 * 68, height: 72 + pulse2 * 68)
                }

                if let url = Bundle.main.url(forResource: "mascot", withExtension: "png"),
                   let nsImg = NSImage(contentsOf: url)
                {
                    Image(nsImage: nsImg)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 102, height: 116)
                        .shadow(color: Color.black.opacity(0.45), radius: 14, y: 8)
                        .offset(y: floatY * 0.85)
                } else {
                    MoleMarkView(size: 76)
                        .offset(y: floatY * 0.85)
                }
            }
            .frame(width: 136, height: 126)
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
