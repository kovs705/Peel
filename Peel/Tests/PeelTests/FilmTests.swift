import Testing
@testable import Peel

private let center = Point(196, 185)

private func run(_ film: inout Film, frames: Int) {
    for _ in 0..<frames {
        if !film.advance(1.0 / 60) { break }
    }
}

@Test(arguments: [true, false])
func peelAndRelease(left: Bool) throws {
    let sign: Float = left ? -1 : 1
    var film = Film(room: Point(392, 500), center: center, left: left)
    let tab = center + Point(121 * sign, 0)
    #expect(film.pick(center) == nil)
    #expect(film.pick(center - Point(121 * sign, 0)) == nil)
    let index = try #require(film.pick(tab))
    film.grab(index, at: tab)
    film.aim(center + Point(72 * sign, 80))
    run(&film, frames: 35)
    film.drop()
    run(&film, frames: 110)
    #expect(film.phase == .partial)
    let loose = film.project(film.points[index])
    film.grab(try #require(film.pick(loose)), at: loose)
    film.aim(Point(196, 490))
    run(&film, frames: 60)
    #expect(film.phase == .detached)
    film.aim(center)
    run(&film, frames: 60)
    let held = try #require(film.held)
    #expect(abs(film.project(film.points[held]).y - center.y) < 3)
    film.drop()
    #expect(film.pick(center) == nil)
    let falling = film.advance(1.0 / 60)
    #expect(falling)
    run(&film, frames: 180)
    #expect(film.points.allSatisfy { film.project($0).y > film.room.y })
    let moving = film.advance(1.0 / 60)
    #expect(!moving)
    #expect(film.phase == .detached)
}

@Test func restingButton() {
    var film = Film(room: Point(360, 420), center: center, left: false)
    run(&film, frames: 120)
    #expect(film.phase == .attached)
    let busy = film.advance(1.0 / 60)
    #expect(!busy)
    film.resize(room: Point(380, 440), center: center + Point(10, 20))
    #expect(film.pick(center + Point(131, 20)) != nil)
}

@Test(arguments: [true, false])
func customCard(left: Bool) throws {
    let cut = FilmCut(size: Point(240, 112), cornerRadius: 20)
    let sign: Float = left ? -1 : 1
    var film = Film(room: Point(392, 460), center: center, left: left, cut: cut)
    #expect(film.mesh.cut.radius == 17.5)
    #expect(film.mesh.bodyDistance(Point(116, 52)) > 0)
    #expect(film.pick(center) == nil)
    let tab = center + Point(132 * sign, 0)
    let i = try #require(film.pick(tab))
    film.grab(i, at: tab)
    film.aim(Point(196, 454))
    run(&film, frames: 70)
    #expect(film.phase == .detached)
    film.drop()
    run(&film, frames: 180)
    #expect(film.points.allSatisfy { film.project($0).y > film.room.y })
}

@Test func materialTint() {
    #expect(PeelMaterial.transparent.tint == .zero)
    #expect(PeelMaterial.blurred.tint == .zero)
    #expect(PeelMaterial.color(hex: "#00aBff").tint == SIMD4<Float>(0, 171.0 / 255, 1, 1))
    #expect(PeelMaterial.color(hex: "#000000").tint == SIMD4<Float>(0, 0, 0, 1))
    for invalid in ["", "#F005", "000000", "#+01234", "#12345Z"] {
        #expect(PeelMaterial.color(hex: invalid).tint == .zero)
    }
}
