# The six shipped models

These are the models inside `Lookie/Resources/nca.bin`, cut into one folder each with `check_nca.py --split`. Each folder has `nca.bin` (one model, 5856 float32 values) and `nca.json` (slot, colour, character, `meanRGB`). It is the same shape `train_nca.py` writes, so `pack_models.py` can pack them.

There is no `model.pt` checkpoint and no original training preview: neither exists in PuffyPond2 or Lookie. Only the packed weights survived. The pictures in `previews/` are new renders of these weights made by `preview_nca.py`, not the original training previews.

| Folder | Slot | Colour | Character |
|---|---|---|---|
| `model0` | 0 | red | Ladybug (Kepik) |
| `model1` | 1 | blue | Butterfly (Kupu-kupu) |
| `model2` | 2 | yellow | unused |
| `model3` | 3 | orange | Snail (Siput) |
| `model4` | 4 | green | Frog (Katak) |
| `model5` | 5 | purple | unused |

## Packing them again gives the shipped file

From the repo root. `pack_models.py` needs `numpy` (see `../README.md`, "Setup"):

```bash
tools/nca/.venv/bin/python tools/nca/pack_models.py /tmp/nca-repacked.bin tools/nca/models/model{0,1,2,3,4,5}
cmp /tmp/nca-repacked.bin Lookie/Resources/nca.bin && echo IDENTICAL
```

Result on 8 Nov 2026: `6 models -> ... (35160 floats, 140640 bytes)` and `IDENTICAL`. The same check without numpy:

```bash
python3 -I tools/nca/check_nca.py Lookie/Resources/nca.bin --verify-models tools/nca/models
```

If you change a model here, pack again and check before you replace `Lookie/Resources/nca.bin`.

## Previews

`previews/model0.png` to `model5.png` and `previews/contact_sheet.png` (3 x 2: red, blue, yellow / orange, green, purple). Made with:

```bash
tools/nca/.venv/bin/python tools/nca/preview_nca.py tools/nca/models tools/nca/models/previews
```

Each starts from a blank grid, 128 x 128, 200 steps, the app's settings (stride 1, no jitter, dt 1, fire rate 0.5, wrapping edges). The random numbers that pick which cells fire are numpy's, not the shader's hash, so a texture looks the same in kind but not pixel for pixel. A cheap check against the stored data: the mean colour of each render is within about 0.01 of the model's `meanRGB` (for example orange: render 0.981, 0.622, 0.137, stored 0.984, 0.624, 0.138). That shows the filter order and the layout of `nca.bin` are read the right way. It is not a comparison with the Metal output, which needs a device or the simulator and a look at the screen.
