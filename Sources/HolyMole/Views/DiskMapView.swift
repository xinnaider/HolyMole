import AppKit
import SwiftUI

struct DiskMapView: View {
    let store: HolyMoleStore

    private let quickPaths: [(String, String)] = [
        ("Home ~", NSHomeDirectory()),
        ("Library", (NSHomeDirectory() as NSString).appendingPathComponent("Library")),
        ("Applications", "/Applications"),
        ("Downloads", (NSHomeDirectory() as NSString).appendingPathComponent("Downloads")),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Disk Map")
                        .font(Theme.mono(16, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text(store.diskAnalysis?.rootPath ?? "Inspect largest directories via mo analyze")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Spacer()
                if let analysis = store.diskAnalysis {
                    Text(ByteFormat.compact(analysis.totalBytes))
                        .font(Theme.mono(13, weight: .semibold))
                        .foregroundStyle(Theme.fg2)
                }
            }

            HStack(spacing: 6) {
                if let current = store.diskAnalysis?.rootPath, current != "/", current != NSHomeDirectory() {
                    let parent = (current as NSString).deletingLastPathComponent
                    PrimaryButton(title: "← Up", accent: false, disabled: store.isAnalyzingDisk) {
                        store.analyzeDisk(path: parent)
                    }
                }
                ForEach(quickPaths, id: \.1) { label, path in
                    let isCurrent = store.diskAnalysis?.rootPath == path
                    PrimaryButton(title: label, accent: isCurrent, disabled: store.isAnalyzingDisk) {
                        store.analyzeDisk(path: path)
                    }
                }
            }

            if store.isAnalyzingDisk {
                VStack(spacing: 10) {
                    Spacer()
                    HolyMoleHeroMascot(isActive: true)
                    Text("Analyzing directory···")
                        .font(Theme.mono(12.5, weight: .medium))
                        .foregroundStyle(Theme.fg)
                    Text("You can switch tabs — the sidebar will notify you when ready.")
                        .font(Theme.mono(10.5))
                        .foregroundStyle(Theme.fg3)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let analysis = store.diskAnalysis {
                let maxBytes = max(1, analysis.entries.first?.bytes ?? 1)
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 5) {
                        ForEach(analysis.entries.prefix(35)) { entry in
                            DiskEntryRow(entry: entry, maxBytes: maxBytes) {
                                if entry.isDir {
                                    store.analyzeDisk(path: entry.path)
                                }
                            }
                        }
                    }
                }
            } else {
                Spacer()
                VStack(spacing: 10) {
                    HolyMoleHeroMascot(isActive: false)
                    Text("Inspect what's taking up space")
                        .font(Theme.mono(12.5, weight: .medium))
                        .foregroundStyle(Theme.fg)
                    PrimaryButton(title: "Analyze Home ~", accent: true) {
                        store.analyzeDisk(path: NSHomeDirectory())
                    }
                }
                .frame(maxWidth: .infinity)
                Spacer()
            }
        }
        .padding(20)
        .onAppear {
            if store.diskAnalysis == nil && !store.isAnalyzingDisk {
                store.analyzeDisk(path: NSHomeDirectory())
            }
        }
    }
}

private struct DiskEntryRow: View {
    let entry: DiskEntry
    let maxBytes: UInt64
    let onOpen: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: entry.isDir ? "folder" : "doc")
                .font(.system(size: 11))
                .foregroundStyle(entry.isDir ? Theme.fg2 : Theme.fg3)
                .frame(width: 14)

            Text(entry.name)
                .font(Theme.mono(11.5))
                .foregroundStyle(Theme.fg)
                .lineLimit(1)

            if entry.isDir {
                Image(systemName: "chevron.right")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(Theme.fg3)
                    .opacity(isHovered ? 1 : 0.4)
            }

            Spacer()

            let ratio = min(1.0, max(0.03, Double(entry.bytes) / Double(maxBytes)))
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track)
                Capsule()
                    .fill(ratio > 0.6 ? Theme.warn : Theme.ok)
                    .frame(width: 84 * ratio)
            }
            .frame(width: 84, height: 3.5)

            Text(entry.formattedSize)
                .font(Theme.mono(11.5, weight: .medium))
                .foregroundStyle(Theme.fg2)
                .frame(width: 76, alignment: .trailing)

            Button {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: entry.path)])
            } label: {
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.fg3)
            }
            .buttonStyle(.plain)
            .help("Reveal in Finder")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(isHovered ? Theme.elevated : Theme.panel))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(isHovered ? Theme.lineHi : Theme.line, lineWidth: 1))
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .onTapGesture(perform: onOpen)
    }
}
