---
name: blender-skills
description: "Blender 5.3 production 3D pipeline rulebook for BioForge × HeroCraft (#4 3D Art, #7 Rigging, Modular 3D Avatar v3). Distills EL4CTEO/blender-skills (MIT, pure Markdown) covering 5.0-5.3 bpy API migration, vertex-group-protected decimation, fitted garment skin-weight transfer, tapered hair cards, hard-surface weighted normals, stylized cel normals, asset QA, and Godot 4.7 WebGL2 glTF 2.0 export."
---

# Blender Skills — BioForge × HeroCraft 5.3 3D Pipeline Rulebook

> **Provenance & Security Notice (`2026-12-03` Read-Only Audit):** Pure-Markdown distillation of [`EL4CTEO/blender-skills`](https://github.com/EL4CTEO/blender-skills) (MIT License, verified on Blender `5.3.0`). **Zero upstream installer scripts, zero MCP daemons, and zero telemetry code were imported or executed.** Permanently replaces `ahujasid/mcp-for-blender` (`REJECTED / BANNED`).

Use this skill for every **Blender 5.3** modeling, retopology, garment extraction, hair-card grooming, rigging, hard-surface helmet/weapon pass, and **Godot 4.7 (`Forward+` / WebGL2 `gl_compatibility`)** `.glb` export task in **BioForge × HeroCraft**.

> **Studio Art Constitution (`1613` / `1812` Mandatory):**
> - **Zero Primitive Human Anatomy:** Never assemble human faces, skulls, hair, 5-finger hands, or musculature from `bpy.ops.mesh.primitive_*` spheres/cylinders/cones. Start human mannequins and heads strictly from verified commercial-cleared bases (`VRoid Studio` / `MPFB2` CC0 / `Blender Human Base Meshes` CC0).
> - **Zero `PIL.ImageDraw` Faces:** Never draw 2D MS-Paint-style eyes/mouths via Pillow.
> - **Zero Self-PASS:** Producer sessions stop at `AWAITING_ART_AUDIT`. Only independent `[ART-AUDITOR]` (`gemini-4-carbon-high`) may grant `APPROVE` after 5-angle Forward+ GPU inspection.

---

## 1. Blender 5.3 Execution & Data API Rules

1. **Headless CLI Standard (Reproducible, Zero UI Coupling):**
   - Run Blender 5.3 headless with strict error propagation:
     `blender -b <in.blend> --factory-startup --python-exit-code 1 -P <script.py> -- <args>`
   - Prefer `bpy.data`, `bmesh`, `mesh.attributes`, and NumPy `foreach_get` / `foreach_set` over context-sensitive `bpy.ops.*` operators (many operators fail without a 3D View in background mode).
   - When an operator is unavoidable, wrap it in `with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob], selected_editable_objects=[ob]):` and assert return == `{'FINISHED'}`.
2. **Edit Mode, Depsgraph & Freed-Data Hygiene:**
   - `ob.data` is stale inside Edit Mode — use `bmesh.from_edit_mesh()` + `bmesh.update_edit_mesh()`, or switch to `OBJECT` mode before reading mesh buffers.
   - Read modifier-evaluated geometry via `eval_ob = ob.evaluated_get(depsgraph); me = eval_ob.to_mesh()` and **always** call `eval_ob.to_mesh_clear()`. Call `bpy.context.view_layer.update()` before reading `matrix_world` after transforms.
   - Applying/removing modifiers or objects frees their Python references — collect names (`[m.name for m in ob.modifiers]`) first and look up via `bpy.data.objects[name]`.
3. **Locale-Safe Nodes, Units & Transforms:**
   - Find shader/compositor nodes by `n.type == "BSDF_PRINCIPLED"`, never by localized `.name`.
   - Enforce `1 unit = 1 meter`. Always apply rotation and scale (`transform_apply(rotation=True, scale=True)`) **before** bevels, Solidify, Shrinkwrap, rigging, weight transfer, cloth draping, baking, or glTF export.

---

## 2. Blender 5.0–5.3 Breaking API Migration Guard (Avoid Broken 3.x/4.x Code)

| Legacy / Broken API | Blender 5.2 / 5.3 Correct API |
| :--- | :--- |
| `mesh.use_auto_smooth`, `auto_smooth_angle` | Removed (`4.1+`). Use `bpy.ops.object.shade_smooth_by_angle(angle=...)` or custom normals directly (`mesh.normals_split_custom_set(...)`, `mesh.corner_normals`). |
| `BLENDER_EEVEE_NEXT` | `BLENDER_EEVEE` (`5.0+`). |
| `material.use_nodes = True` | Deprecated (`5.0+`); new materials already have nodes. |
| `scene.node_tree` / `scene.use_nodes` | `scene.compositing_node_group` or `scene.compositor_effects` stack (`5.3`). |
| `action.fcurves` / `action.groups` | Slotted/layered actions: `cb = anim_utils.action_ensure_channelbag_for_slot(action, slot)` → `cb.fcurves.new(path, index=0, group_name="")`. |
| `armature.layers` / `bone.layers` | Bone collections: `arm.collections.new("DEF")` → `bcoll.assign(bone)`. |
| `bone.select` | Removed (`5.0+`). Use `pose_bone.select` or `edit_bone.select`. |
| Boolean solver `FAST` | `FLOAT` (`5.0+`). Prefer `EXACT` (robust) or `MANIFOLD` (fast on closed meshes). |
| `mod["Socket_2"] = val` | `mod.properties.inputs.Socket_2.value = val` (`5.2+`); attributes via `.type = "ATTRIBUTE"` and `.attribute_name`. |
| `BMLoopUV.select` | Shared `.uv_select_*` attributes + `bm.uv_select_flush()` (`5.0+`). |
| LoopTools external add-on | **Built into 5.3:** `mesh.relax_edge_loops`, `mesh.space_edge_loops_evenly`, `mesh.curve_edge_loops_between_selected`. |
| Weight Paint defaults | **5.3 default ON:** `tool_settings.use_auto_normalize`, `use_multipaint`, `mesh.use_mirror_vertex_groups`; brushes `"Add Weight"` / `"Set Weight"`. |
| glTF `export_image_add_webp` | **5.3:** `export_image_add_compressed_images=True`, `export_compressed_images_type='WEBP'` or `'KTX2'`, `export_compressed_images_fallback=True`. |
| `bgl` / background GPU | `bgl` removed. Call `gpu.init()` before using `gpu` in `--background` (`5.2+`). |
| `scene["cycles"]` dict prop access | Attribute access only (`scene.cycles`); ID-props and RNA props are strictly separated (`5.0+`). |
| `shape_key_add()` default value | Creates keys at `value = 1.0` — explicitly set `.value = 0.0` when authoring morphs in Python. |

---

## 3. HeroCraft Modular 3D Avatar v3 — Precision Authoring & Fix Rules

Apply these four domain playbooks directly to resolve modular mannequin, garment, hair-card, and visor defects before submitting to `[ART-AUDITOR]`:

### 3.1 Mannequin Topology & Protected Decimation (`mannequin_male_base.glb` / `mannequin_female_base.glb`)
- **NEVER run blind uniform low-ratio decimation** (e.g., `ratio=0.30..0.32` across arms/forearms or `0.42` across the face) and **NEVER slice joints with crude vertical planes** — that collapses upper arms into twisted twigs and triggers `AUTO_REJECT_04_DEFORMED_ANATOMY` and `< 3,500 verts` gate failure.
- **Vertex-Group Protected Collapse Decimation:**
  1. Paint/assign a protection vertex group `PROTECT_DEFORM` (weight `1.0`) covering:
     - **`Neck Seam Ring`** (`NECK_SEAM_STANDARD_Y = 1.38m`, exact `0.000mm` boundary preservation — zero merge/collapse on seam ring!).
     - **Face deformation loops:** >= 3 concentric rings around eyes and mouth + nasolabial fold.
     - **Joint rings:** 3 loops at every bending joint (shoulder/deltoid, elbow, wrist, knee, ankle, 5-finger knuckles) plus 1 support loop on each side to preserve limb volume.
     - **5-finger hands** (`30` finger bones: `L 15 + R 15`).
  2. Run `DECIMATE` (`decimate_type='COLLAPSE'`, `use_symmetry=True`, `vertex_group='PROTECT_DEFORM'`, `invert_vertex_group=True`, `delimit={'SEAM', 'UV'}`) so reduction happens primarily on low-curvature flat torso/thigh regions first.
  3. After topology adjustments, run Blender 5.3 built-in `mesh.relax_edge_loops` and `mesh.space_edge_loops_evenly` along deltoid/bicep/collar loops to remove shading pinch lines.
- **Hard Density Floors (Female & Male Mannequins):**
  - Mannequin total: **`3,800–4,600 verts`** (clears `char_pipeline_scaffold.py validate-glb` `>= 3,500 verts` with margin) and **`4,000–4,850 tris`** (`<= 4,900` mannequin cap).
  - Limb minimum floor: `UPPER_ARMS >= 450–650 tris` (never `< 300`), `FOREARMS >= 350–500 tris`.
  - Assembled visible avatar budget: **`8,500–14,500 tris`** (`ModularAvatarAssembler.MAX_ASSEMBLED_TRIS = 14500`, `1.5–3.0 MB` WebGL2).
- **Stylized Anime Face Custom Normals (Eliminate Mouth/Chin Pinching):**
  - Transfer smooth face shading from a clean ellipsoid proxy using `Data Transfer` (`use_loop_data=True`, `data_types_loops={'CUSTOM_NORMAL'}`, `loop_mapping='POLYINTERP_NEAREST'`, masked to the face vertex group). In Blender 5.3, custom normals export directly to glTF without `use_auto_smooth`.

### 3.2 Fitted Garments, Short Sleeves & Skin-Weight Transfer (`TOP` / `BOTTOM` / `COAT` / `SHOES`)
- **NEVER chop a T-pose loose hoodie with planar cuts + blind `+6mm` outward inflation** — lowering to A-pose stretches mixed shoulder/armpit weights into jagged sleeve teeth, cardboard-box shoulders (`AUTO_REJECT_05`), neck V-dents, and white trapezius seam gaps.
- **Professional Game Garment Pipeline:**
  1. **Rest-Pose Surface Extraction:** Extract garment base faces from the body in its **rest pose** along clean anatomical edge loops (never diagonal plane bisections).
  2. **Calibrated Ease Offset & Thickness:** Push along vertex normals by calibrated ease (`5–10mm` fitted cotton/training tee, `10–20mm` hoodie/jacket, `15–30mm` armor), then apply outward `Solidify` (`2–4mm` cloth, `5–10mm` leather/armor) with clean rim loops (`use_rim=True`).
  3. **Collar & Cuff Polish:** Run `mesh.relax_edge_loops` + `mesh.space_edge_loops_evenly` along the neckline and sleeve hems. Keep **1 ring of body skin** under collars and cuffs so trapezius/wrist angles never expose white background triangles.
  4. **Weight Transfer from Mannequin Body (Single Source of Truth):**
     - Copy weights from the **mannequin body** (never from another garment layer) via `Data Transfer` (`data_types_verts={'VGROUP_WEIGHTS'}`, `vert_mapping='POLYINTERP_NEAREST'`, all vertex groups by name).
     - Clean strictly: `vertex_group_limit_total(limit=4)` → `vertex_group_normalize_all()` → drop weights `< 0.001` → light `vertex_group_smooth` across shoulder/axilla transitions so short sleeves bend smoothly from T-pose into A-pose without spikes.
     - Modifier order: **Shape Keys → Armature → (optional) Corrective Smooth** (prevents elbow/shoulder collapse). Remove any temporary `Surface Deform` after baking morph shape keys so poses are never double-applied.
  5. **Body Sub-Mesh Mask Sync (`0%` Clipping):**
     - Map covered regions accurately to `ModularAvatarAssembler` bitmask (`UPPER_ARMS=1`, `FOREARMS=2`, `TORSO_INNER=4`, `THIGHS=8`, `CALVES=16`, `FEET=32`).
     - Verify pose-aware poke-through at extreme combat bends: **elbow `115°–140°`**, **knee `95°–150°`**, and **arms raised overhead**. Zero body vertices may sit outward of or `< 0.5mm` from garment surfaces.

### 3.3 Tapered Anime Hair Cards & Modular Wigs (`Head_Wig_Socket`)
- **NEVER shorten hair with `bisect_plane` horizontal slicing** — flat blunt cross-sections trigger `AUTO_REJECT_02_SAUSAGE_HAIR`.
- **Tapered Multi-Layer Strand / Card Rules:**
  1. Layer from scalp outward: opaque inner skull cap (eliminates scalp gaps) → primary S/C-curved volume locks → thin flyaway silhouette cards.
  2. Taper every lock and hair card cleanly toward pointed tips (`<= 30%` tip width, tapering to crisp tips, staggered lengths — never uniform ruler-flat bottom edges).
  3. Align UVs vertically (**root `V = 0.0` → tip `V = 1.0`**) so `shaders/toon_character.gdshader` (`material_surface_type = 2.0`) renders a clean curved angel-ring specular band without donut artifacts.
  4. Normalize every wig `.glb` origin strictly to `Head_Wig_Socket` `(0, 0, 0)` (maps to `Head` bone local offset `Vector3(0.0, 0.165, 0.0)`), and fit temple/ear-side inner locks with `2–4mm` skull clearance across both Male and Female base heads (zero ear-side floating gap, zero jagged bang creases).
  5. Budget: `1,000–2,000 tris` per modular wig.

### 3.4 Hard-Surface Helmets, Visors & Weapons (`head_02_visor_helmet.glb`, Weapons)
- **Mid-Poly Non-Destructive Stack (Exact Order):**
  1. `Mirror` (`use_clip=True`, `use_mirror_merge=True`, author `x >= 0`).
  2. `Boolean` (`EXACT` or closed-mesh `MANIFOLD`, cutters extended slightly past surface — zero coplanar faces).
  3. `Bevel` (`limit_method='ANGLE'` at `30°` or `bevel_weight_edge`, `use_clamp_overlap=True`, `harden_normals=True`, `miter_outer='MITER_ARC'`, width `0.5–2%` of part size).
  4. `Weighted Normal` (`mode='FACE_AREA'`, `keep_sharp=True`, weight `50`) on smooth-shaded faces.
  5. `Triangulate` (`keep_custom_normals=True`, `BEAUTY`) only on the export copy.
- **Helmet & Mask Alignment:** Match rear cranium shell width harmoniously to faceplate/visor width in both front and side orthographic checks; eliminate unintended brow horizontal step grooves; weight rigid helmets **`100%` to the `Head` bone** (zero stretching).
- **UV Seam Rule:** Every hard edge (`> 60°`, `sharp_edge`) MUST be marked as a UV seam (`edge.use_seam = True`) so vertex splits happen once and baked/custom normals remain seam-free.

---

## 4. Mandatory Pre-Export Asset QA & Godot 4.7 / WebGL2 Export Contract

Never declare a Blender edit complete without reporting **exact numbers, not adjectives**:

### 4.1 Geometry, Skinning & Material QA Checklist
- [ ] **Counts & Budget:** Exact `verts`, `tris`, `materials`, `dimensions`, and file size (`MB`) reported per part and assembled (`8,500–14,500 tris`, `1.5–3.0 MB`).
- [ ] **Manifold & Normals:** Zero `inside_out_islands`, zero `inconsistent_normals_edges`, zero `nonmanifold_edges`, zero `degenerate_faces` (`dissolve_degenerate(threshold=1e-4)`), zero accidental `z-fighting` (`>= 2–5mm` ease) or `back_to_back` hidden duplicates.
- [ ] **Scale & Orientation:** Facing `+Z` forward (HeroCraft pipeline norm), feet at `Y = 0` after glTF Y-up conversion, object scale `(1, 1, 1)`, rotation `(0, 0, 0)`, zero negative scales.
- [ ] **UVs & Color Spaces:** Every mesh has `TEXCOORD_0` (`uv_maps >= 1`), zero-area UV faces `= 0`, texel density spread `<= 1.3`, packing margin `4px @ 1K` / `8px @ 2K`. Base Color / Emission = `sRGB`; Normal / ORM / AO = `Non-Color` (`is_data = True`).
- [ ] **4-Slot Look-Dev Hygiene:** Max 4 material slots (`Mat_Cloth`, `Mat_Skin`, `Mat_Hair`, `Mat_Metal`, plus optional `Mat_EyeCutout`), zero empty/unused material slots, zero primitive leftover node names (`Sphere.001`, `Cylinder`, `pil_face`).
- [ ] **Skinning Integrity:** `<= 4` bone influences per vertex, normalized (`sum == 1.0`), zero unweighted vertices on deforming meshes, `use_armature_deform_only=True`, shared `53+30` humanoid bone naming.
- [ ] **Outline Normal Seam Hygiene (Cel Shader):** Where UV/sharp edges risk outline cracking in `shaders/toon_outline.gdshader`, verify clean welded or smoothed outline normals and exclude alpha-cutout eyelash slots from hull outline passes.

### 4.2 Export & Studio Verification Handoff
1. Export binary `.glb` (`glTF 2.0`, Y-up meters, `export_materials='EXPORT'`, `export_normals=True`, `export_skins=True`, `export_all_influences=False` / 4-bone cap; for WebGL2 texture budgets use `1024–2048px` textures and Blender 5.3 `export_image_add_compressed_images` if compatible with Godot import settings).
2. Run HeroCraft mechanical gate:
   `py tools/char_pipeline_scaffold.py validate-glb <exported.glb>` → MUST exit `0`.
3. Render Forward+ real-GPU **5-angle review shots** (`front`, `side`, `back`, `face_closeup`, `in_game_pose`) + **swap/bend stress matrix** (`elbow 115°`, `knee 95°`) to external staging folder (never inside repo) and hand off to independent **`[ART-AUDITOR]` (`gemini-4-carbon-high`)** as `AWAITING_ART_AUDIT`.
