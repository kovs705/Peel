#if os(iOS)
import SwiftUI

/// Places a peelable sheet over the measured bounds of the content.
/// Size the outer view generously so the sheet has room to fall.
public struct PeelView<Content: View>: View {
    private struct SheetID: Hashable {
        let cut: FilmCut
        let left: Bool
        let resetKey: Int
    }

    private let cornerRadius: CGFloat
    private let tab: PeelButton.Tab
    private let resetKey: Int
    private let material: PeelMaterial
    private let onPhaseChange: (PeelPhase) -> Void
    private let content: Content
    @State private var size = CGSize.zero
    @State private var phase = PeelPhase.attached

    public init(cornerRadius: CGFloat = 0, tab: PeelButton.Tab = .right, resetKey: Int = 0,
                material: PeelMaterial = .transparent,
                onPhaseChange: @escaping (PeelPhase) -> Void = { _ in },
                @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.tab = tab
        self.resetKey = resetKey
        self.material = material
        self.onPhaseChange = onPhaseChange
        self.content = content()
    }

    private func report(_ next: PeelPhase) {
        guard phase != next else { return }
        phase = next
        onPhaseChange(next)
    }

    public var body: some View {
        let cut = FilmCut(size: Point(Float(size.width), Float(size.height)),
                          cornerRadius: Float(cornerRadius))
        let sheet = SheetID(cut: cut, left: tab == .left, resetKey: resetKey)
        GeometryReader { room in
            let center = CGPoint(x: room.size.width / 2, y: room.size.height * 0.4)
            content
                .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
                .position(center)
            if size.width > 0 && size.height > 0 {
                FilmLayer(left: sheet.left, center: center, cut: cut, material: material, onChange: report)
                    .frame(width: room.size.width, height: room.size.height)
                    .id(sheet)
                    .accessibilityHidden(true)
            }
        }
        .clipped()
        .onChange(of: sheet) { report(.attached) }
    }
}
#endif
