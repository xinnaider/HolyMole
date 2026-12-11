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
                }
                Spacer()
                if let analysis = store.diskAnalysis {
                    Text(ByteFormat.compact(analysis.totalBytes))
                        .font(Theme.mono(13, weight: .semibold))
                        .foregroundStyle(Theme.fg2)
                }
            }

            HStack(spacing: 6) {
                ForEach(quickPaths, id: \.1) { label, path in
                    PrimaryButton(title: label, accent: false, disabled: store.isAnalyzingDisk) {
                        store.analyzeDisk(path: path)
                    }
                }
            }

            if store.isAnalyzingDisk {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small)
                    Text("Analyzing directory···")
                        .font(Theme.mono(12))
                        .foregroundStyle(Theme.fg2)
                }
                .padding(.top, 16)
            } else if let analysis = store.diskAnalysis {
                let maxBytes = max(1, analysis.entries.first?.bytes ?? 1)
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(analysis.entries.prefix(30)) { entry in
                            HStack(spacing: 10) {
                                Image(systemName: entry.isDir ? "folder" : "doc")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.fg3)
                                    .frame(width: 14)

                                Text(entry.name)
                                    .font(Theme.mono(11.5))
                                    .foregroundStyle(Theme.fg)
                                    .lineLimit(1)

                                Spacer()

                                let ratio = min(1.0, max(0.03, Double(entry.bytes) / Double(maxBytes)))
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Theme.track)
                                    Capsule()
                                        .fill(ratio > 0.6 ? Theme.warn : Theme.ok)
                                        .frame(width: 80 * ratio)
                                }
                                .frame(width: 80, height: 3)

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
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.panel))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.line, lineWidth: 1))
                            .onTapGesture {
                                if entry.isDir {
                                    store.analyzeDisk(path: entry.path)
                                }
                            }
                        }
                    }
                }
            } else {
                Spacer()
                Text("Choose a directory above to inspect what's using disk space.")
                    .font(Theme.mono(11.5))
                    .foregroundStyle(Theme.fg3)
                    .frame(maxWidth: .infinity)
                Spacer()
            }
        }
        .padding(20)
    }
}
