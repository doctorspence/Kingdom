# Image to Video (free, runs on your PC)

Turns a still picture into a short video clip where things actually move, using the
free open-source **LTX-Video** model. Nothing is uploaded anywhere; no account, no usage, no cost.

## What you need
- An **NVIDIA** graphics card with **8 GB+** video memory (12 GB+ is comfortable).
- **24 GB+** normal memory (32 GB is best; 16 GB may be too little on older cards), about **35 GB** free disk space.
- **Python 3.12** from python.org (tick "Add python.exe to PATH" when installing).

## Use it
1. Double-click **`1 - Install.cmd`** (one time, ~10 minutes).
2. Double-click **`2 - Start video maker.cmd`**. A page opens in your browser.
3. Add a picture, describe the motion, press **Make video**.
   The very first time it downloads the model (~28 GB) into `models/`.
   Finished videos are saved in `outputs/`.

## Older cards (GTX 1080 Ti and other GTX 10xx)
They work, but they lack the fast maths newer cards have, so the tool runs them in
full precision (float32). Expect several minutes per clip at Fast size, more at Normal.
Normal (704) is the most a 1080 Ti should try; skip High.

## Tips
- Describe the movement, not the picture: "torches flicker, mist drifts, the camera slowly pushes in".
- Start with **Fast** size and 2-3 seconds to try ideas, then go bigger.
- Same seed + same settings = same result. Change the seed for a different take.
- "Out of memory": tick **Low memory mode**, pick a smaller size or fewer seconds.
- To remove everything, delete this folder's `.venv` and `models` folders.
