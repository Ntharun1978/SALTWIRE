# Assets

| Asset | Stage | Source | Licence | Triangles | Texture |
| --- | --- | --- | --- | --- | --- |
| Alegreya Sans Medium, Bold | 2 | github.com/google/fonts, Huerta Tipográfica | SIL OFL 1.1 (`assets/fonts/OFL.txt`) | – | – |
| Alegreya and Alegreya Italic, variable weight | 2 | github.com/google/fonts, Huerta Tipográfica | SIL OFL 1.1 (`assets/fonts/OFL-Alegreya.txt`) | – | – |
| Action and menu icons, 73 line drawings | 2 | `tools/ui_art/icons.py`, `assets/icons/` | Project | – | 32x32 drawing, 128 px in use |
| Engraved region stamps, seven | 2 | `tools/ui_art/pictures.py`, `assets/ui/stamp_*.png` | Project | – | 320x400 |
| Engraved weapon pictures, three | 2 | `tools/ui_art/pictures.py`, `assets/ui/arm_*.png` | Project | – | 320x200 |
| Paper grain | 2 | `tools/ui_art/pictures.py`, `assets/ui/grain.png` | Project | – | 512x512 |
| Envelope travel cover | 2 | `scripts/ui/envelope.gdshader`, `scripts/ui/travel_cover.gd` | Project | – | grain |
| Speaker portraits, cut paper | 2 | `scripts/ui/portrait.gd` | Project | – | none |
| App icon | 1 | Drawn by script for this project | Project | – | 432 px |
| Title backdrop | 1 | `scripts/ui/title_backdrop.gd` | Project | – | none |
| One-shot sounds, 31 cues in 37 files (`assets/audio`) | 1 | Synthesised by `tools/make_audio.py` and `tools/audio_cues.py`; no samples | Project | – | – |
| Quay and Rainroot music, travel and danger layers | 1 | Composed and synthesised by `tools/audio_music.py`; no samples | Project | – | – |
| Sea ambience loop | 1 | Synthesised by `tools/audio_music.py`; no samples | Project | – | – |
| Human head shape and facial movements, basis of Iri's face | 3 | MakeHuman, github.com/makehumancommunity/makehuman, extracted by `tools/people/human/pick.py` | CC0 1.0 (`tools/people/human/LICENSE.md`) | – | – |
| Masks for lips, eyelids, ears and mouth | 3 | MPFB2, github.com/makehumancommunity/mpfb2 | CC0 1.0 (`tools/people/human/LICENSE.md`) | – | 4 small masks, used while building only |
| Iri's face, 13 movements, eyes, lashes, teeth, coiled bun | 3 | `tools/people/make_face.py`, `human_net.py`, `human_skin.py`, `iri_hair.py`; drawn by `scripts/art/face_model.gd` | Project, on the two rows above | 9,600, 3,299, 950 by distance | `iri_skin_a.png`, `iri_skin_b.png` 1024 px, `coils.png` 512 px |
| Faces of 27 named townspeople and of strangers, five painted skins, beards, coiled hair | 2 | `tools/people/folk_faces.py`, `make_folkface.py`, `human_skin.py`, `make_hair.py`; drawn by `scripts/art/folk_face.gd`, `face_model.gd` | Project, on the MakeHuman and MPFB2 rows above | 5,200, 1,700, 460 by distance | 10 sheets of 1024 |
| Iri, skinned body with face and hair | 2 | Sculpted by `tools/make_people.py`; put together in `scripts/art/iri_body.gd` | Project | about 34,000 with face, hair and cape, two lighter index lists for distance | people atlas and grain |
| Sculpted parts for Iri and the townspeople: hands, clothes, hair, hats | 2 | `tools/make_people.py`, `tools/people/*.py`, `tools/pack_people.gd`, `assets/people/parts.res` | Project | – | – |
| People atlas (normals and shade) and skin, cloth and hair grain | 2 | `tools/make_people.py`, `assets/people/atlas.png`, `grain.png` | Project | – | – |
| Iri's cape, simulated cloth, 13 × 7 points smoothed over a finer sheet | 2 | `scripts/art/iri_cape.gd`, `cape.gdshader` | Project | 2,028 | grain |
| Iri's animation, all by formula | 2 | `scripts/art/iri_anim.gd`, `iri_gait.gd`, `iri_moves.gd`, `iri_poses.gd` | Project | – | – |
| Shuttle, Twin Needles, Great Spool | 2 | `scripts/art/iri_weapons.gd`, held by `iri_arms.gd` | Project | 3,818, 2 × 1,840, 6,586 | people atlas and grain |
| Swing trails and one-shot bursts | 2 | `scripts/art/swing_trail.gd`, `burst.gd` and their shaders | Project | up to 56 a burst | none |
| Townspeople, 25 named looks and any other name | 2 | `scripts/art/person_*.gd`, `people_parts.gd`, `people_store.gd`, `data/people_looks_r1.json` | Project | 10,000 to 12,500 with face and hair, two lighter index lists for distance | people atlas and grain |
| Tuck | 2 | `scripts/art/tuck_model.gd`, `scripts/actors/tuck.gd` | Project | 270 | none |
| Grain, water and leaf textures | 2 | `tools/make_textures.py` | Project | – | 2 × 512 px, leaves 1024 px |
| Rock, grit and grass blade textures | 2 | `tools/make_ground_textures.py` | Project | – | 2 × 1024 px, 1024 × 256 px |
| Clouds | 2 | `tools/make_sky.py`, takes some minutes | Project | – | 1024 px, two halves of the sky |
| Low banks of mist, smoke, spray, gulls | 2 | `mist_banks.gd`, `small_life.gd` | Project | none | grain |
| Scenery shaders (ground, grass, foliage, stone and timber, sea, sky, water, cloth, sail, rain, sunbeams, horizon) | 2 | `scripts/art/*.gdshader` | Project | – | shared |
| Island colours and layout of scenery | 2 | `data/dressing_r1.json`, `data/colours_r1.json` | Project | – | – |
| Trees, bamboo, ferns, flowers, grass, stones | 2 | `scripts/art/flora_kit.gd` | Project | mangrove 1230 / 374 / 126, broadleaf 704 / 280 / 136, bamboo 552 / 126 / 84 | leaves |
| Houses, roofs, bell tower | 2 | `scripts/art/town_kit.gd` | Project | one mesh per district, up to 14k with fine parts | – |
| Harbour props: stalls, crates, lamps, nets, boats, rope rails | 2 | `scripts/art/prop_kit.gd` | Project | in the district meshes | – |
| Post Office hall and sorting wheel | 2 | `scripts/world/post_office.gd` | Project | 1.8k and the hall mesh | – |
| Town square and market paving: wind rose, borders, bands | 2 | `scripts/world/quay_floor.gd` | Project | 2k | brush |
| Upside-down tree | 2 | `scripts/world/upside_tree.gd` | Project | 12.1k | leaves |
| Far views of islands that are resting: Kiln Sound, The Fold, Lantern Deep | 2 | `scripts/world/landmarks.gd` | Project | 3.9k together | none |
| Skiff with lateen sail | 2 | `scripts/art/skiff_model.gd` | Project | 2.1k | brush |
| Stamp post, thread ring stand, ladder | 2 | `scripts/world/post.gd`, `thread_ring.gd`, `ladder.gd` | Project | 1.3k, 0.4k, 0.3k | brush |
| One-shot sounds for the other islands, 47 cues (`data/audio_r2.json`) | 1 | Synthesised by `tools/audio_cues_isles.py` and `tools/audio_cues_home.py`; no samples | Project | – | – |
| Kiln Sound, Fold, Lantern Deep, Bellwake and title music | 1 | Composed and synthesised by `tools/audio_islands.py`; no samples | Project | – | – |
| Boss layers, Registrar's waltz and ending music | 1 | Composed and synthesised by `tools/audio_bosses.py`; no samples | Project | – | – |
| Glide wind loop | 1 | Synthesised by `tools/audio_cues_home.py`; no samples | Project | – | – |
| Corner maps, ground samples | 2 | Baked by `tools/bake_ways.sh` from the project's own islands | Project | – | `assets/map/`, `data/ways_*.res` |
| Interface atlas | 2 | Baked by `tools/make_atlas.gd` from the project's own icons and shapes | Project | – | `assets/ui/hud_atlas.png` |
| Cloud shadows over land and sea | 2 | `under_clouds` in `scripts/art/paint.gdshaderinc` | Project | none | brush |
| Hem, the Sailcloth Heron | 2 | `scripts/art/hem_model.gd` | Project | 4,200 | none |
| Clerk of Withheld Rain | 2 | `scripts/art/clerk_model.gd` | Project | 8,330 | none |
| Cinder Twins, two hares | 2 | `scripts/art/hare_model.gd` | Project | 3,512 each | none |
| Glassmother | 2 | `scripts/art/glassmother_model.gd` | Project | 7,788 | none |
| Bellram | 2 | `scripts/art/bellram_model.gd` | Project | 8,372 | none |
| Chorus Ray | 2 | `scripts/art/ray_model.gd` | Project | 7,448 | none |
| Locksmith Eel | 2 | `scripts/art/eel_model.gd` | Project | 2,662 | none |
| The Inward Light | 2 | `scripts/art/crab_model.gd` | Project | 7,094 | none |
| The Registrar of Lost Things | 2 | `scripts/art/registrar_model.gd`, `registrar_face.gd`, `registrar_mirrors.gd` | Project | 21,932 | none |
| Field creatures: nipper, misprint, drummer, scanner, repeater, knot | 2 | `scripts/art/*_model.gd` | Project | 636, 636, 1,636, 1,008, 748, 1,060 | none |
| Kiln Sound: kilns, molten river, tiled yard, glassworks | 2 | `scripts/world/kiln_*.gd`, `scripts/art/kiln_*.gd`, `molten.gdshader`, `kiln_ground.gdshader` | Project | shared meshes | brush |
| Sewn cloth, layered rock, fallen plaster and litter on the ground | 2 | `scripts/art/solid_body.gdshaderinc`, `litter` in `scripts/art/surface.gdshaderinc`, `scripts/art/fold_kit.gd` | Project | none (drawn in the shader; litter is off with simple graphics) | brush |
| The Fold: paper cliffs, fans, kites, bandstand | 2 | `scripts/world/fold_*.gd`, `scripts/art/fold_kit.gd`, `fold_cloth.gdshader` | Project | shared meshes | brush |
| Lantern Deep: reef, caves, lighthouse, lift | 2 | `scripts/world/deep_*.gd`, `scripts/world/reef_tower.gd`, `scripts/art/cave_kit.gd`, `deep_*.gd` | Project | shared meshes | brush |
| Bellwake: raft town, market, bell tower, night | 2 | `scripts/world/bell_*.gd`, `scripts/art/bell_tower_model.gd`, `boat_kit.gd` | Project | shared meshes | brush |
| Sorting Hall and festival dock for the endings | 2 | `scripts/world/sorting_hall.gd`, `ending_stage.gd`, `scripts/art/hall_*.gd`, `festival_art.gd` | Project | shared meshes | brush |
| Ferry | 2 | `scripts/art/ferry_model.gd` | Project | 400 | none |
| Sounds for the finale | 1 | Synthesised by `tools/make_audio_r6.py`; no samples | Project | – | – |

Triangles come from `tests/count_models.gd`. Nothing here was downloaded except the two typefaces and the engine.
Stage 1 means that a person has not judged it yet. Every sound is at stage 1, because nobody has listened to it.
