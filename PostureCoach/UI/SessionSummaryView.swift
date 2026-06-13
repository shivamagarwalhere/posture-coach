import SwiftUI

struct SessionSummaryView: View {
    let summary: LocalSessionSummary

    var body: some View {
        NavigationStack {
            List {
                Section("Session") {
                    row("Exercise", summary.exercise)
                    row("View", summary.viewMode.displayName)
                    if let repCount = summary.repCount {
                        row("Reps", "\(repCount)")
                    }
                    if let holdDurationMs = summary.holdDurationMs {
                        row("Hold", "\(holdDurationMs / 1_000) sec")
                    }
                    if let duration = summary.durationSeconds {
                        row("Duration", String(format: "%.0f sec", duration))
                    }
                    if let tempo = summary.averageTempoSeconds {
                        row("Average tempo", String(format: "%.1f sec", tempo))
                    }
                    row("Rules", summary.rulesVersion)
                    row("Calibration", summary.calibrationSource.rawValue)
                }

                Section("Form cues") {
                    if summary.cueCounts.isEmpty {
                        Text("No repeated cues recorded.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(summary.cueCounts.sorted(by: { $0.key < $1.key }), id: \.key) { message, count in
                            row(message, "\(count)")
                        }
                    }
                }

                Section {
                    Text("This summary is stored locally on this device only.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Summary")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}
