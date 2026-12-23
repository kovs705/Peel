import ExpoModulesCore

extension PeelMaterial {
    init(_ value: String) {
        switch value {
        case "transparent": self = .transparent
        case "blurred": self = .blurred
        default: self = .color(hex: value)
        }
    }
}

public final class ExpoPeelModule: Module {
    public func definition() -> ModuleDefinition {
        Name("ExpoPeel")

        View(PeelHostView.self) {
            Events("onPeelPress", "onPeelPhase")
            Prop("material") { (view, value: String) in view.material = PeelMaterial(value) }
            Prop("buttonLabel") { (view, value: String) in view.label = value }
            Prop("doneLabel") { (view, value: String) in view.done = value }
            Prop("tabSide") { (view, value: String) in view.left = value == "left" }
            Prop("edgeStyle") { (view, value: String) in view.lined = value == "lined" }
            Prop("resetToken") { (view, value: String) in view.resetToken = value }
            Prop("isDisabled") { (view, value: Bool) in view.disabled = value }
            Prop("handlesPress") { (view, value: Bool) in view.handlesPress = value }
            OnViewDidUpdateProps { (view: PeelHostView) in view.updateButton() }
        }
    }
}

public final class ExpoPeelOverlayModule: Module {
    public func definition() -> ModuleDefinition {
        Name("ExpoPeelOverlay")
        View(PeelOverlayView.self) {
            Events("onPeelPhase")
            Prop("material") { (view, value: String) in view.material = PeelMaterial(value) }
            Prop("faceWidth") { (view, value: Float) in view.width = value }
            Prop("faceHeight") { (view, value: Float) in view.height = value }
            Prop("cornerRadius") { (view, value: Float) in view.radius = value }
            Prop("tabSide") { (view, value: String) in view.left = value == "left" }
            Prop("resetToken") { (view, value: String) in view.token = value }
            OnViewDidUpdateProps { (view: PeelOverlayView) in view.updateFilm() }
        }
    }
}
