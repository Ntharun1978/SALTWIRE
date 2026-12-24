# How to build faces that look human

A recipe for this game and for the next one. It needs no paid tool, no online service and no account. Everything runs from scripts, so a face can be changed and built again at any time.

## The idea in five lines

1. Start from a measured human head. Never sculpt a head from formulas, balls and noise: people see at once that it is wrong.
2. Change it with measured features: descent, age, sex, then nose, jaw, eyes and lips.
3. Paint the skin with depth, blood, pores and age, not with one flat colour.
4. Move it with muscle shapes (blink, smile, frown and so on), never by turning a few bones.
5. Look at it in the real game, at the distance a player sees it, and bring the camera close when somebody speaks.

## Tools and licences

| Tool | What for | Licence |
|---|---|---|
| [MakeHuman](https://github.com/makehumancommunity/makehuman) | The head net, its features and its facial movements | The net and its shapes are CC0: free for any use, also commercial, no credit needed. The program itself is AGPL, so take only the data, never its code |
| [MPFB2](https://github.com/makehumancommunity/mpfb2) | Small masks for lips, lids, ears and the inside of the mouth | The assets are CC0. The add-on's code is GPL, so take only the data |
| Python with numpy, scipy, Pillow, trimesh | Building the faces | Free, used while building only |
| Godot blend shapes and one shader | Showing and moving them | MIT |

Check the licence of the exact files again when you copy them into a new project. Keep the licence text beside them, as in `tools/people/human/LICENSE.md`.

## Steps, and where each one lives

| Step | What happens | File |
|---|---|---|
| 1. Take the head | Only the head, the features and the movements are cut out of MakeHuman | `tools/people/human/pick.py`, `human_net.py` |
| 2. Describe each person | One line for each: descent, age, sex, weight, then their own features | `tools/people/folk_faces.py` |
| 3. Build the net | One net for everybody, about 2,800 points. A person is a list of shifts of those points. The main character has a finer net of her own | `make_face.py`, `make_folkface.py` |
| 4. Paint the skin | Relief of pores and lines, hollows, lips, blood, brows, roots of hair and beard. Five sheets: child, woman, man, older woman, older man. The skin colour comes on top | `human_skin.py` |
| 5. Hair, beards, hats | Made once on a plain head. Each point knows the four skin points below it and follows them, so hair fits every head and beards move with the mouth | `make_hair.py`, `iri_hair.py`, `hats.py`, `tie()` in `build_all.py` |
| 6. Move the face | 13 movements, mixed into 14 moods | `scripts/art/face_model.gd` |
| 7. Speak | Each letter asks for a shape of the lips, which close for m, b and p and rest at commas and full stops | `scripts/art/speech.gd` |
| 8. Feel | One mood for the speaker and one for the listener, for every line of dialogue | `data/moods.json`, `scripts/world/feelings.gd` |
| 9. Show | The camera comes close for a conversation and closer for a strong feeling. A soft lamp lights the face | `scripts/world/film.gd` |

To build again after a change:

```
python3 tools/make_people.py face folkface hair
godot --headless --path . --script res://tools/pack_people.gd
godot --headless --path . --import
```

## Adding a person

1. Add a look to `data/people_looks_r1.json`: age, height, skin, hair, clothes.
2. Add a line with the same name to `FOLK` in `folk_faces.py`. Three or four strong features make a person; twenty weak ones make nobody.
3. Build, then look at them beside the others: `WHO="New name,Jaya" tools/shots.sh people_heads`.
4. Run `tools/check.sh test_faces`. It fails when two people look alike or a line has no mood.

Without a line in `folk_faces.py` a name still gets a steady face, blended from two people of the same kind and similar skin.

## The 13 movements

blink, wide, squint, up (brows), worry (inner brows), stern (brows down), smile, frown, press (lips), open (jaw), round, spread, sneer.

A feeling is always brows **and** lids **and** mouth. A smile without the lids looks false. Fear without the inner brows looks like surprise.

## Face checklist

Look at a picture for each point. Do not tick it from the code.

**Shape**
- [ ] The eyes sit halfway down the skull, and one eye fits between the two eyes.
- [ ] Seen from the side, the nose, lips and chin make a human profile, and the ear lies behind the jaw.
- [ ] The neck is not a tube, and nothing pokes out behind the collar.
- [ ] Two people beside each other cannot be mistaken for one another, even without hair and hat.

**Skin and eyes**
- [ ] Lips, cheeks, nose and ears are redder than the forehead.
- [ ] Pores and lines show close up and do not flicker from afar.
- [ ] No eye colour is bright. The white of the eye is not pure white, and the upper lid shades it.
- [ ] Older people have lines, bags and thinner lips, not only grey hair.

**Hair**
- [ ] The hairline is soft and uneven, and no skin shows through.
- [ ] Hair keeps its volume at 3, 10 and 25 metres.
- [ ] A beard follows the open mouth. No tuft floats.

**Movement**
- [ ] A blink closes the eye completely, for every eye size.
- [ ] Each mood can be named by somebody who has not been told what it is.
- [ ] The mouth shuts when the words end. Listeners react.
- [ ] Nothing snaps: a feeling takes about a third of a second to settle.

**In the game**
- [ ] When somebody speaks, their head fills at least a fifth of the height of the screen.
- [ ] The face can be read in sun, in shade, indoors and at night.
- [ ] The words on the screen never cover the face.
- [ ] It has been seen on a real phone.

## What went wrong here, so that it need not happen again

- **Formula heads.** The first heads here were sculpted from formulas and tuned again and again. The owner called them horrible, and was right. The first measured head was better at once.
- **Judging in a studio only.** The faces were good, but in talk scenes they were 40 pixels tall. Moving the camera did more than any detail.
- **Everybody too alike.** Small changes vanish under hair and hats. A test now measures the difference between every two people.
- **Hair made for another head.** Change the head first and make the hair on it afterwards, or it floats and cuts.
- **Bright colours from the palette.** Blue and yellow irises made people look ill. Eyes are now toned down in code.
- **Ask early.** One finished face shown to the owner before the others are built saves the most time.

## Cost

A townsperson is about 10,000 to 12,500 triangles near by, in two draw calls, and far fewer from afar. Faces stop moving beyond 24 metres, where nobody can see it. The five skins and all shapes added 18 MB to the app. These numbers come from the build machine. The game has not been measured on a real phone.
