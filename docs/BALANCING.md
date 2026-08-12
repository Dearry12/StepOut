# Balancing StepOut

All tuning was done through a headless simulation harness in
`StepOutCoreTests/Simulation`. Because the combat core is deterministic and
imports no UI framework, 2,000 complete runs per build path execute in about
8 seconds. Every number below came from that harness, not from playtesting.

## Target

| Metric | Target |
|---|---|
| Win rate (scripted AI, no elites or boss) | 5–15% |
| Median depth reached | 3–5 of 12 |
| Ratio between best and worst build path | < 1.6× |

The last row matters most. If one path wins far more often, build variety is
cosmetic and experienced players will always pick the same one.

## Iterations

| # | hpGrowth | atkGrowth | Win rate | Median depth | Outcome |
|---|---|---|---|---|---|
| 1 | 1.22 | 1.15 | 0.0% | 7 | Unwinnable |
| 2 | 1.13 | 1.09 | 51–68% | 0 | Trivial |
| 3 | 1.165 | 1.12 | 2.0–5.2% | 4 | Riposte path dead at 2.0% |
| 4 | 1.155 | 1.12 | 24.9–41.8% | 2 | Riposte dominant at 41.8% |
| 5 | 1.14 | 1.14 | 4.5–6.8% | 4 | Overcorrected |
| 6 | 1.14 | 1.14 | 4.5–6.8% | 4 | **Shipped.** Ratio 1.51× |

## Two structural findings

Neither of these was a tuning problem. Both required a design change.

### Exponential enemy growth against linear player growth

At iteration 1 enemy HP grew by 1.22 per depth — a factor of **10.9×** across
twelve floors. Neo's damage grew from 8 to roughly 30, a factor of **3.7×**.
No value of `hpGrowth` fixes this, because the shapes of the two curves differ.
The fix was to raise Neo's per-level gains and reduce encounter size, so both
sides grow at comparable rates.

The opposite failure appeared at iteration 2: granting +2 ATK per level gave
+24 ATK automatically over a run, three times the starting value. Upgrade
choices stopped mattering, which contradicts the design pillar that power
should come from decisions rather than from numbers rising on their own.

### Flat damage reduction has a cliff

With `damage = ATK − DEF`, defense is not a linear investment. Below the
enemy's attack value it reduces damage proportionally; above it, the enemy
becomes entirely irrelevant. Three stacking DEF upgrades pushed Neo to 11 DEF
against enemies attacking for 6–10, and the Riposte path jumped from 2.0% to
41.8% win rate.

The fix keeps the simple subtraction but caps mitigation: a hit always lands
for at least 10% of its pre-mitigation value.

```swift
return max(Int((base * 0.1).rounded()), max(1, Int(raw.rounded())))
```

This removes the cliff without adding a percentage-based armour formula, and
it applies symmetrically — high-DEF enemies like Warden no longer hard-counter
low-damage builds either.

## Final path spread

| Path | Win rate | Median depth |
|---|---|---|
| Riposte | 6.8% | 3 |
| Neutral | 6.3% | 4 |
| Greedy (no preference) | 5.1% | 4 |
| Brink | 4.6% | 4 |
| Tempo | 4.5% | 4 |

Ratio 1.51×, within target.

## Where this stops being meaningful

The harness models a partial game. It has no altars, merchants, door choices,
elites, or boss, and six of nine enemies have no distinctive behaviour yet.
The scripted AI also plays more consistently than a human would.

Tuning `hpGrowth` past two decimal places against a model with gaps this large
is false precision. The next meaningful measurement comes after Milestone 4,
when enemy behaviours exist.

### The harness cannot measure decisions

Milestone 4 added six enemy behaviours: a summoner, a support that buffs
allies, an opportunist that chases whoever acted last, and so on. Win rates
moved by less than one point in every build path.

The behaviours were designed to create decisions — Warden should force the
question "kill the support or the attacker first?" But the scripted AI always
attacks the weakest living enemy, so it never asks. Warden's 1.6× HP means it
is attacked last, which makes it strictly beneficial to the player: it spends
its turns buffing instead of striking, and dies after everything else.

The measurable conclusion: a harness can validate *systems* but not *choices*.
Enemy design that exists to shape player decisions can only be evaluated once
a player is making them. Writing a smarter scripted AI would mean writing a
game solver, which measures the solver rather than the design.

Enemy behaviour tuning is therefore deferred to post-UI playtesting. The
harness continues to guarantee what it can: no infinite loops, deterministic
replay, and no build path more than 1.6× stronger than another.

### Meta progression that punishes progress

Unlocking Memories initially made players *worse*: win rate fell from 3.1%
with six default upgrades to 2.2% with thirteen, and the defensive path
collapsed to 0.2%.

The cause was that the newly unlocked cards were mostly worse than the
defaults. Three of the seven carried explicit penalties, and two more stacked
defense, whose value the 10% mitigation floor had already capped. A larger
pool meant a higher chance of drawing a bad card.

Ironhide was the worst offender — a −40% damage penalty that pays for
tripled Thorns effects, in a build where Thorns does not exist yet. It was
removed from the catalogue entirely rather than merely relocked; a card whose
payoff is unimplemented is not a card.

Restoring the invariant took two changes: removing the unpaired penalty card,
and teaching the scripted AI to skip net-negative offers. The second matters
methodologically — an AI that takes obviously bad cards measures the AI's
mistakes rather than the design.

| Pool | Win rate | Ratio between paths |
|---|---|---|
| 6 (new player) | 3.1–3.4% | 1.10× |
| 13, with Ironhide | 0.2–2.9% | 14.5× |
| 15, Ironhide removed | 10.8–12.8% | 1.19× |

The invariant now holds: unlocking more upgrades makes the player stronger,
by roughly 3.6×. Any future catalogue addition must be checked against it.