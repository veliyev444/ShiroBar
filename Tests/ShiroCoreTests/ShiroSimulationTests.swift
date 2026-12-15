import Testing
@testable import ShiroCore

@Suite("ShiroSimulation Behavior & Mood Tests")
struct ShiroSimulationTests {
    @Test("Shiro walks and stays within Touch Bar bounds")
    func walksWithinBounds() {
        let sim = ShiroSimulation(theme: .cozyRoom, stageWidth: 320.0, seed: 42)
        let startX = sim.x

        for _ in 0..<240 {
            sim.tick(dt: 1.0 / 60.0)
            #expect(sim.x >= sim.edgePadding)
            #expect(sim.x <= sim.stageWidth - sim.edgePadding)
        }

        #expect(sim.x != startX)
    }

    @Test("Single tap on Shiro gently pets her with hearts")
    func singleTapPetsShiro() {
        let sim = ShiroSimulation(theme: .cozyRoom, stageWidth: 685.0, seed: 11)
        sim.handleTap(at: sim.x + 3.0)

        #expect(sim.state == .petted)
        #expect(sim.expression == .happy)
        #expect(sim.stats.petsCount == 1)
        #expect(sim.particles.contains(where: { $0.kind == .heart }))
    }

    @Test("Rapid poking makes Shiro angry, then sulk, and gentle petting reconciles her")
    func rapidPokeTriggersAngerThenSulkAndReconcile() {
        let sim = ShiroSimulation(theme: .cozyRoom, stageWidth: 685.0, seed: 22)

        sim.handleTap(at: sim.x)
        sim.tick(dt: 0.25)
        sim.handleTap(at: sim.x)
        sim.tick(dt: 0.25)
        sim.handleTap(at: sim.x)

        #expect(sim.state == .angry)
        #expect(sim.expression == .angry)
        #expect(sim.stats.angerCount == 1)
        #expect(sim.particles.contains(where: { $0.kind == .angerMark }))

        // Wait through angry phase -> should transition into cute sulking
        for _ in 0..<180 {
            sim.tick(dt: 1.0 / 60.0)
        }
        #expect(sim.state == .sulking)

        // Gentle tap/pet cheers her right back up!
        sim.handleTap(at: sim.x)
        #expect(sim.state == .petted)
        #expect(sim.expression == .happy)
    }

    @Test("Poking Shiro while sleeping wakes her up angry")
    func pokeWhileSleepingMakesAngry() {
        let sim = ShiroSimulation(theme: .minimalOLED, stageWidth: 685.0, seed: 33)
        sim.toggleSleep()
        #expect(sim.state == .sleeping)
        #expect(sim.expression == .sleeping)

        sim.handleTap(at: sim.x)
        #expect(sim.state == .angry)
        #expect(sim.particles.contains(where: { $0.kind == .angerMark }))
    }

    @Test("Tapping sofa sends Shiro to relax or game on the sofa")
    func tapSofaCallsShiroToLounge() {
        let sim = ShiroSimulation(theme: .cozyRoom, stageWidth: 685.0, seed: 44)
        guard let sofa = sim.sofaZone else {
            Issue.record("Expected sofaZone in cozyRoom theme")
            return
        }

        sim.handleTap(at: sofa.centerX)
        for _ in 0..<360 {
            sim.tick(dt: 1.0 / 60.0)
        }

        #expect(sim.isOnSofa)
        #expect(abs(sim.x - sofa.centerX) <= 1.0)
    }

    @Test("Tapping empty floor drops Japanese snack and Shiro runs to eat it")
    func tapEmptyDropsSnackAndEats() {
        let sim = ShiroSimulation(theme: .cozyRoom, stageWidth: 685.0, seed: 55)
        let targetX = sim.x + 130.0

        sim.handleTap(at: targetX)
        #expect(sim.snacks.count == 1)
        #expect(sim.state == .chasingSnack)

        for _ in 0..<240 {
            sim.tick(dt: 1.0 / 60.0)
        }

        #expect(sim.snacks.isEmpty)
        #expect(sim.stats.snacksEaten == 1)
    }

    @Test("Throwing yarn ball makes Shiro chase and bat it")
    func yarnBallChase() {
        let sim = ShiroSimulation(theme: .sakuraNight, stageWidth: 420.0, seed: 66)
        sim.throwYarnBall()
        #expect(sim.ball != nil)
        #expect(sim.state == .chasingBall)

        for _ in 0..<240 {
            sim.tick(dt: 1.0 / 60.0)
        }
        #expect(sim.ambientMotes.count >= 8)
    }

    @Test("Dragging pointer makes Shiro chase finger across Touch Bar")
    func fingerDragChase() {
        let sim = ShiroSimulation(theme: .tokyoRain, stageWidth: 685.0, seed: 77)
        let beforeX = sim.x
        sim.handlePointerMove(to: beforeX + 150.0)
        #expect(sim.state == .chasingPointer)

        for _ in 0..<60 {
            sim.tick(dt: 1.0 / 60.0)
        }
        #expect(sim.x > beforeX + 55.0)

        sim.handlePointerEnd()
        #expect(!sim.pointerActive)
        #expect(sim.state == .idle)
    }

    @Test("Switching to minimalOLED exits sofa cleanly and clears ambient motes")
    func minimalThemeClearsProps() {
        let sim = ShiroSimulation(theme: .sakuraNight, stageWidth: 685.0, seed: 88)
        sim.sendToSofa(activity: .lounge)
        for _ in 0..<300 {
            sim.tick(dt: 1.0 / 60.0)
        }
        #expect(sim.isOnSofa)

        sim.theme = .minimalOLED
        #expect(sim.sofaZone == nil)
        #expect(!sim.isOnSofa)
        #expect(sim.ambientMotes.isEmpty)
    }
}
