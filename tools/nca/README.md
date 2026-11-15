# NCA texture tools

Tools that make `Lookie/Resources/nca.bin`, the file that gives the painting characters their grown paint texture. This folder lives outside `Lookie/`, so none of it goes into the app.

## What the model is

A neural cellular automaton (NCA), from "Self-Organising Textures" (Distill, 2021). Every paint pixel holds 12 numbers. Each step, a pixel looks at itself and its 8 neighbours with four fixed filters (identity, Sobel-x, Sobel-y, Laplacian), which gives 48 numbers. A tiny network (48 in, 96 hidden with ReLU, 12 out) says how to change the pixel. Run it many times from a blank pixel and a texture grows by itself. The first three of the 12 numbers are the colour (centred on 0, so add 0.5).

The app runs this on the GPU in `ncaStep` in `Lookie/Engines/Paint/Shell/PaintShaders.metal`, only where a character has painted.

## The four characters

There are six models, one per paint colour, in the order of `Paint.colors` (`Lookie/Engines/Paint/Core/Paint.swift`). Four are used by a character (`PaintTool.colorIndex`):

| Slot | Colour | Used by | Trained from |
|---|---|---|---|
| 0 | red | Ladybug (Kepik) | ladybug red target |
| 1 | blue | Butterfly (Kupu-kupu) | butterfly blue target |
| 2 | yellow | nobody yet | octopus yellow target |
| 3 | orange | Snail (Siput) | ladybug orange target |
| 4 | green | Frog (Katak) | butterfly green target |
| 5 | purple | nobody yet | octopus purple target |

The "trained from" column is what the PuffyPond2 packer comment says. The trained weights and most of the training material are not in a repository (see "What is missing").

## Setup

```bash
cd tools/nca
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

`.venv/`, `runs/` and any `.pt` checkpoint are git-ignored. Packing only needs `numpy`. Checking needs nothing but Python.

## Train one model

Needs a texture picture (a centre square is cropped) and a machine with a GPU (Apple `mps` or CUDA); on a CPU it is very slow. The default run is 5000 iterations at 128 x 128. Training also downloads the VGG16 weights from the torchvision server on first run.

```bash
.venv/bin/python train_nca.py --target targets/ladybug/red.jpg --out runs/ladybug/red
```

Add `--gray` to train on brightness only. Leave `--stride`, `--jitter`, `--dt` and `--fire-rate` at their defaults: the app uses stride 1, jitter 0, dt 1 and fire rate 0.5 (see the shader numbers below). Each run folder gets `nca.bin` (one model, 5856 floats), `nca.json` (holds `meanRGB`), `model.pt` and preview pictures. Look at the previews before you pack.

## Pack the six models

Give the six run folders in slot order (red, blue, yellow, orange, green, purple):

```bash
.venv/bin/python pack_models.py ../../Lookie/Resources/nca.bin \
    runs/ladybug/red runs/butterfly/blue runs/octopus/yellow \
    runs/ladybug/orange runs/butterfly/green runs/octopus/purple
```

Then check the result (no packages needed) and run the unit tests:

```bash
python3 -I check_nca.py ../../Lookie/Resources/nca.bin
xcodebuild test -scheme Lookie -only-testing:LookieTests/NCAModelFileTests -destination 'platform=iOS Simulator,name=iPad mini (A17 Pro)'
```

`check_nca.py --split DIR` goes the other way: it cuts a packed file into six run folders (`DIR/model0` to `DIR/model5`). Packing those again gives the same bytes back. The shipped six are kept in `models/` (see `models/README.md`); `check_nca.py Lookie/Resources/nca.bin --verify-models tools/nca/models` checks that they still pack to the shipped file.

## Look at the models

```bash
.venv/bin/python preview_nca.py models models/previews
```

Grows each shipped model from a blank grid with the app's settings and writes one PNG per model plus a contact sheet (`models/previews/`, committed). Needs `numpy` only.

## Byte layout of `nca.bin`

Float32, little-endian, no header, 140 640 bytes (35 160 floats).

| Floats | Content |
|---|---|
| 0 to 35 135 (6 x 5856) | the six models' weights, model after model |
| 35 136 to 35 159 (6 x 4) | the six models' mean colour, each `r, g, b, 0` (0 to 1) |

One model is 5856 floats, in this order:

| Floats in the model | Content | Shape |
|---|---|---|
| 0 to 4607 | `w1` | `[96][48]` (hidden unit, then input) |
| 4608 to 4703 | `b1` | `[96]` |
| 4704 to 5855 | `w2` | `[12][96]`, no bias |

An input (one of the 48) is `channel * 4 + filter`, filters in the order identity, Sobel-x, Sobel-y, Laplacian (raw values, not rescaled). The mean colour of a model is read by the shade pass to tell whether the texture is brighter or darker than its own average.

`PaintLayer.loadNCAWeights` takes the first `6 * 5856 * 4` bytes as the weight buffer and the next `6 * 4 * 4` bytes as the means buffer, and ignores the file when the size is not exactly 140 640. A wrong size does not crash: the characters paint plain watercolour without the texture. That is why `LookieTests/Engines/Paint/NCAModelFileTests.swift` checks the size.

## Numbers that must match the shader and `PaintLayer`

| Number | Training (`train_nca.py`) | Shader and app |
|---|---|---|
| state channels | `--channels 12` | `kNCAChannels = 12` |
| hidden units | `--hidden 96` | `kNCAHidden = 96` |
| filters | identity, Sobel-x, Sobel-y, Laplacian, raw | `ncaStep` kernels |
| weights per model | 5856 | `ncaWeightCount = 5856` in `PaintLayer` |
| models | 6 | `ncaModelCount = 6` (and `Paint.colors.count`) |
| neighbour stride | `--stride 1` | `ncaStride = 1` |
| stride jitter | `--jitter 0` | `ncaJitter = 0` |
| time step | `--dt 1` | `ncaDT = 1` |
| fire rate | `--fire-rate 0.5` | `ncaFireRate = 0.5` |
| colour | `rgb = state[0:3] + 0.5` | the shade pass adds 0.5 |
| seed | all zeros | NCA brush starts from a zero state |

Change one of these on one side and you must change the other, then pack again. If you change the channels or hidden count, `pack_models.py`, `check_nca.py`, the shader constants and `PaintLayer` must all change too.

## What is missing

The weights and the run folders (`nca.json`, `model.pt`) are in no repository; only the packed `nca.bin` survives. The ten training target pictures (about 620 KB: `butterfly/{blue,green}.jpeg`, `ladybug/{orange,red}.jpeg` and six `octopus/*-texture.*`) exist only inside a git stash entry of the PuffyPond2 clone (commit `693a8c0f`, path `tools/nca/targets/`), never on a branch. They were not copied here: their source and licence are not recorded, and the clone's stash is the owner's local state. Neither `torch` nor a GPU was used in this chunk, so nothing was retrained.

So the six models cannot be retrained to the same weights today (training also starts from random numbers). What is kept instead: the shipped `nca.bin` cut into six run folders in `models/` (no `model.pt` among them), which pack back to the shipped file byte for byte. That proves the packer and the layout above; it does not prove how the weights were trained. The training targets are still not in Lookie; the owner decides whether they should be.

To make a new texture you need your own target pictures.
