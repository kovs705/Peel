import ExpoModulesCore
import UIKit

// The content remains a normal React Native subtree below this transparent
// surface. Only a grab on the pull tab or loose film belongs to Metal.
final class PeelOverlayView: ExpoView {
    let onPeelPhase = EventDispatcher()
    var width: Float = 0
    var height: Float = 0
    var radius: Float = 0
    var left = false
    var material = PeelMaterial.transparent
    var token = ""

    private struct Identity: Equatable {
        let cut: FilmCut
        let left: Bool
        let token: String
    }
    private var identity: Identity?
    private var surface: FilmView?
    private var phase = PeelPhase.attached

    func updateFilm() {
        guard width > 0, height > 0 else { return }
        let cut = FilmCut(size: Point(width, height), cornerRadius: radius)
        let next = Identity(cut: cut, left: left, token: token)
        guard identity != next else { surface?.material = material; return }
        identity = next
        surface?.removeFromSuperview()
        let view = FilmView(left: left, cut: cut)
        view.material = material
        view.onChange = { [weak self] phase in
            guard let self, self.identity == next else { return }
            self.report(phase)
        }
        surface = view
        addSubview(view)
        setNeedsLayout()
        report(.attached)
    }

    private func report(_ next: PeelPhase) {
        guard phase != next else { return }
        phase = next
        onPeelPhase(["phase": String(describing: next)])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        surface?.buttonCenter = CGPoint(x: bounds.midX, y: bounds.height * 0.4)
        surface?.frame = bounds
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        surface?.hitTest(point, with: event)
    }
}
