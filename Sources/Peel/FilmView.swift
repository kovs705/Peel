#if os(iOS)
import SwiftUI
import MetalKit

struct FilmLayer: UIViewRepresentable {
    let left: Bool
    let center: CGPoint
    var cut = FilmCut()
    let onChange: (PeelPhase) -> Void

    func makeUIView(context: Context) -> FilmView {
        FilmView(left: left, cut: cut)
    }

    func updateUIView(_ view: FilmView, context: Context) {
        view.onChange = onChange
        view.buttonCenter = center
    }
}

final class FilmView: MTKView {
    private let left: Bool
    private let cut: FilmCut
    private var film: Film?
    private var renderer: FilmRenderer?
    private var timestamp: CFTimeInterval?
    private var activeTouch: UITouch?
    var onChange: ((PeelPhase) -> Void)?
    var buttonCenter: CGPoint = .zero {
        didSet { if oldValue != buttonCenter { setNeedsLayout() } }
    }

    init(left: Bool, cut: FilmCut = FilmCut()) {
        self.cut = cut
        self.left = left
        super.init(frame: .zero, device: MTLCreateSystemDefaultDevice())
        backgroundColor = .clear
        clearColor = MTLClearColorMake(0, 0, 0, 0)
        isOpaque = false
        isPaused = true
        preferredFramesPerSecond = 60
        isAccessibilityElement = false
        guard let device else { return }
        sampleCount = device.supportsTextureSampleCount(4) ? 4 : 1
        do {
            renderer = try FilmRenderer(device: device, samples: sampleCount)
        } catch {
            // Keep the underlying SwiftUI action available if the GPU cannot render the film.
            print("Peel renderer unavailable: \(error)")
        }
    }

    required init(coder: NSCoder) { fatalError("Use init(left:)") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard renderer != nil, bounds.width > 0, bounds.height > 0 else { return }
        let size = Point(Float(bounds.width), Float(bounds.height))
        let center = Point(buttonCenter)
        if film == nil {
            film = Film(room: size, center: center, left: left, cut: cut)
        } else {
            film?.resize(room: size, center: center)
        }
        wake()
    }

    private func wake() {
        if isPaused {
            timestamp = nil
            isPaused = false
        }
    }

    override func draw(_ rect: CGRect) {
        guard let renderer, film != nil else { return }
        let now = CACurrentMediaTime()
        let dt = timestamp.map { now - $0 } ?? 1 / 60
        timestamp = now
        let phase = film?.phase
        let busy = film?.advance(Float(dt)) ?? false
        guard let film else { return }
        if phase != film.phase { onChange?(film.phase) }
        if renderer.draw(film, in: self) && !busy { isPaused = true }
    }

    // Touches on stuck plastic must reach the actual button below this transparent view.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.contains(point) && film?.pick(Point(point)) != nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard activeTouch == nil, let touch = touches.first else { return }
        let p = Point(touch.location(in: self))
        guard let i = film?.pick(p) else { return }
        activeTouch = touch
        film?.grab(i, at: p)
        wake()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let activeTouch, touches.contains(activeTouch) else { return }
        film?.aim(Point(activeTouch.location(in: self)))
        wake()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let activeTouch, touches.contains(activeTouch) else { return }
        self.activeTouch = nil
        film?.drop()
        wake()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }
}

private extension SIMD2 where Scalar == Float {
    init(_ point: CGPoint) { self.init(Float(point.x), Float(point.y)) }
}

@MainActor
private final class FilmRenderer {
    // Layout matches Particle and Scene in Film.metal.
    struct Particle {
        let point, normal: Vector
        let rest: Point
        let contact: Float
    }
    struct Scene {
        let size: Point
        let halfBody: Point
        let camera = Film.camera
        let radius: Float
    }

    private let pipeline: MTLRenderPipelineState
    private let queue: MTLCommandQueue

    init(device: MTLDevice, samples: Int) throws {
        guard let queue = device.makeCommandQueue() else { throw CocoaError(.featureUnsupported) }
        self.queue = queue
        let library = try device.makeDefaultLibrary(bundle: .module)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "surfaceVertex")
        descriptor.fragmentFunction = library.makeFunction(name: "shadeFilm")
        descriptor.rasterSampleCount = samples
        let color = descriptor.colorAttachments[0]!
        color.pixelFormat = .bgra8Unorm
        color.isBlendingEnabled = true
        color.sourceRGBBlendFactor = .one
        color.sourceAlphaBlendFactor = .one
        color.destinationRGBBlendFactor = .oneMinusSourceAlpha
        color.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        pipeline = try device.makeRenderPipelineState(descriptor: descriptor)
    }

    func draw(_ film: Film, in view: MTKView) -> Bool {
        let particles = film.points.indices.map {
            Particle(point: film.points[$0], normal: film.normals[$0],
                     rest: film.mesh.rest[$0], contact: film.contact[$0])
        }
        // Sort folded layers back to front for premultiplied transparency.
        let faces = film.mesh.faces.map { face in
            (face, film.points[face.x].z + film.points[face.y].z + film.points[face.z].z)
        }.sorted { $0.1 < $1.1 }
        var indices = [UInt16]()
        indices.reserveCapacity(faces.count * 3)
        for (face, _) in faces {
            indices.append(UInt16(face.x))
            indices.append(UInt16(face.y))
            indices.append(UInt16(face.z))
        }
        guard let vertices = queue.device.makeBuffer(bytes: particles, length: particles.count * MemoryLayout<Particle>.stride),
              let triangles = queue.device.makeBuffer(bytes: indices, length: indices.count * MemoryLayout<UInt16>.stride),
              let buffer = queue.makeCommandBuffer(), let pass = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable, let encoder = buffer.makeRenderCommandEncoder(descriptor: pass)
        else { return false }
        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBuffer(vertices, offset: 0, index: 0)
        var scene = Scene(size: film.room, halfBody: film.mesh.cut.halfSize, radius: film.mesh.cut.radius)
        encoder.setVertexBytes(&scene, length: MemoryLayout<Scene>.stride, index: 1)
        encoder.setFragmentBytes(&scene, length: MemoryLayout<Scene>.stride, index: 1)
        for shadowPass in [true, false] {
            var shadow = shadowPass
            encoder.setFragmentBytes(&shadow, length: MemoryLayout<Bool>.size, index: 2)
            encoder.drawIndexedPrimitives(type: .triangle, indexCount: indices.count, indexType: .uint16,
                                          indexBuffer: triangles, indexBufferOffset: 0,
                                          instanceCount: shadow ? 9 : 1, baseVertex: 0, baseInstance: shadow ? 0 : 9)
        }
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
        return true
    }
}
#endif
