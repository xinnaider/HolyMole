import SwiftUI

struct ToolsView: View {
    let store: HolyMoleStore

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Tools")
                        .font(Theme.mono(16, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text("Run Preview first to inspect exact files before executing.")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                }

                ForEach(MaintenanceTool.allCases) { tool in
                    ToolCard(
                        tool: tool,
                        isRunning: store.runningTool == tool,
                        isBusy: store.runningTool != nil || store.isCleaning,
                        outputLines: store.toolOutputs[tool] ?? [],
                        onDryRun: { store.runTool(tool, dryRun: true) },
                        onRun: { store.runTool(tool, dryRun: false) }
                    )
                }
            }
            .padding(20)
        }
    }
}

private struct ToolCard: View {
    let tool: MaintenanceTool
    let isRunning: Bool
    let isBusy: Bool
    let outputLines: [String]
    let onDryRun: () -> Void
    let onRun: () -> Void

    @State private var confirmRun = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(tool.title)
                            .font(Theme.mono(13, weight: .semibold))
                            .foregroundStyle(Theme.fg)
                        if isRunning {
                            ProgressView().controlSize(.mini)
                        }
                    }
                    Text(tool.subtitle)
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                }

                Spacer()

                if confirmRun {
                    PrimaryButton(title: "Cancel", accent: false) {
                        confirmRun = false
                    }
                    PrimaryButton(title: "Confirm", accent: true) {
                        confirmRun = false
                        onRun()
                    }
                } else {
                    PrimaryButton(title: "Preview", accent: false, disabled: isBusy, action: onDryRun)
                    PrimaryButton(title: "Run", accent: true, disabled: isBusy) {
                        confirmRun = true
                    }
                }
            }

            if !outputLines.isEmpty {
                Rectangle()
                    .fill(Theme.line)
                    .frame(height: 1)

                ScrollView {
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(Array(outputLines.prefix(60).enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(Theme.mono(10.5))
                                .foregroundStyle(Theme.fg2)
                                .textSelection(.enabled)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 150)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.panel)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }
}
