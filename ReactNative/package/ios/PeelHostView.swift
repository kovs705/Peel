import ExpoModulesCore
import SwiftUI

// SwiftPM normally generates this accessor. CocoaPods embeds the same
// compiled Metal library in a named bundle in the app or framework.
extension Bundle {
    static let module: Bundle = {
        for parent in [Bundle(for: PeelHostView.self), .main] {
            if let url = parent.url(forResource: "ExpoPeelShaders", withExtension: "bundle"),
               let bundle = Bundle(url: url) { return bundle }
        }
        return .main
    }()
}

private struct FilmIdentity: Hashable {
    let left: Bool
    let token: String
}

final class PeelHostView: ExpoView {
    let onPeelPress = EventDispatcher()
    let onPeelPhase = EventDispatcher()
    var label = "Save"
    var done = "Saved"
    var left = false
    var material = PeelMaterial.transparent
    var lined = true
    var resetToken = ""
    var disabled = false
    var handlesPress = false

    private var identity: FilmIdentity?
    private var phase = PeelPhase.attached
    private let host = UIHostingController(rootView: AnyView(EmptyView()))

    required init(appContext: AppContext? = nil) {
        super.init(appContext: appContext)
        clipsToBounds = true
        host.safeAreaRegions = []
        host.view.backgroundColor = .clear
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        var responder = next
        while responder != nil && !(responder is UIViewController) {
            responder = responder?.next
        }
        let parent = window == nil ? nil : responder as? UIViewController
        guard parent !== host.parent else { return }
        if host.parent != nil {
            host.willMove(toParent: nil)
            host.view.removeFromSuperview()
            host.removeFromParent()
        }
        if let parent {
            parent.addChild(host)
            host.view.frame = bounds
            addSubview(host.view)
            host.didMove(toParent: parent)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        host.view.frame = bounds
    }

    func updateButton() {
        let id = FilmIdentity(left: left, token: resetToken)
        if identity != id {
            identity = id
            report(.attached)
        }
        let action: (() -> Void)? = handlesPress ? { [weak self] in self?.onPeelPress() } : nil
        let button = PeelButton(label, done: done, tab: left ? .left : .right,
                                edge: lined ? .lined : .plain, material: material, onPhaseChange: { [weak self] next in
            guard let self, self.identity == id else { return }
            self.report(next)
        }, action: action)
        host.view.isUserInteractionEnabled = !disabled
        host.rootView = AnyView(button.id(id).disabled(disabled).opacity(disabled ? 0.5 : 1))
    }

    private func report(_ next: PeelPhase) {
        guard phase != next else { return }
        phase = next
        onPeelPhase(["phase": String(describing: next)])
    }
}
