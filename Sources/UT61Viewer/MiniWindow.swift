import AppKit
import SwiftUI

/// Floating panel that stays visible on every desktop, including over full-screen apps.
/// A regular window cannot do that; a non-activating panel marked as full-screen auxiliary can.
@MainActor
final class MiniPanel {
    static let shared = MiniPanel()

    private var panel: NSPanel?

    func show(model: MeterModel, openMain: @escaping () -> Void) {
        if panel == nil {
            panel = makePanel(model: model, openMain: openMain)
        }
        panel?.orderFrontRegardless()
    }

    private func makePanel(model: MeterModel, openMain: @escaping () -> Void) -> NSPanel {
        let hosting = NSHostingView(rootView: MiniView(openMain: openMain).environmentObject(model))
        let size = hosting.fittingSize
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.nonactivatingPanel, .titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.title = "UT61 Viewer Mini"
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.contentView = hosting

        if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: screen.maxX - size.width - 16, y: screen.maxY - size.height - 16))
        }
        return panel
    }
}

/// Compact reading shown in the mini panel. Double-click opens the main window.
struct MiniView: View {
    @EnvironmentObject private var model: MeterModel
    let openMain: () -> Void

    private var accent: Color {
        model.frame.map { ContentView.accent(for: $0.info.kind) } ?? .gray
    }

    private var live: Bool { model.state == .live || model.paused }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Circle()
                    .fill(live ? Color.green : Color.yellow)
                    .frame(width: 6, height: 6)
                Text(NSLocalizedString(model.frame?.info.title ?? "No reading", comment: "Mode title").uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(accent)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if model.paused {
                    Text("HOLD")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.yellow)
                }
                if model.alarm != .ok {
                    Image(systemName: model.alarm == .above ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.red)
                        .accessibilityLabel(model.alarm == .above ? "Above limit" : "Below limit")
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(verbatim: model.mainText ?? "– –.– –")
                    .font(.system(size: 40, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.2), value: model.mainText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(verbatim: model.frame?.unit ?? "")
                    .font(.system(size: 18, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .opacity(live ? 1 : 0.4)
        }
        .padding(.horizontal, 14)
        .padding(.top, 22)
        .padding(.bottom, 10)
        .frame(width: 240, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(white: 0.08).opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(model.alarm == .ok ? Color.white.opacity(0.08) : .red,
                              lineWidth: model.alarm == .ok ? 1 : 2)
        )
        .preferredColorScheme(.dark)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityAction(named: Text("Open UT61 Viewer"), openMain)
        .onTapGesture(count: 2, perform: openMain)
    }
}
