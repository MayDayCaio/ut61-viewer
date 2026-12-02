import Charts
import SwiftUI

struct ContentView: View {
    @StateObject private var model = MeterModel()
    @AppStorage(SettingsKey.chartWindow) private var chartWindow = SettingsKey.defaultChartWindow
    @AppStorage(SettingsKey.pollInterval) private var pollInterval = SettingsKey.defaultPollInterval
    @AppStorage(SettingsKey.floatOnTop) private var floatOnTop = false

    private var accent: Color { model.frame.map { Self.accent(for: $0.info.kind) } ?? .gray }

    var body: some View {
        VStack(spacing: 14) {
            header
            DisplayCard(frame: model.frame, state: model.state, paused: model.paused, accent: accent)
            StatsRow(model: model, unit: model.frame?.unit ?? "", accent: accent)
            ChartCard(samples: model.samples, unit: model.frame?.unit ?? "", accent: accent, window: model.window)
            controls
        }
        .padding(20)
        .frame(minWidth: 600, minHeight: 680)
        .background(
            LinearGradient(colors: [Color(white: 0.09), Color(white: 0.05)], startPoint: .top, endPoint: .bottom)
        )
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.25), value: model.frame?.mode)
        .background(WindowAccessor { $0.level = floatOnTop ? .floating : .normal })
        .onAppear {
            model.window = chartWindow
            model.pollInterval = pollInterval
        }
        .onChange(of: chartWindow) { _, new in model.window = new }
        .onChange(of: pollInterval) { _, new in model.pollInterval = new }
    }

    private var header: some View {
        HStack {
            Image(systemName: "gauge.with.needle")
                .font(.title2)
                .foregroundStyle(accent)
            Text("UT61B+")
                .font(.title2.weight(.semibold))
            Spacer()
            StatusPill(state: model.state)
        }
    }

    private var controls: some View {
        HStack(spacing: 10) {
            Button {
                model.paused.toggle()
            } label: {
                Label(model.paused ? "Resume" : "Hold", systemImage: model.paused ? "play.fill" : "pause.fill")
            }
            .keyboardShortcut(.space, modifiers: [])

            Button {
                model.resetStats()
            } label: {
                Label("Reset", systemImage: "arrow.counterclockwise")
            }
            .keyboardShortcut("r", modifiers: .command)

            Spacer()

            Button {
                model.exportCSV()
            } label: {
                Label("Export CSV", systemImage: "square.and.arrow.down")
            }
            .keyboardShortcut("s", modifiers: .command)
        }
        .controlSize(.large)
    }

    static func accent(for kind: MeasureKind) -> Color {
        switch kind {
        case .dc: return Color(red: 0.25, green: 0.85, blue: 0.75)
        case .ac: return Color(red: 1.0, green: 0.62, blue: 0.25)
        case .resistance: return Color(red: 0.65, green: 0.55, blue: 1.0)
        case .frequency: return Color(red: 0.35, green: 0.7, blue: 1.0)
        case .capacitance: return Color(red: 1.0, green: 0.45, blue: 0.6)
        case .temperature: return Color(red: 1.0, green: 0.4, blue: 0.35)
        case .other: return Color(white: 0.75)
        }
    }
}

private struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(white: 0.12)))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.06))
            )
    }
}

private struct DisplayCard: View {
    let frame: MeterFrame?
    let state: LinkState
    let paused: Bool
    let accent: Color

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(NSLocalizedString(frame?.info.title ?? "No reading", comment: "Mode title").uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(1.5)
                        .foregroundStyle(accent)
                    Spacer()
                    if paused {
                        Text("HOLD")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(Color.yellow.opacity(0.25)))
                            .foregroundStyle(.yellow)
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(frame?.display ?? "– – . – –")
                        .font(.system(size: 104, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.2), value: frame?.display)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(frame?.unit ?? "")
                        .font(.system(size: 40, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                .opacity(state == .live || paused ? 1 : 0.35)
                if let frame, frame.info.prefixUnverified {
                    Text("Range \(frame.range) · check the unit prefix on the meter")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

private struct StatsRow: View {
    @ObservedObject var model: MeterModel
    let unit: String
    let accent: Color

    var body: some View {
        HStack(spacing: 12) {
            stat("Min", model.minValue)
            stat("Max", model.maxValue)
            stat("Avg", model.average)
            Card {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Samples").font(.caption).foregroundStyle(.secondary)
                    Text("\(model.samples.count)")
                        .font(.title2.weight(.semibold)).monospacedDigit()
                }
            }
        }
    }

    private func stat(_ title: LocalizedStringKey, _ value: Double?) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(value.map(Self.format) ?? "—")
                        .font(.title2.weight(.semibold)).monospacedDigit()
                    Text(unit).font(.caption).foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
        }
    }

    static func format(_ v: Double) -> String {
        v.formatted(.number.precision(.significantDigits(1...5)))
    }
}

private struct ChartCard: View {
    let samples: [Sample]
    let unit: String
    let accent: Color
    let window: TimeInterval

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Last \(Int(window)) s").font(.caption).foregroundStyle(.secondary)
                if samples.count < 2 {
                    Text("Waiting for data…")
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Chart(samples) { s in
                        AreaMark(x: .value("Time", s.date), y: .value(unit, s.value))
                            .interpolationMethod(.monotone)
                            .foregroundStyle(
                                LinearGradient(colors: [accent.opacity(0.35), accent.opacity(0.0)],
                                               startPoint: .top, endPoint: .bottom)
                            )
                        LineMark(x: .value("Time", s.date), y: .value(unit, s.value))
                            .interpolationMethod(.monotone)
                            .foregroundStyle(accent)
                            .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 5)) {
                            AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                            AxisValueLabel(format: .dateTime.hour().minute().second())
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading) {
                            AxisGridLine().foregroundStyle(Color.white.opacity(0.06))
                            AxisValueLabel()
                        }
                    }
                }
            }
            .frame(minHeight: 220)
        }
    }
}

private struct StatusPill: View {
    let state: LinkState

    private var text: LocalizedStringKey {
        switch state {
        case .searching: return "Plug in the cable"
        case .busy: return "Cable in use by another app"
        case .waiting: return "Turn on USB on the meter"
        case .live: return "Live"
        case .stuck: return "Cable not responding — replug it"
        }
    }

    private var color: Color {
        switch state {
        case .live: return .green
        case .waiting: return .yellow
        case .busy, .stuck: return .red
        case .searching: return .gray
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
                .shadow(color: color.opacity(0.8), radius: state == .live ? 4 : 0)
            Text(text).font(.callout)
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(Capsule().fill(Color.white.opacity(0.07)))
    }
}
