# Gear City — Design Spec

A photorealistic, single-file, self-contained HTML app built on Three.js. The city is made
**entirely of gears**: multiple layers of interlocking gears in different sizes form the
structure *and* provide the motion. People, vehicles, shops and nightlife live on top of,
between and beneath the gear layers. A full day/night cycle drives the lighting.

## 1. Concept & art direction

- "Steampunk-lite": a living city where every road, walkway, lift and conveyor is a gear
  train. The gears are the architecture — platforms ride on giant gear teeth, towers are
  coaxial gear stacks, lifts are rack-and-pinion columns.
- Photorealistic *within* procedural constraints: PBR materials (metalness/roughness),
  image-based lighting, ACES filmic tone mapping, soft PCF shadows, atmospheric fog and
  bloom for neon/headlights at night. No external textures or models — every asset is
  generated in code (geometry + canvas-drawn sign textures).
- Scale: the city spans a ~100 m diameter disc; camera starts high, street level reachable
  by orbiting/zooming.

## 2. Tech stack & constraints

| Item | Choice |
|------|--------|
| Format | One `index.html` (serves as Pages root), embedded CSS + JS module |
| Engine | `three@0.170.0` via CDN import map — the **only** external dependency; everything else procedural |
| Addons | `OrbitControls`, `EffectComposer`/`RenderPass`/`UnrealBloomPass`, `RoomEnvironment` (PMREM IBL) |
| Text | Canvas 2D → `CanvasTexture` for shop signs, neon and the clock face |
| Rendering | `ACESFilmicToneMapping`, sRGB output, PCFSoft shadow map (sun only), fog matched to horizon |

## 3. World layout (units ≈ metres, Y up)

```
y=16 ── L2 sky ring: 12 equal gears R=6.2 N=36 on D=24, walkway ring + railings
y=7  ── L1 market ring: 8 platform gears R=6.5 N=40 on D=21, meshed with 8 idler gears
         R=3.25 N=20 on D≈13.8 (alternating spin directions), walkway + market stalls
y=0  ── ground: base disc r=60; shop ring at D≈17; ring road D=26 (cars run under the
         L1 gear canopy); tram loop D=30; street lamps D=31.5 every 30°
centre ── clock tower: coaxial gear stack (R=5/3.5/2.3) + canvas clock face, y≈4..12
diagonals ─ 4 rack-and-pinion lift towers at radius 38 (NE/NW/SE/SW), platform shuttles
         y=0 → 16 with dwells at L1/L2 heights
x-axis ── belt conveyor across the city: toothed belt bar sliding between two pinion
         stations at x=±48, riders stand on the moving belt
```

- Module consistency: teeth of meshing gears share a module (`R ∝ N`), so contact looks
  correct at every scale.
- Layer connections: L1/L2 rings are self-meshing chains; vertical motion between layers
  comes from the lift towers and the conveyor (moving parts, not static meshes).

## 4. Gear system

### 4.1 Geometry (procedural)

`gearShape(N, R_tip, h)` builds a `THREE.Shape`: per tooth `p = 2π/N` angular pitch —
root arc at `R_tip − h`, flanks to the tip arc (`±0.22p`), root gap (`0.38p..0.62p`).
Extruded with a small bevel for readable edges. Large gears get a central bore + 4–6
spoke holes (shape `holes`) so light and sky show through — the city must read as gears,
not discs.

### 4.2 Meshing math

External mesh: centre distance = `R_A + R_B` (pitch radii), angular velocities opposite.
Rolling condition keeps teeth interleaved once the phase is right:

```
N_A·θ_A(t) + N_B·θ_B(t) = C        (constant per mesh)
C from initial placement: θ_B(0) chosen so a tooth of A on the contact line meets a gap of B.
θ_B(t) = (C − N_A·θ_A(t)) / N_B
```

Gears form trees rooted at driver gears (`θ = ω₀t + θ₀`); `updateGears(t)` resolves every
child from its parent — one pass, no physics.

### 4.3 Layer plan

| Layer | Gears | Module check | Motion |
|-------|-------|--------------|--------|
| L1 market ring | 8× N=40 R=6.5 (D=21) + 8× N=20 R=3.25 idlers | 6.5/40 = 3.25/20 ✓ | platforms rotate slowly, stalls ride around the city |
| L2 sky ring | 12× N=36 R=6.2 (D=24), neighbours mesh directly | even count closes the cycle ✓ | slow counter-rotating carousel |
| clock tower | coaxial stack N=30/21/14 on one shaft | rigid compound body | whole stack spins, clock hands show city time |
| lift pinions | N=24 R=1.6 pinion per tower | rack pitch = π·m/2 tooth spacing ✓ | pinion spin ⇄ rack translation (vertical motion) |
| conveyor pinions | N=30 R=2 at both belt ends | same module as belt teeth ✓ | pinion spin ⇄ belt slide (lateral motion) |
