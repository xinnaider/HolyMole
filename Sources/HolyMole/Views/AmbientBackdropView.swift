import AppKit
import AVFoundation
import SwiftUI

/// Calm, monochrome architectural ambient backdrop.
/// Uses bundled `ambient-loop.mp4` (or `ambient-bg.png`) if generated, layered with a subtle dot-matrix.
struct AmbientBackdropView: View {
    let accentActive: Bool
    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let videoURL = Bundle.main.url(forResource: "ambient-loop", withExtension: "mp4") {
                    LoopingVideoLayerView(url: videoURL)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .opacity(accentActive ? 0.34 : 0.22)
                } else if let imgURL = Bundle.main.url(forResource: "ambient-bg", withExtension: "png"),
                          let nsImg = NSImage(contentsOf: imgURL)
                {
                    Image(nsImage: nsImg)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .opacity(accentActive ? 0.28 : 0.18)
                } else {
                    proceduralSheen
                }

                dotMatrix
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }

    private var proceduralSheen: some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 20.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let w = size.width
                let h = size.height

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
            }
        }
    }

    private var dotMatrix: some View {
        Canvas { ctx, size in
            let step: CGFloat = 24
            var y: CGFloat = 14
            while y < size.height {
                var x: CGFloat = 14
                while x < size.width {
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
}

private struct LoopingVideoLayerView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> PlayerNSView {
        PlayerNSView(url: url)
    }

    func updateNSView(_ nsView: PlayerNSView, context: Context) {}

    final class PlayerNSView: NSView {
        private var looper: AVPlayerLooper?
        private var player: AVQueuePlayer?
        private let playerLayer = AVPlayerLayer()

        init(url: URL) {
            super.init(frame: .zero)
            wantsLayer = true
            let item = AVPlayerItem(url: url)
            let queue = AVQueuePlayer(playerItem: item)
            queue.isMuted = true
            queue.actionAtItemEnd = .none
            self.looper = AVPlayerLooper(player: queue, templateItem: item)
            self.player = queue

            playerLayer.player = queue
            playerLayer.videoGravity = .resizeAspectFill
            layer?.addSublayer(playerLayer)
            queue.play()
        }

        required init?(coder: NSCoder) { fatalError() }

        override func layout() {
            super.layout()
            playerLayer.frame = bounds
        }
    }
}
