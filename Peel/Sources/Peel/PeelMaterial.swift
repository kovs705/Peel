/// The finish of the peelable sheet. Use an opaque sRGB color such as "#FF7043".
public enum PeelMaterial: Equatable, Sendable {
    case transparent
    case blurred
    case color(hex: String)

    var tint: SIMD4<Float> {
        guard case let .color(hex) = self, hex.utf8.count == 7, hex.first == "#",
              hex.dropFirst().allSatisfy(\.isHexDigit),
              let rgb = UInt32(hex.dropFirst(), radix: 16) else { return .zero }
        return SIMD4(Float(rgb >> 16), Float((rgb >> 8) & 255), Float(rgb & 255), 255) / 255
    }
}
