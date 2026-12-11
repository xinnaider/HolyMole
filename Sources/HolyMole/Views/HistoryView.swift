import SwiftUI

struct HistoryView: View {
    let store: HolyMoleStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("History")
                        .font(Theme.mono(16, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text("Cleanup sessions recorded by mo history")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.fg3)
                }
                Spacer()
                PrimaryButton(title: "Refresh", accent: false) {
                    store.refreshHistory()
                }
            }

            if store.history.isEmpty {
                Spacer()
                Text("No cleanup sessions recorded yet.")
                    .font(Theme.mono(11.5))
                    .foregroundStyle(Theme.fg3)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 6) {
                        ForEach(store.history) { session in
                            HStack(spacing: 12) {
                                Text(session.command)
                                    .font(Theme.mono(12, weight: .medium))
                                    .foregroundStyle(Theme.fg)
                                Text(session.startedAt)
                                    .font(Theme.mono(10.5))
                                    .foregroundStyle(Theme.fg3)
                                Spacer()
                                if let ops = session.operationCount, ops > 0 {
                                    Text("\(ops) ops")
                                        .font(Theme.mono(10.5))
                                        .foregroundStyle(Theme.fg3)
                                }
                                Text(session.size ?? "0B")
                                    .font(Theme.mono(12, weight: .semibold))
                                    .foregroundStyle((session.size ?? "0B") == "0B" ? Theme.fg3 : Theme.fg)
                                    .frame(width: 72, alignment: .trailing)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Theme.panel))
                            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Theme.line, lineWidth: 1))
                        }
                    }
                }
            }
        }
        .padding(20)
    }
}
