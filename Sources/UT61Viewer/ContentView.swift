import Charts
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: MeterModel
    @AppStorage(SettingsKey.floatOnTop) private var floatOnTop = false
    @Environment(\.openWindow) private var openWindow

    private var accent: Color { model.frame.map { Self.accent(for: $0.info.kind) } ?? .gray }

    var body: some View {
        VStack(spacing: 14) {
            header
            DisplayCard(frame: model.frame, mainText: model.mainText, referenceText: model.referenceText,
                        state: model.state, paused: model.paused, accent: accent,
                        alarm: model.alarm, alarmLimit: model.alarmLimitText)
            StatsRow(model: model, unit: model.frame?.unit ?? "", decimals: model.frame?.decimals, accent: accent)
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
                model.toggleRelative()
            } label: {
                Label("Relative", systemImage: "triangle")
            }
            .tint(model.reference == nil ? nil : accent)
            .buttonStyle(.bordered)
            .disabled(model.frame?.value == nil && model.reference == nil)

            Button {
                model.resetStats()
            } label: {
                Label("Reset", systemImage: "arrow.counterclockwise")
            }

            Spacer()

            Button {
                MiniPanel.shared.show(model: model) {
                    openWindow(id: "main")
                    NSApp.activate()
                }
            } label: {
                Label("Mini Window", systemImage: "pip.enter")
            }

            Menu {
                Button("Export CSV…") { model.exportCSV() }
                Button("Export Chart Image…") { model.exportChartImage() }
                    .disabled(model.samples.count < 2)
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            .fixedSize()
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
    var highlight: Color? = nil
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(white: 0.12)))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(highlight ?? Color.white.opacity(0.06), lineWidth: highlight == nil ? 1 : 2)
            )
    }
}

private struct DisplayCard: View {
    let frame: MeterFrame?
    let mainText: String?
    let referenceText: String?
    let state: LinkState
    let paused: Bool
    let accent: Color
    let alarm: AlarmLevel
    let alarmLimit: String?

    var body: some View {
        Card(highlight: alarm == .ok ? nil : .red) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(NSLocalizedString(frame?.info.title ?? "No reading", comment: "Mode title").uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(1.5)
                        .foregroundStyle(accent)
                    Spacer()
                    if alarm != .ok {
                        Label(alarm == .above ? "Above limit" : "Below limit",
                              systemImage: alarm == .above ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(Color.red.opacity(0.25)))
                            .foregroundStyle(.red)
                        if let alarmLimit {
                            Text(verbatim: alarmLimit)
                                .font(.caption.weight(.semibold)).monospacedDigit()
                                .foregroundStyle(.red)
                        }
                    }
                    if referenceText != nil {
                        Text(verbatim: "Δ REL")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(accent.opacity(0.25)))
                            .foregroundStyle(accent)
                    }
                    if paused {
                        Text("HOLD")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(Color.yellow.opacity(0.25)))
                            .foregroundStyle(.yellow)
                    }
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(verbatim: mainText ?? "– – . – –")
                        .font(.system(size: 104, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.2), value: mainText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(verbatim: frame?.unit ?? "")
                        .font(.system(size: 40, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                }
                .opacity(state == .live || paused ? 1 : 0.35)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(verbatim: "\(mainText ?? "—") \(frame?.unit ?? "")"))
                .accessibilityAddTraits(.updatesFrequently)
                if let referenceText {
                    Text("Reference: \(referenceText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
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
    let decimals: Int?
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
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func stat(_ title: LocalizedStringKey, _ value: Double?) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(value.map(format) ?? "—")
                        .font(.title2.weight(.semibold)).monospacedDigit()
                    Text(unit).font(.caption).foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func format(_ v: Double) -> String {
        guard let decimals else { return MeterModel.format(v) }
        return v.formatted(.number.precision(.fractionLength(decimals)))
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
                    SamplesChart(samples: samples, unit: unit, accent: accent)
                }
            }
            .frame(minHeight: 220)
        }
    }
}

/// Line chart of the readings, shared by the window and the image export.
struct SamplesChart: View {
    let samples: [Sample]
    let unit: String
    let accent: Color

    var body: some View {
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

struct StatusPill: View {
    let state: LinkState

    private var text: LocalizedStringKey { Self.text(for: state) }

    static func text(for state: LinkState) -> LocalizedStringKey {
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}
