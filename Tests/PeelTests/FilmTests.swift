import Testing
@testable import Peel

private let center = Point(196, 185)

private func run(_ film: inout Film, frames: Int) {
    for _ in 0..<frames {
        if !film.advance(1.0 / 60) { break }
    }
}

@Test(arguments: [true, false])
func peelAndRecover(left: Bool) throws {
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
    film.drop()
    run(&film, frames: 180)
    let floor = film.points.indices.filter { film.mesh.solid[$0] }
        .map { film.project(film.points[$0]) }.max { $0.y < $1.y }!
    #expect(floor.y > 493 && floor.y <= 499)
    let picked = try #require(film.pick(floor))
    film.grab(picked, at: floor)
    film.aim(center)
    run(&film, frames: 60)
    #expect(abs(film.project(film.points[picked]).y - center.y) < 3)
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
}
