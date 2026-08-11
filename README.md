# StepOut

A turn-based JRPG roguelite for iOS, built with SpriteKit and a fully headless, deterministic rules engine.

> The dungeon does not imprison Neo. It is digesting him.
>
> He cannot climb out — the walls offer nothing to hold. He can only be expelled, and the dungeon only expels what it fails to break down. So Neo does not ascend by climbing. He ascends by becoming too hard to swallow.

Leveling up is not the means to the goal. **Leveling up is the goal.**

---

## Status

Work in progress. Playable single battles with full targeting, six enemy behaviours, and a tuned upgrade system. Run structure, meta progression, and the boss are not yet implemented — see [Roadmap](#roadmap).

| Area | State |
|---|---|
| Combat engine | Complete, 60+ unit tests |
| Damage modifier pipeline | Complete |
| Upgrade system (12 of 30) | Complete |
| Enemy behaviours (6 of 9) | Complete |
| Balancing harness | Complete |
| SpriteKit battle scene | Complete |
| Floor structure & run loop | Not started |
| Meta progression | Not started |

---

## Architecture

The project is split into two targets with a strictly one-way dependency:

```
StepOut/                   iOS app — SpriteKit + SwiftUI
    │  depends on
    ▼
StepOutCore/               Swift Package — zero UI framework imports
```

`StepOutCore` imports no SpriteKit, no UIKit, and no SwiftUI. Every rule in the game lives there, and every rule is therefore testable without a simulator. The entire test suite runs on macOS in under ten seconds.

### The event stream contract

`Resolver.apply` returns a new state **plus an ordered list of events**:

```swift
public static func apply(
    _ action: BattleAction,
    by actor: CombatantID,
    to state: BattleState
) -> (state: BattleState, events: [BattleEvent])
```

The presentation layer never asks the core what happened. It receives events and replays them as animation:

```swift
case .damaged(let id, let amount):
    node.showDamage(amount)
    node.update(with: state.combatant(id))
    node.run(.sequence([...]), completion: done)
```

This matters more than it first appears. Without an event stream, logic inevitably leaks into the scene, because "the animation needs to know the order things happened in." Once that happens the core is no longer pure and its tests are lying about what they cover.

A related detail: `takeDamage` returns the damage *actually* dealt rather than the amount requested, so a 30-damage hit on an enemy with 4 HP left emits `.damaged(amount: 4)`. The number that floats up on screen never lies.

---

## Technical highlights

### Tick-accumulator turn order

Turn order is not a speed sort. Each tick every combatant adds its `speed` to a personal meter; whoever reaches 100 acts and pays that threshold back, **keeping the surplus**.

```swift
while true {
    if let index = readyIndex(in: combatants, among: living) {
        combatants[index].turnMeter -= threshold   // subtract, don't zero
        return combatants[index].id
    }
    for index in living {
        combatants[index].turnMeter += combatants[index].speed
    }
}
```

The consequence is the point: a combatant with double the speed genuinely acts twice as often, not merely first. That single property is what makes the entire speed-focused build path viable.

Ties break on speed, then on array order — deliberately never on chance, so the player can plan around the schedule.

### Damage modifier pipeline

Upgrade effects are **not** a chain of `if` statements. Raw damage flows through an ordered array of modifiers, each contributing one rule at an explicit priority:

| Priority | Tier | Example |
|---|---|---|
| 100 | Flat, amplified | Whetstone (+3 ATK) |
| 200 | Conditional multipliers | Desperate (+50% below 30% HP) |
| 300 | Multi-hit splitting | Flurry (2 hits at 60%) |
| 400 | Global penalties | Light Blade (−30%) |
| 450 | Flat, **not** amplified | Cadence (+5) |
| 500 | Target-side reduction | Defense, shields |

The split between priority 100 and 450 is what makes the tiering meaningful. Whetstone's +3 should be amplified by a 1.5× multiplier; Cadence's +5 should not, or it explodes in combination with the high-multiplier builds. Two tests lock this in — identical inputs producing 23 and 20 respectively.

The sort is stable, so results never depend on the order the player happened to acquire their upgrades.

### Determinism

All randomness flows through a seeded SplitMix64 generator stored inside the state. There is no `Int.random()` anywhere in the core. One seed reproduces one run exactly, which enables the test suite, the balancing harness below, and a future share-a-seed feature at no additional cost.

---

## Balancing by simulation

Because the core is deterministic and headless, a test target runs **2,000 complete runs per build path in about eight seconds**. Every balance number in the game came from that harness rather than from playtesting.

Six iterations were needed. Two of the problems it surfaced were structural rather than numerical:

**Exponential enemy growth against linear player growth.** At the first iteration, enemy HP grew 10.9× across twelve floors while Neo's damage grew 3.7×. Win rate: 0.0%. No value of the growth constant fixes this — the curves are the wrong shape relative to each other.

**Flat damage reduction has a cliff.** With `damage = ATK − DEF`, defense is not a linear investment: below the enemy's attack value it scales smoothly, above it the enemy becomes entirely irrelevant. Three stacking defense upgrades sent the defensive build from 2.0% to 41.8% win rate. The fix caps mitigation at 90% rather than replacing the formula.

Final spread across five build strategies: **4.5% to 6.8% win rate, a ratio of 1.51×** — within the 1.6× target that keeps build variety meaningful rather than cosmetic.

Full write-up with every iteration: [`docs/BALANCING.md`](docs/BALANCING.md)

### What the harness cannot measure

Six enemy behaviours were added in a later milestone — a summoner, a support that buffs allies, an opportunist that chases whoever acted last. Win rates moved by less than one point.

The behaviours exist to create decisions. The scripted AI always attacks the weakest living enemy, so it never makes one. The support enemy's 1.6× HP means it is killed last, which makes it strictly *beneficial* to the player: it spends its turns buffing instead of attacking.

A harness can validate systems. It cannot validate choices. Writing a smarter scripted AI would mean writing a game solver, which measures the solver rather than the design — so behaviour tuning is deferred to post-UI playtesting instead.

---

## Repository layout

```
StepOut/
├── docs/
│   └── BALANCING.md              Tuning process, iteration by iteration
├── StepOutCore/                  Swift Package — the rules
│   ├── Sources/StepOutCore/
│   │   ├── Model/                Combatant, RunState, Upgrade
│   │   ├── Combat/               Scheduler, pipeline, resolver, enemy AI
│   │   ├── Run/                  Upgrade draw, simulators
│   │   ├── Data/                 Upgrade and enemy catalogues
│   │   └── Util/                 SeededRNG
│   └── Tests/StepOutCoreTests/
│       └── Simulation/           The balancing harness
└── StepOut/                      iOS app — SpriteKit presentation
    ├── Scenes/BattleScene.swift  Event replay, turn loop, targeting
    └── Nodes/                    Combatant node, action menu
```

Balance numbers live in `Data/` and nowhere else. No logic file holds a tuning constant.

---

## Building

Requires Xcode 16 or later, iOS 17+.

1. Open `StepOut/StepOut.xcodeproj`
2. Run on any iPhone simulator

To run the test suite, switch the scheme to `StepOutCore` and select **My Mac** as the destination — the package has no UI dependencies, so a simulator is unnecessary and much slower.

The balancing report prints to the console from `reportBalanceNumbers()`.

---

## Roadmap

- [ ] Floor structure: 12 depths, door choice, three visual zones
- [ ] Level-up screen with three-card upgrade draw
- [ ] Death, Shards currency, and the Safe Rift push-your-luck decision
- [ ] Meta progression: unlocking upgrades into the draw pool
- [ ] Remaining 18 upgrades, 2 elites, and the boss
- [ ] Status effects (venom stacks, shields)

Design document: [`docs/PRD.md`](docs/PRD.md)

---

Built by [Derry Meiraldy](https://github.com/Dearry12).
