// Adapted from UI Library's Peel button, film.ts and sheet.ts.
// Coordinates use points, with positive y down and positive z toward the viewer.
import Foundation
import simd

public enum PeelPhase: Equatable, Sendable {
    case attached, partial, detached
}

struct Film {
    static let camera: Float = 1100
    static let step: Float = 1 / 600
    let mesh: FilmMesh
    let side: Float
    private(set) var room: Point
    private(set) var points: [Vector]
    private(set) var normals: [Vector]
    private(set) var contact: [Float]
    private(set) var glued: Int
    private(set) var held: Int?
    private var anchors: [Vector]
    private var adhesion: [Float]
    private var fixed: [Bool]
    private var velocity, previous: [Vector]
    private var landed: [Bool]
    private var tug: [Float]
    private var pointer = Point.zero, hand = Point.zero, offset = Point.zero
    private var grip = Vector.zero
    private var lift: Float = 0, depth: Float = 46, still: Float = 0, clock: Float = 0
    private let initialCount: Int

    var phase: PeelPhase {
        glued == 0 ? .detached : glued == initialCount ? .attached : .partial
    }

    private var falling: Bool { glued == 0 && held == nil }

    init(room: Point, center: Point, left: Bool, cut: FilmCut = FilmCut()) {
        mesh = FilmMesh(cut: cut)
        self.room = room
        let direction: Float = left ? -1 : 1
        side = direction
        anchors = mesh.rest.map { Vector(center.x + $0.x * direction, center.y + $0.y, 0) }
        let glue = mesh.adhesive
        points = anchors
        adhesion = glue
        contact = glue
        initialCount = glue.filter { $0 == 1 }.count
        glued = initialCount
        fixed = mesh.neighbors.enumerated().map { i, adjacent in
            glue[i] == 1 && adjacent.allSatisfy { glue[$0] == 1 }
        }
        normals = Array(repeating: Vector(0, 0, 1), count: glue.count)
        velocity = Array(repeating: .zero, count: glue.count)
        tug = Array(repeating: 0, count: glue.count)
        landed = Array(repeating: false, count: glue.count)
        previous = anchors
        for i in glue.indices where glue[i] == 0 { points[i].z = 0.6 }
        updateSurface()
    }

    mutating func resize(room: Point, center: Point) {
        self.room = room
        let delta = Vector(center, 0) - anchors[0] + Vector(mesh.rest[0] * Point(side, 1), 0)
        for i in points.indices {
            anchors[i] += delta
            if glued > 0 { points[i] += delta }
        }
        still = 0
    }

    func project(_ p: Vector) -> Point {
        room / 2 + (Point(p.x, p.y) - room / 2) * (Self.camera / (Self.camera - p.z))
    }

    // Choose the foremost loose triangle, then allow a finger-sized margin outside the cut.
    func pick(_ p: Point) -> Int? {
        guard !falling else { return nil }
        let screen = points.map(project)
        var top = -Float.infinity
        var best: Int?
        for face in mesh.faces {
            let a = face.x, b = face.y, c = face.z
            let u = screen[b] - screen[a], v = screen[c] - screen[a], w = p - screen[a]
            let area = u.x * v.y - v.x * u.y
            guard abs(area) > 1e-6 else { continue }
            let s = (w.x * v.y - v.x * w.y) / area
            let t = (u.x * w.y - w.x * u.y) / area
            let r = 1 - s - t
            guard min(r, s, t) >= 0 else { continue }
            let z = points[a].z * r + points[b].z * s + points[c].z * t
            guard z > top, mesh.distance(mesh.rest[a] * r + mesh.rest[b] * s + mesh.rest[c] * t) <= 1 else { continue }
            top = z
            best = [(a, r), (b, s), (c, t)].filter { adhesion[$0.0] == 0 }.max { $0.1 < $1.1 }?.0
        }
        if top.isFinite { return best }
        var distance: Float = 14 * 14
        for i in screen.indices where adhesion[i] == 0 && mesh.solid[i] {
            let d = length_squared(p - screen[i])
            if d < distance { best = i; distance = d }
        }
        return best
    }

    mutating func grab(_ i: Int, at p: Point) {
        held = i
        pointer = p
        hand = p
        grip = points[i]
        offset = project(grip) - p
        lift = grip.z
        still = 0
    }

    mutating func aim(_ p: Point) {
        pointer = simd_clamp(p, .zero, room)
        still = 0
    }

    mutating func drop() {
        held = nil
        still = 0
    }

    // Fixed substeps keep the glue and bend stiffness independent of display refresh rate.
    mutating func advance(_ seconds: Float) -> Bool {
        clock += min(0.05, seconds)
        while clock >= Self.step {
            simulate(Self.step)
            clock -= Self.step
        }
        updateSurface()
        if falling { return points.contains { $0.y <= room.y } }
        if still >= 0.5 && held == nil {
            for i in velocity.indices { velocity[i] = .zero }
            return false
        }
        return true
    }

    private mutating func moveGrip(_ i: Int, _ dt: Float) {
        hand += (pointer - hand) * (1 - exp(-dt / 0.012))
        lift += (30 - lift) * (1 - exp(-dt / 0.07))
        offset *= exp(-dt / 0.08)
        let xy = room / 2 + (hand + offset - room / 2) * (1 - lift / Self.camera)
        let desired = Vector(xy, lift)
        var target = desired
        if glued > 0 {
            // The sheet cannot stretch past its remaining glue. Excess travel pulls at the seam.
            for j in tug.indices { tug[j] = 0 }
            for _ in 0..<2 {
                for j in adhesion.indices where adhesion[j] > 0 {
                    let reach = length(mesh.rest[i] - mesh.rest[j]) + 0.5 + (1 - adhesion[j]) * mesh.gap * 1.5
                    let delta = target - anchors[j]
                    let d = length(delta)
                    if d > reach {
                        target = anchors[j] + delta * (reach / d)
                        tug[j] = 1
                    }
                }
            }
            let excess = length(target - desired)
            for j in tug.indices { tug[j] *= excess }
        }
        let delta = target - grip
        grip += delta * min(1 - exp(-dt / 0.02), 4200 * dt / max(length(delta), 1e-6))
    }

    private mutating func simulate(_ dt: Float) {
        let air = 1 - exp(-5 * dt), drag = exp(-0.9 * dt)
        for i in points.indices {
            if fixed[i] { points[i] = anchors[i]; continue }
            landed[i] = false
            var v = velocity[i]
            v.y += 2400 * dt
            v = (v - normals[i] * (dot(v, normals[i]) * air)) * drag
            previous[i] = points[i]
            points[i] += v * (dt * min(1, 5200 / max(length(v), 1e-6)))
        }
        if let held { moveGrip(held, dt) }
        let limit: Float = held != nil || glued > 0 ? 46 : 14
        depth += (limit - depth) * (1 - exp(-dt / 0.18))
        for sweep in 0..<2 {
            if let held { points[held] = grip }
            if glued > 0 {
                for i in adhesion.indices where !fixed[i] && adhesion[i] > 0 {
                    let s = adhesion[i]
                    points[i] += (anchors[i] - points[i]) / (1 + 0.5 / (s * s))
                }
            }
            solveConstraints(reversed: sweep == 1)
            collide()
        }
        let friction = exp(-30 * dt)
        var fastest: Float = 0
        for i in points.indices where !fixed[i] {
            var v = (points[i] - previous[i]) / dt
            if landed[i] { v.x *= friction; v.z *= friction }
            velocity[i] = v
            fastest = max(fastest, length_squared(v))
        }
        still = fastest < 36 ? still + dt : 0
        if glued > 0 { peel(dt) }
    }

    private mutating func solveConstraints(reversed: Bool) {
        for k in mesh.links.indices {
            let link = mesh.links[reversed ? mesh.links.count - 1 - k : k]
            let i = link.a, j = link.b
            let a: Float = fixed[i] || i == held ? 0 : 1
            let b: Float = fixed[j] || j == held ? 0 : 1
            if a + b == 0 { continue }
            let delta = points[j] - points[i]
            let d = length(delta)
            if d < 1e-6 || (link.tensionOnly && d <= link.length) { continue }
            let correction = delta * ((d - link.length) / (d * (a + b)))
            points[i] += correction * a
            points[j] -= correction * b
        }
        for fold in mesh.folds {
            let i = fold.x, j = fold.y, k = fold.z
            let a: Float = fixed[i] || i == held ? 0 : 1
            let b: Float = fixed[j] || j == held ? 0 : 1
            let c: Float = fixed[k] || k == held ? 0 : 1
            if a + b + c == 0 { continue }
            let error = points[j] - (points[i] + points[k]) * 0.5
            let correction = error / (b + (a + c) * 0.25 + 0.05)
            points[j] -= correction * b
            points[i] += correction * (a * 0.5)
            points[k] += correction * (c * 0.5)
        }
    }

    private mutating func collide() {
        let bottom = falling ? Float.infinity : room.y
        for i in points.indices where !fixed[i] && i != held {
            points[i].z = min(depth, max(adhesion[i] > 0 ? 0 : 0.6, points[i].z))
            if !mesh.solid[i] { continue }
            let inset = room / 2 - (room / 2 - 2) * (1 - points[i].z / Self.camera)
            if points[i].y > bottom - inset.y { landed[i] = true }
            points[i].x = max(inset.x, min(room.x - inset.x, points[i].x))
            points[i].y = max(inset.y, min(bottom - inset.y, points[i].y))
        }
    }

    private mutating func peel(_ dt: Float) {
        let riseLimit: Float = held == nil ? 2.6 : 1.2
        for i in adhesion.indices where adhesion[i] > 0 {
            let tension = held == nil ? 0 : tug[i] / 5
            if fixed[i] && tension <= 1 { continue }
            var pull: Float = 0
            for j in mesh.neighbors[i] where adhesion[j] < adhesion[i] {
                let apart = length(mesh.rest[j] - mesh.rest[i])
                let delta = points[j] - points[i]
                let rise = max(0, delta.z * mesh.gap / apart)
                let stretch = max(0, length(delta) / apart - 1)
                pull = max(pull, rise / riseLimit + stretch / 0.05)
            }
            pull = max(pull + tension, length(points[i] - anchors[i]) / 3)
            if pull <= 1 { continue }
            if adhesion[i] == 1 {
                fixed[i] = false
                for j in mesh.neighbors[i] { fixed[j] = false }
            }
            adhesion[i] = max(0, adhesion[i] - 60 * (pull - 1) * dt)
            if adhesion[i] == 0 { glued -= 1 }
        }
    }

    private mutating func updateSurface() {
        for i in points.indices {
            normals[i] = .zero
            var sum = adhesion[i] * 2
            for j in mesh.neighbors[i] { sum += adhesion[j] }
            contact[i] = sum / Float(mesh.neighbors[i].count + 2)
        }
        for face in mesh.faces {
            let a = face.x, b = face.y, c = face.z
            let n = cross(points[b] - points[a], points[c] - points[a]) * side
            normals[a] += n
            normals[b] += n
            normals[c] += n
        }
        for i in normals.indices {
            normals[i] /= max(1e-6, length(normals[i]))
        }
    }
}
