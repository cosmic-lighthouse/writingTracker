import Charts
import SwiftUI

/// One bar in the weekly chart.
private struct DayBar: Identifiable {
    let day: Date
    let seconds: TimeInterval
    var id: Date { day }
    var minutes: Double { seconds / 60 }
}

/// The stats window: today, the last 7 days as a chart, and recent sessions.
/// Shows saved sessions only; the one in progress appears when it ends.
struct DashboardView: View {
    let store: SessionStore

    /// The day under the pointer, for the hover label.
    @State private var hoveredDay: Date?

    var body: some View {
        let now = Date()
        let days = lastSevenDays(endingOn: now)
        let totals = dailyTotals(for: store.sessions, on: days)
        // zip pairs each day with its total; if the lists differ in length, extras are dropped.
        let bars = zip(days, totals).map { DayBar(day: $0, seconds: $1) }

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 16) {
                    statTile("Today", seconds: totalSeconds(for: store.sessions, onSameDayAs: now))
                    statTile("Last 7 days", seconds: totals.reduce(0, +))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Writing time, last 7 days")
                        .font(.headline)
                        .foregroundStyle(Theme.text)
                    weekChart(bars)
                        .frame(height: 200)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Recent sessions")
                        .font(.headline)
                        .foregroundStyle(Theme.text)
                    sessionList
                }
            }
            .padding(24)
        }
        .frame(minWidth: 460, minHeight: 560)
        .background(Theme.background)
        // Tells macOS this window is dark, so the title bar text turns light.
        .preferredColorScheme(.dark)
    }

    // MARK: - Pieces

    private func statTile(_ title: String, seconds: TimeInterval) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.callout)
                .foregroundStyle(Theme.text.opacity(0.7))
            Text(durationText(minutes: roundedMinutes(seconds)))
                .font(Theme.typewriter(size: 28))
                .foregroundStyle(Theme.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.text.opacity(0.06), in: .rect(cornerRadius: 10))
    }

    private func weekChart(_ bars: [DayBar]) -> some View {
        let hovered = bars.first { bar in
            hoveredDay.map { Calendar.current.isDate($0, inSameDayAs: bar.day) } ?? false
        }

        return Chart {
            ForEach(bars) { bar in
                BarMark(
                    x: .value("Day", bar.day, unit: .day),
                    y: .value("Minutes", bar.minutes),
                    width: .ratio(0.7)
                )
                .foregroundStyle(Theme.accent.opacity(hovered == nil || hovered?.id == bar.id ? 1 : 0.5))
                // Rounded top, square base, so bars sit on the baseline.
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
            }
            if let hovered {
                RuleMark(x: .value("Day", hovered.day, unit: .day))
                    .foregroundStyle(.clear)
                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                        VStack(spacing: 2) {
                            Text(hovered.day, format: .dateTime.weekday(.wide).day().month())
                            Text(durationText(minutes: roundedMinutes(hovered.seconds)))
                                .bold()
                        }
                        .font(.caption)
                        .foregroundStyle(Theme.text)
                        .padding(6)
                        .background(Theme.background.opacity(0.95), in: .rect(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.text.opacity(0.2)))
                    }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                    .foregroundStyle(Theme.text.opacity(0.7))
            }
        }
        .chartYAxis {
            AxisMarks { _ in
                AxisGridLine().foregroundStyle(Theme.text.opacity(0.1))
                AxisValueLabel().foregroundStyle(Theme.text.opacity(0.7))
            }
        }
        .chartYAxisLabel(position: .leading) {
            Text("minutes").foregroundStyle(Theme.text.opacity(0.7))
        }
        // Hovering anywhere over a day's column shows its label.
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            guard let plotFrame = proxy.plotFrame else { return }
                            let x = location.x - geometry[plotFrame].origin.x
                            hoveredDay = proxy.value(atX: x, as: Date.self)
                        case .ended:
                            hoveredDay = nil
                        }
                    }
            }
        }
        .accessibilityLabel("Bar chart of writing minutes for each of the last 7 days")
    }

    private var sessionList: some View {
        let recent = Array(store.sessions.suffix(20).reversed())

        return VStack(spacing: 0) {
            if recent.isEmpty {
                Text("No sessions yet. They appear here when they end.")
                    .font(.callout)
                    .foregroundStyle(Theme.text.opacity(0.7))
                    .padding(.vertical, 8)
            }
            ForEach(recent, id: \.start) { session in
                HStack(spacing: 10) {
                    Circle()
                        .fill(color(for: session.kind))
                        .frame(width: 8, height: 8)
                    Text(session.start, format: .dateTime.weekday(.abbreviated).day().month().hour().minute())
                        .foregroundStyle(Theme.text.opacity(0.8))
                    Text(session.appName ?? "")
                        .foregroundStyle(Theme.text.opacity(0.6))
                    Spacer()
                    Text(durationText(minutes: roundedMinutes(session.activeTime)))
                        .foregroundStyle(Theme.text)
                        .monospacedDigit()
                }
                .font(.callout)
                .padding(.vertical, 6)
                Divider().overlay(Theme.text.opacity(0.1))
            }
        }
    }

    /// Prose in blue, scripts in amber, unknown in grey.
    private func color(for kind: WritingKind?) -> Color {
        switch kind {
        case .prose: Theme.prose
        case .script: Theme.script
        case nil: Theme.text.opacity(0.3)
        }
    }
}

#Preview {
    // Made-up sessions in a throwaway file, so the preview never touches real data.
    let url = URL.temporaryDirectory.appending(path: "dashboard-preview-sessions.json")
    let today = Calendar.current.startOfDay(for: Date())
    let samples: [(daysAgo: Int, hour: Int, minutes: Double, app: WritingApp)] = [
        (6, 9, 45, knownWritingApps[1]), (5, 20, 80, knownWritingApps[0]),
        (3, 10, 25, knownWritingApps[2]), (2, 21, 110, knownWritingApps[0]),
        (1, 8, 60, knownWritingApps[1]), (0, 9, 35, knownWritingApps[0]),
    ]
    let sessions = samples.map { sample in
        let start = today.addingTimeInterval(Double(-sample.daysAgo * 86_400 + sample.hour * 3_600))
        return CompletedSession(
            start: start,
            end: start.addingTimeInterval(sample.minutes * 60 + 300),
            activeTime: sample.minutes * 60,
            appName: sample.app.name,
            kind: sample.app.kind
        )
    }
    try? SessionFile.encode(sessions).write(to: url)
    return DashboardView(store: SessionStore(fileURL: url))
}
