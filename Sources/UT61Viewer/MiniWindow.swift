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

    func close() {
        panel?.orderOut(nil)
    }

    private func makePanel(model: MeterModel, openMain: @escaping () -> Void) -> NSPanel {
        let panel = MiniNSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        let view = MiniView(openMain: openMain, close: { [weak self] in self?.close() })
        let hosting = MiniHostingView(rootView: view.environmentObject(model))
        hosting.onDoubleClick = openMain
        let size = hosting.fittingSize
        panel.setContentSize(size)
        panel.contentView = hosting
        panel.title = "UT61 Viewer Mini"
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true

        if !panel.setFrameUsingName("MiniPanel"), let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: screen.maxX - size.width - 16, y: screen.maxY - size.height - 16))
        }
        panel.setFrameAutosaveName("MiniPanel")
        return panel
    }
}

/// Borderless panels refuse key status by default, which blocks clicks on their buttons.
private final class MiniNSPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Moves the panel with the native window drag. SwiftUI keeps the mouse events,
/// so AppKit's "movable by background" does not work on a hosting view.
private final class MiniHostingView<Content: View>: NSHostingView<Content> {
    var onDoubleClick: (() -> Void)?

    /// Top-right corner where the close button lives; clicks there go to SwiftUI.
    private var closeButtonArea: NSRect {
        NSRect(x: bounds.maxX - 40, y: isFlipped ? 0 : bounds.maxY - 34, width: 40, height: 34)
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if closeButtonArea.contains(point) {
            super.mouseDown(with: event)
        } else if event.clickCount == 2 {
            onDoubleClick?()
        } else {
            window?.performDrag(with: event)
            window?.saveFrame(usingName: "MiniPanel")
        }
    }
}

/// Compact reading shown in the mini panel. Drag to move, double-click to open the main window.
struct MiniView: View {
    @EnvironmentObject private var model: MeterModel
    let openMain: () -> Void
    let close: () -> Void
    @State private var hovering = false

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
                Button(action: close) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Close")
                .accessibilityLabel("Close")
                .opacity(hovering ? 1 : 0.35)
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
        .padding(.top, 10)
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
        .accessibilityAction(named: Text("Close"), close)
        .onHover { hovering = $0 }
        .contextMenu {
            Button("Open UT61 Viewer", action: openMain)
            Button("Close", action: close)
        }

    }
}
