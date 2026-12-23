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
y=16 ── L2 sky ring: 12 equal gears R≈3.43 N=20 on D=24, walkway ring + railings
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
| L2 sky ring | 12× N=20 R≈3.43 (D=24), neighbours mesh directly | even count closes the cycle ✓ | slow counter-rotating carousel |
| clock tower | coaxial stack N=30/21/14 on one shaft | rigid compound body | whole stack spins, clock hands show city time |
| lift pinions | N=24 R=1.6 pinion per tower | rack pitch = π·m/2 tooth spacing ✓ | pinion spin ⇄ rack translation (vertical motion) |
| conveyor pinions | N=30 R=2 at both belt ends | same module as belt teeth ✓ | pinion spin ⇄ belt slide (lateral motion) |

## 5. City life

### 5.1 People (~50)

Stylized-but-PBR figures: capsule body (varied coat colours), sphere head, two swinging
box legs (walk phase per person). Rendered as **four `InstancedMesh`** (bodies, heads,
leg L, leg R) with per-frame matrix updates — 50 people cost 4 draw calls.

| Group | Where | Count | Behaviour |
|-------|-------|-------|-----------|
| promenade walkers | circle D=14.5 | 12 | stroll, both directions |
| shopfront browsers | ring D=19.5 | 14 | slow wander along the shop frontage |
| outer sidewalk | circle D=32.5 | 12 | stroll past the tram loop |
| platform riders | parented to L1 platform gears | 8 | ride the rotating market ring, walk in place |
| sky-ring walkers | static walkway at y=14 | 6 | stroll above the traffic |
| conveyor / lift riders | parented to belt & lift platform | 6 | ride the lateral/vertical transport |

### 5.2 Vehicles

- **Cars (5)** on the ring road D=26 — drive *under* the L1 gear canopy; box body + cabin
  + 4 wheels, varied paint, emissive headlights that switch on at night.
- **Tram (1×3 segments)** on the D=30 loop, slow, big windows with high envMapIntensity.

### 5.3 Shops & stalls

- **10 ground shops** on the D≈17 ring, facing the centre: box body, coloured awning,
  warm glowing window at night, canvas-texture sign (name + neon colour). Names:
  GEAR & CO, OIL BAR, SPROCKET CAFE, CLOCKWORK, PISTON PIZZA, COG BOOKS, VALVE VINYL,
  AXLE ALLEY, TORQUE TAVERN, RIVET ROAST.
- **8 market stalls** parented to the L1 platform gears — they circle the city with the
  gear beneath them (lateral motion you can watch).

### 5.4 Nightlife

- Neon signs: sign textures double as `emissiveMap`; emissive intensity ramps 0.15 → 2.2
  with nightfall so bloom makes them glow.
- Street lamps (12, D=31.5): pole + emissive head; real `PointLight` fades in after dusk
  (no shadow casting — cheap and enough).
- Shop windows & stall interiors warm-glow at night; car headlights on; stars fade in;
  moon rises opposite the sun; bloom strength follows the night factor.

## 6. Day/night cycle

- State: `t ∈ [0,1)` (t=0 = midnight), default period **90 s**, keys `[` / `]` to change
  speed, `Space` pauses time. Displayed as HH:MM in the HUD.
- Sun elevation `e(t) = sin(2π(t − 0.25))` → sunrise t≈0.25 (06:00), noon t=0.5, sunset
  t≈0.75; sun light direction from elevation/azimuth (az ≈ 35° for long readable shadows).
- `daylight = smoothstep(−0.08, 0.15, e)`, `nightF = smoothstep(0.06, −0.12, e)`.
- Sky: big back-side sphere with a gradient shader — zenith→horizon colours lerped
  day↔night, plus an orange band mixed in while the sun is near the horizon (dusk/dawn).
  Stars: ~1500 `Points` on the upper dome, opacity = nightF. Moon: emissive sphere at the
  anti-sun position.
- Lights: sun `DirectionalLight` (intensity ∝ daylight, warm at low elevation) with the
  only shadow map; cool moon directional at night; hemisphere light for ambient fill;
  IBL (`RoomEnvironment` PMREM) with `scene.environmentIntensity` scaled by daylight.
- Fog colour tracks the horizon colour so the city fades into the sky at every hour.

## 7. Photorealism pipeline (in order)

1. PBR everywhere: gear metals (brass/steel/copper/iron, metalness ≈ 0.85), painted enamel
   accents for shops, rough asphalt ground with a subtle procedural canvas texture.
2. IBL from `RoomEnvironment` → believable metal response without HDR downloads.
3. ACES filmic tone mapping + sRGB output; exposure ~1.1.
4. Sun shadow map 2048, PCFSoft, tight ortho frustum (±55) for crisp penumbrae.
5. Fog (linear, near 60 / far 220) for aerial depth.
6. `UnrealBloomPass` on the composer: threshold 0.85, strength 0.25 day → 1.0 night.

## 8. Controls & UI

- OrbitControls: drag orbit, scroll zoom (damped, clamped 12–160 m, no going under ground).
- Keys: `Space` pause/resume time · `[`/`]` cycle speed · `1` overview · `2` street level
  · `3` top-down.
- HUD (top-left, glassmorphism): title **GEAR CITY**, live clock + day/night icon, speed
  buttons; bottom-right: control hints. WebGL-failure fallback message.

## 9. Performance budget

| Metric | Budget | How |
|--------|--------|-----|
| Draw calls | < ~450 | people instanced (4 calls), shared materials, no per-frame geometry rebuilds |
| Triangles | < ~300 k | gear extrusions ≈ 1–2 k tris each, ~40 gears; simple boxes/capsules for props |
| Lights | 1 shadow + ≤ 16 point | lamps are the only point lights; everything else emissive+bloom |
| Frame | 60 fps desktop | pixelRatio capped at 2, single 2048 shadow map |

## 10. Milestones

- [x] M1 — Scaffold: renderer, camera, controls, sky dome, sun cycle, ground + roads (runnable day/night scene)
- [x] M2 — Gears: procedural gear geometry, L1/L2 meshing rings, clock tower stack, correct rolling motion
- [x] M3 — Motion: L1 walkways + stalls ride the gears; belt conveyor (lateral); rack-and-pinion lifts (vertical)
- [x] M4 — City life: shops with signs, people (instanced), cars under the canopy, tram loop
- [x] M5 — Nightlife: neon emissive signs, street lamps, headlights, stars, moon, night lighting schedule
- [x] M6 — Photorealism: IBL environment, ACES/bloom/fog tuning, final camera presets & HUD polish

## New Features

Twenty excitement upgrades beyond M6, each a small self-contained addition to `index.html` (procedural only). Checked = implemented.

- [x] NF-1 Cinematic auto-orbit — `o` / HUD button toggles a slow cinematic orbit of the camera.
- [x] NF-2 Screenshot — HUD button saves the current frame as a PNG download.
- [x] NF-3 Weather — `w` / HUD button cycles clear → rain → snow; instanced falling precipitation.
- [x] NF-4 Rooftop steam — soft sprite puffs rise and fade from shop rooftops.
- [x] NF-5 Night fireworks — random additive particle bursts over the city after dark.
- [x] NF-6 Shooting stars — occasional bright streaks across the night sky.
- [x] NF-7 Zeppelins — three airships circle the city at altitude with blinking nav lights.
- [x] NF-8 Gear-birds — a flock of dart gliders circling between the two gear rings.
- [x] NF-9 Ground fog — drifting translucent fog banks along the streets, denser at night.
- [x] NF-10 Clock-tower fountain — a water spray ring around the tower base.
- [x] NF-11 Tram passengers — figures ride inside the tram cars, visible through the glass.
- [x] NF-12 Car taillights & braking — red tail lights; cars randomly slow down and resume.
- [x] NF-13 Tram night lighting — headlight glow on the lead car; windows light up at night.
- [x] NF-14 Lift doors — shuttle side walls slide open while it dwells at a floor.
- [x] NF-15 Lift floor indicators — per-floor dots on each tower light as the shuttle approaches.
- [x] NF-16 Neon flicker — random shop signs sputter and dim at night.
- [x] NF-17 Clock face glow — the clock face glows at night under a warm tower light.
- [x] NF-18 Belt cargo — crates ride the belt conveyor alongside the rider.
- [x] NF-19 Gear inspector — hover any gear to read its N, R and spin rate in the HUD.
- [x] NF-20 Kick a gear — click a gear to give it a decaying speed impulse (stalls ride along).
