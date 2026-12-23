import SwiftUI
import Peel

@main
struct PeelDemoApp: App {
    var body: some Scene {
        WindowGroup {
            PeelPlayground()
                .preferredColorScheme(.dark)
        }
    }
}

struct PeelPlayground: View {
    enum Example: String, CaseIterable {
        case save = "Save", copy = "Copy", send = "Send"
        var done: String {
            switch self {
            case .save: "Saved"
            case .copy: "Copied"
            case .send: "Sent"
            }
        }
    }

    enum Finish: String, CaseIterable { case clear = "Clear", blur = "Blur", color = "Color" }
    @State private var finish = Finish.clear
    @State private var hex = "#FF7043"

    private var material: PeelMaterial {
        switch finish {
        case .clear: .transparent
        case .blur: .blurred
        case .color: .color(hex: hex)
        }
    }

    @State private var example = Example.save
    @State private var tab = PeelButton.Tab.right
    @State private var edge = PeelButton.Edge.lined
    @State private var phase = PeelPhase.attached
    @State private var reset = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Peel button")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                Spacer()
                Button {
                    phase = .attached
                    reset += 1
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.09), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Start again")
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Spacer(minLength: 0)

            VStack(spacing: 16) {
                Label(hint, systemImage: phase == .detached ? "arrow.counterclockwise" : "hand.point.up.left")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.2), value: phase)
                    .frame(minHeight: 26)
                VStack(spacing: 0) {
                    row("Material", "square.stack.3d.up") {
                        Picker("Material", selection: $finish) {
                            ForEach(Finish.allCases, id: \.self) { item in Text(item.rawValue).tag(item) }
                        }
                        .pickerStyle(.segmented)
                    }
                    if finish == .color {
                        Divider()
                        row("Hex color", "number") {
                            TextField("#RRGGBB", text: $hex)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .multilineTextAlignment(.trailing)
                                .monospaced()
                                .accessibilityLabel("Hex color")
                        }
                    }
                    Divider()
                    row("Label", "textformat") {
                        Picker("Label", selection: $example) {
                            ForEach(Example.allCases, id: \.self) { item in Text(item.rawValue).tag(item) }
                        }
                        .pickerStyle(.menu)
                        .tint(.white)
                    }
                    Divider()
                    row("Pull tab", "arrow.left.and.right") {
                        Picker("Pull tab", selection: $tab) {
                            Text("Left").tag(PeelButton.Tab.left)
                            Text("Right").tag(PeelButton.Tab.right)
                        }
                        .pickerStyle(.segmented)
                    }
                    Divider()
                    row("Edge", "capsule") {
                        Picker("Edge", selection: $edge) {
                            Text("Lined").tag(PeelButton.Edge.lined)
                            Text("Plain").tag(PeelButton.Edge.plain)
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .labelsHidden()
                .padding(.horizontal, 16)
                .background(Color(white: 0.135), in: RoundedRectangle(cornerRadius: 24))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
        }
        .background {
            PeelButton(example.rawValue, done: example.done, tab: tab, edge: edge,
                       material: material, onPhaseChange: { phase = $0 })
                .id(reset)
                .background { GridBackdrop() }
                .ignoresSafeArea(edges: .bottom)
        }
        .onChange(of: finish) {
            if phase == .detached { phase = .attached; reset += 1 }
        }
        .background(Color(red: 0.073, green: 0.074, blue: 0.084).ignoresSafeArea())
    }

    private var hint: String {
        switch phase {
        case .attached: "Drag the tab down or tap the button."
        case .partial: "Pull the loose film down to peel it off."
        case .detached: "Tap ↺ to replace the film."
        }
    }

    private func row<Control: View>(_ title: String, _ symbol: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(Color(red: 0.46, green: 0.64, blue: 1))
                .frame(width: 24)
            Text(title)
                .font(.body.weight(.medium))
            Spacer(minLength: 0)
            control().frame(maxWidth: 190, alignment: .trailing)
        }
        .frame(minHeight: 56)
    }
}

private struct GridBackdrop: View {
    var body: some View {
        Canvas { context, size in
            var dots = Path()
            for x in stride(from: size.width / 2, through: size.width, by: 22) {
                for y in stride(from: 12.0, through: size.height, by: 22) {
                    dots.addEllipse(in: CGRect(x: x - 1, y: y - 1, width: 2, height: 2))
                    if x > size.width / 2 {
                        dots.addEllipse(in: CGRect(x: size.width - x - 1, y: y - 1, width: 2, height: 2))
                    }
                }
            }
            context.fill(dots, with: .color(.white.opacity(0.1)))
        }
        .mask(LinearGradient(colors: [.clear, .white, .white, .clear], startPoint: .top, endPoint: .bottom))
        .allowsHitTesting(false)
    }
}

#Preview { PeelPlayground().preferredColorScheme(.dark) }
