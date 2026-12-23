// Swift port of UI Library's Peel button (film.ts), https://uilibrary.dev/lab?open=peel
import simd

typealias Point = SIMD2<Float>
typealias Vector = SIMD3<Float>

struct FilmCut: Hashable {
    var size = Point(220, 84)
    var cornerRadius: Float = 42

    var halfSize: Point { simd_max(size / 2 - Point(repeating: 2.5), Point(repeating: 1)) }
    var radius: Float { max(0, min(cornerRadius - 2.5, halfSize.x, halfSize.y)) }
}

struct FilmMesh {
    struct Link {
        let a, b: Int
        let length: Float
        let tensionOnly: Bool
    }

    // Local coordinates always point toward the pull tab. Mirror only on placement.
    let cut: FilmCut
    let gap: Float
    var rest: [Point] = []
    var solid: [Bool] = []
    var edgeDistance: [Float] = []
    var adhesive: [Float] = []
    var faces: [SIMD3<Int>] = []
    var links: [Link] = []
    var folds: [SIMD3<Int>] = []
    var neighbors: [[Int]] = []

    func bodyDistance(_ p: Point) -> Float {
        let q = simd_abs(p) - cut.halfSize + Point(repeating: cut.radius)
        return length(simd_max(q, .zero)) + min(max(q.x, q.y), 0) - cut.radius
    }

    func distance(_ p: Point) -> Float {
        let body = bodyDistance(p)
        let q = simd_abs(p - Point(cut.halfSize.x + 5, 0)) - Point(11, 2)
        let tab = length(simd_max(q, .zero)) + min(max(q.x, q.y), 0) - 8
        let blend = max(6 - abs(body - tab), 0)
        return min(body, tab) - blend * blend / 24
    }

    init(cut: FilmCut) {
        self.cut = cut
        // Keep the grid fine enough to include the pull tab on taller views.
        let rows = max(4, min(14, Int((cut.halfSize.y / 3).rounded()) + 1),
                       Int(ceil(cut.halfSize.y / 6)) + 1)
        gap = cut.halfSize.y * 2 / Float(rows - 1)
        let columns = Int(ceil((cut.halfSize.x * 2 + 24) / gap)) + 4
        let grid = (0..<(columns * rows)).map { i in
            Point(Float(i % columns - 1), Float(i / columns)) * gap - cut.halfSize
        }
        let distances = grid.map(distance)
        var ids = [Int](repeating: -1, count: grid.count)
        var cells: [Int] = []
        // Include a border around the cut so the fragment shader can antialias it.
        for i in grid.indices where i % columns < columns - 1 && i / columns < rows - 1 {
            let corners = [i, i + 1, i + columns, i + columns + 1]
            guard corners.contains(where: { distances[$0] < 0.5 }) else { continue }
            cells.append(i)
            for index in corners { ids[index] = 0 }
        }
        for i in grid.indices where ids[i] >= 0 {
            ids[i] = rest.count
            let p = grid[i]
            rest.append(p)
            solid.append(distances[i] <= 1.5)
            edgeDistance.append(distances[i])
            let tab = bodyDistance(p) > 0.5 && p.x > cut.halfSize.x - gap
                && abs(p.y) < 10 + 1.5 * gap
            adhesive.append(tab ? 0 : 1)
        }
        for i in cells {
            let a = ids[i], b = ids[i + 1], c = ids[i + columns], d = ids[i + columns + 1]
            if (i % columns + i / columns).isMultiple(of: 2) {
                faces += [.init(a, b, d), .init(a, d, c)]
            } else {
                faces += [.init(a, b, c), .init(b, d, c)]
            }
        }
        for i in grid.indices where ids[i] >= 0 {
            func at(_ dx: Int, _ dy: Int) -> Int {
                let x = i % columns + dx, y = i / columns + dy
                guard (0..<columns).contains(x), (0..<rows).contains(y) else { return -1 }
                return ids[y * columns + x]
            }
            let n = ids[i]
            for span in [1, 3, 9] {
                link(n, at(span, 0), span > 1)
                link(n, at(0, span), span > 1)
            }
            for span in [1, 4] {
                link(n, at(span, span), span > 1)
                link(at(span, 0), at(0, span), span > 1)
            }
            var adjacent: [Int] = []
            for (x, y) in [(1, 0), (0, 1), (1, 1), (1, -1)] {
                let a = at(-x, -y), b = at(x, y)
                if a >= 0 { adjacent.append(a) }
                if b >= 0 { adjacent.append(b) }
                if a >= 0 && b >= 0 { folds.append(.init(a, n, b)) }
            }
            neighbors.append(adjacent)
        }
    }

    private mutating func link(_ a: Int, _ b: Int, _ tensionOnly: Bool) {
        guard a >= 0 && b >= 0 else { return }
        links.append(Link(a: a, b: b, length: length(rest[b] - rest[a]), tensionOnly: tensionOnly))
    }
}
