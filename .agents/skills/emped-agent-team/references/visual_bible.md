# EMPED Visual & VFX Reference Bible
*(GetAmped × League of Legends × One Piece × Naruto: Ultimate Ninja Storm)*

This reference guides `emped-researcher`, `emped-vfx-artist`, `emped-lobby-ui`, and `emped-combat-eng` so every screen and skill looks cohesive, stylized, and readable in Godot 4.7 (Desktop + WebGL2).

---

## 1. Naruto: Ultimate Ninja Storm 4 / Connections (CyberConnect2)
- **Playable-Anime Shading**: Hard-stepped 3-band toon diffuse + stylized rim light; keep face shadows clean and bright across camera angles.
- **Variable-Weight Outlines**: Inverted-hull dark ink outline (`toon_outline.gdshader`), clean on main silhouette without cluttering tiny facial parts.
- **2-Frame Impact Frames (핵심 필살기 타격감)**: On Guard Break, Ultimate Finisher, or KO, flash a fullscreen `CanvasLayer` post-effect for **1–2 frames (~0.035s)** with high-contrast monochrome/inverted contrast + outer radial manga **speedlines** synced to hitstop + FOV punch.
- **Hard-Edged Cel Smoke & Substitution Poof**: Replace fuzzy translucent puffs with flat toon-shaded expanding cloud clusters + crisp cutout erosion edges (perfect for Shadow Clone & Ukemi/Substitution log poof!).
- **Layered Counter-Rotating Jutsu Spheres**: Rasengan / Entei use an inner bright spinning core + outer counter-rotating noise-Fresnel shell + orbiting wind rings.
- **Angled Shonen UI & Substitution/Guard Meter**: Sharp parallelogram/beveled gauge bars, instant zoom transitions on character selection, clear segmented Escape/Guard meter near HP.

## 2. GetAmped (겟앰프드)
- **Full-Screen Lobby Flow**:
  1. **Main Lobby**: Top navigation tabs (`대전 로비` · `마이룸/장비` · `챌린지` · `연습장`), Left **live 3D rotating character showcase** + rank/GM card, Center **Room List table** (`No.`, `제목`, `모드`, `맵`, `인원`, `상태`) + mode filters + room-code join, Bottom **Lobby Chat** + bold orange `QUICK START` / `방 만들기` buttons.
  2. **Waiting Room**: Left **map preview + match settings + 4-char room code copy**, Center **RED TEAM vs BLUE TEAM** 2-column slots (or 4-slot FFA grid) showing style/accessory badges + Host crown + `READY` lights, Bottom room chat + `READY` / `GAME START!`.
  3. **3D My Room**: Interactive 360° rotatable character pedestal with real-time equipment swap, 5-stat bars (`STR/TEC/SPD/JMP/DEF`), and move guide.
- **Arcade Hit Sparks & Slapstick Impact**: Crisp 4-point / 8-point billboard **starburst hit flares** in vivid primary colors + exaggerated hit squash/recoil + snappy combo step-in rhythm.

## 3. League of Legends (Riot Games VFX Style Guide)
- **Readability Hierarchy**: Primary threat silhouette > Secondary sparks/smoke. Never let ambient stage bloom wash out character silhouettes or hitboxes.
- **3-Beat Timing**:
  1. **Anticipation** (0.12–0.25s clear startup windup / ground indicator)
  2. **Apex Strike** (unmistakable peak flash + hit registration + SFX)
  3. **Clean Erosion** (noise-threshold dissolve with glowing burning rim so the arena clears fast).
- **Polar-UV Ground Telegraphs (`vfx_ground_decal.gdshader`)**: Circular AoE spells (`유성화산`, `기린`, `대염제`, `아이스 에이지`, `나선수리검`, `야사카니`) project a crisp ground warning ring with rotating polar runes + center-out radial fill before impact.

## 4. One Piece (Pirate Warriors 4 · Bounty Rush · Wano/Egghead Anime)
- **Conqueror's Haki Ink Lightning**: Thick solid-black outer silhouette with blazing neon crimson/magenta core (`alpha_scissor` hard edge — no blurry glow!).
- **3 Marine Admirals Signature Visuals**:
  - **Akainu (Magma)**: Dripping vertex-wobble magma fists + **lingering cracked molten crater decal** (2.5s erosion) + dark volcanic smoke chunks.
  - **Aokiji (Ice)**: Faceted hexagonal crystal prisms + **lingering frost/ice floor decal** + full character freeze tint + explosive cyan **ICE SHATTER** crystal burst on follow-up hit.
  - **Kizaru (Light)**: Blinding golden core laser beams + zigzag mirror reflection trails + crisp **4-point golden star-flares** on every photon explosion.
- **Stage Lighting Rule**: Keep platform emission modest (never pure-white blown-out glow) and populate the lower horizon with sky cloud layers & distant floating pillars so no empty single-color void sits under the arena.

