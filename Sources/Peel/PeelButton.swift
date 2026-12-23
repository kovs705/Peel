#if os(iOS)
import SwiftUI

/// A 220 × 84 button inside a flexible play area. Released film falls through the bottom edge.
/// Give it at least 280 points of width and enough height to pull the film free.
public struct PeelButton: View {
    public enum Tab: Sendable { case left, right }
    public enum Edge: Sendable { case lined, plain }

    private let label: String
    private let done: String
    private let tab: Tab
    private let edge: Edge
    private let material: PeelMaterial
    private let onPhaseChange: (PeelPhase) -> Void
    private let action: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var saved = false
    @State private var pressed = false
    @State private var phase = PeelPhase.attached

    /// With an action, the label stays unchanged. Without one, show `done` for 1.6 seconds.
    public init(_ label: String = "Save", done: String = "Saved",
                tab: Tab = .right, edge: Edge = .lined,
                material: PeelMaterial = .transparent,
                onPhaseChange: @escaping (PeelPhase) -> Void = { _ in },
                action: (() -> Void)? = nil) {
        self.label = label
        self.done = done
        self.tab = tab
        self.edge = edge
        self.material = material
        self.onPhaseChange = onPhaseChange
        self.action = action
    }

    public var body: some View {
        GeometryReader { proxy in
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height * 0.4)
            let anchor = UnitPoint(x: 0.5, y: 0.4)
            let spring = pressed ? Animation.easeOut(duration: 0.12) : .spring(duration: 0.55, bounce: 0.28)
            ZStack(alignment: .topLeading) {
                Button {
                    if let action { action() } else { saved = true }
                } label: {
                    Text(saved ? done : label)
                        .font(.system(size: 24, weight: .semibold))
                        .tracking(-0.2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(width: 220, height: 84)
                        .background {
                            Capsule().fill(LinearGradient(
                                colors: [Color(red: 79/255, green: 123/255, blue: 1),
                                         Color(red: 43/255, green: 89/255, blue: 234/255)],
                                startPoint: .top, endPoint: .bottom))
                        }
                        .overlay {
                            Capsule().strokeBorder(.linearGradient(
                                colors: [.white.opacity(0.26), .clear, .black.opacity(0.2)],
                                startPoint: .top, endPoint: .bottom), lineWidth: 1)
                                .padding(edge == .lined ? 1.5 : 0)
                            if edge == .lined {
                                Capsule().strokeBorder(Color(red: 36/255, green: 67/255, blue: 181/255), lineWidth: 1.5)
                            }
                        }
                        .contentShape(Capsule())
                        .shadow(color: .blue.opacity(0.32), radius: pressed ? 4 : 9, y: pressed ? 3 : 7)
                        .contentTransition(.interpolate)
                        .animation(reduceMotion ? nil : .snappy(duration: 0.26), value: saved)
                }
                .buttonStyle(PressStyle(pressed: $pressed))
                .scaleEffect(pressed && !reduceMotion ? 0.965 : 1)
                .animation(reduceMotion ? nil : spring, value: pressed)
                .position(center)

                FilmLayer(left: tab == .left, center: center, material: material) { next in
                    phase = next
                    onPhaseChange(next)
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .id(tab)
                .scaleEffect(pressed && !reduceMotion && phase == .attached ? 0.965 : 1, anchor: anchor)
                .animation(reduceMotion ? nil : spring, value: pressed)
                .accessibilityHidden(true)
            }
        }
        .onChange(of: tab) {
            phase = .attached
            onPhaseChange(.attached)
        }
        .task(id: saved) {
            guard saved else { return }
            do {
                try await Task.sleep(for: .milliseconds(1600))
                saved = false
            } catch { return }
        }
    }

    private struct PressStyle: ButtonStyle {
        @Binding var pressed: Bool
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.onChange(of: configuration.isPressed) { pressed = configuration.isPressed }
        }
    }
}
#endif
