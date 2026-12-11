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

@MainActor
enum HolyMoleMenuBarIcon {
    /// Crisp 22pt monochrome template Mole + Halo silhouette for macOS menu bar.
    static func templateImage() -> NSImage {
        let size = NSSize(width: 20, height: 22)
        let img = NSImage(size: size, flipped: false) { _ in
            NSColor.black.setFill()
            NSColor.black.setStroke()

            // Floating halo at top
            let halo = NSBezierPath(ovalIn: NSRect(x: 5.0, y: 15.6, width: 10.0, height: 3.0))
            halo.lineWidth = 1.35
            halo.stroke()

            // Mole dome peeking up
            let dome = NSBezierPath()
            dome.move(to: NSPoint(x: 4.0, y: 4.5))
            dome.line(to: NSPoint(x: 4.0, y: 9.2))
            dome.curve(
                to: NSPoint(x: 16.0, y: 9.2),
                controlPoint1: NSPoint(x: 4.0, y: 14.5),
                controlPoint2: NSPoint(x: 16.0, y: 14.5)
            )
            dome.line(to: NSPoint(x: 16.0, y: 4.5))
            dome.close()
            dome.fill()

            // Cut-out tiny dot eyes
            NSGraphicsContext.current?.cgContext.setBlendMode(.clear)
            NSBezierPath(ovalIn: NSRect(x: 7.2, y: 8.6, width: 1.7, height: 1.7)).fill()
            NSBezierPath(ovalIn: NSRect(x: 11.1, y: 8.6, width: 1.7, height: 1.7)).fill()

            return true
        }
        img.isTemplate = true
        return img
    }
}
