"""Free image-to-video maker for KINGDOM (runs on your own PC, no account, no cost).

Uses the open-source LTX-Video model (Lightricks, Apache-2.0 code) through the
`diffusers` library, with a simple web page made by Gradio.
Start it with "2 - Start video maker.cmd"; it opens in your browser.
"""
import os
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
# Keep the big model download inside this folder, so it is easy to find and delete.
os.environ.setdefault("HF_HOME", str(HERE / "models"))
OUT_DIR = HERE / "outputs"
OUT_DIR.mkdir(exist_ok=True)

import gradio as gr
import torch
from diffusers import LTXImageToVideoPipeline
from diffusers.utils import export_to_video
from transformers import T5EncoderModel

MODEL_ID = "Lightricks/LTX-Video"
FPS = 24
NEGATIVE = "worst quality, inconsistent motion, blurry, jittery, distorted"

_pipe = None
_low_vram = None
_text_encoder = None
# Testing only: I2V_CPU=1 runs everything on the processor (very slow, no graphics card needed).
CPU_TEST = os.environ.get("I2V_CPU") == "1"
DEVICE = "cpu" if CPU_TEST else "cuda"


def gpu_dtype():
    """Newer cards (RTX 30xx and later) are fast in bfloat16. Older ones such as the
    GTX 10xx series have no fast bfloat16/float16 maths, so they run in float32."""
    if CPU_TEST:
        return torch.float32
    major, _ = torch.cuda.get_device_capability(0)
    return torch.bfloat16 if major >= 8 else torch.float32


def get_pipe(low_vram: bool):
    """Load the model once (first run downloads it, roughly 28 GB)."""
    global _pipe, _low_vram
    if _pipe is not None and _low_vram == low_vram:
        return _pipe
    if not CPU_TEST and not torch.cuda.is_available():
        raise gr.Error("No NVIDIA graphics card found by PyTorch. Re-run '1 - Install.cmd' and check the README.")
    _pipe = None
    if not CPU_TEST:
        torch.cuda.empty_cache()
    # The text reader (T5) is huge, so it runs separately on the processor (see encode()).
    pipe = LTXImageToVideoPipeline.from_pretrained(MODEL_ID, text_encoder=None, torch_dtype=gpu_dtype())
    if CPU_TEST:
        pass
    elif low_vram:
        pipe.enable_sequential_cpu_offload()  # slowest, smallest memory use
    else:
        pipe.enable_model_cpu_offload()  # keeps only the active part on the card
    pipe.vae.enable_tiling()
    _pipe, _low_vram = pipe, low_vram
    return pipe


def encode(pipe, text: str):
    """Turn the words into numbers on the processor (CPU), keeping the graphics card free."""
    global _text_encoder
    if _text_encoder is None:
        _text_encoder = T5EncoderModel.from_pretrained(MODEL_ID, subfolder="text_encoder", torch_dtype=torch.bfloat16)
        _text_encoder.eval()
    tok = pipe.tokenizer(text, padding="max_length", max_length=128, truncation=True,
                         add_special_tokens=True, return_tensors="pt")
    with torch.no_grad():
        emb = _text_encoder(tok.input_ids)[0]
    return emb.to(DEVICE, gpu_dtype()), tok.attention_mask.bool().to(DEVICE)


def fit_size(img, long_side: int):
    """Keep the picture's shape; both sides must be multiples of 32."""
    w, h = img.size
    scale = long_side / max(w, h)
    w = max(32, int(round(w * scale / 32)) * 32)
    h = max(32, int(round(h * scale / 32)) * 32)
    return w, h


def generate(image, prompt, seconds, quality, steps, seed, low_vram, progress=gr.Progress()):
    if image is None:
        raise gr.Error("Add a picture first.")
    long_side = {"Fast (512)": 512, "Normal (704)": 704, "High (960, needs 16 GB+)": 960}[quality]
    image = image.convert("RGB")
    w, h = fit_size(image, long_side)
    image = image.resize((w, h))
    frames = int(round(seconds * FPS / 8)) * 8 + 1  # the model needs 8*k + 1 frames
    seed = int(seed) if seed >= 0 else int(time.time()) % 2**31

    progress(0, desc="Loading the model (first time: big download)...")
    pipe = get_pipe(low_vram)
    progress(0, desc="Reading your description...")
    pos, pos_mask = encode(pipe, prompt or "the scene comes to life with gentle natural motion")
    neg, neg_mask = encode(pipe, NEGATIVE)

    def on_step(p, i, t, kw):
        progress((i + 1) / steps, desc=f"Making video: step {i + 1} of {steps}")
        return kw

    result = pipe(
        image=image,
        prompt_embeds=pos,
        prompt_attention_mask=pos_mask,
        negative_prompt_embeds=neg,
        negative_prompt_attention_mask=neg_mask,
        width=w,
        height=h,
        num_frames=frames,
        frame_rate=FPS,
        num_inference_steps=int(steps),
        generator=torch.Generator("cpu").manual_seed(seed),
        callback_on_step_end=on_step,
    ).frames[0]

    out = OUT_DIR / f"video_{time.strftime('%Y%m%d_%H%M%S')}_seed{seed}.mp4"
    export_to_video(result, str(out), fps=FPS)
    return str(out), f"Saved: {out}  (seed {seed}, {w}x{h}, {frames} frames)"


with gr.Blocks(title="Image to Video") as demo:
    gr.Markdown(
        "# Image to Video\n"
        "Add a picture, describe the movement you want, press **Make video**. "
        "Runs on your own graphics card: free, private, no account. "
        "Videos are also saved in the `outputs` folder."
    )
    with gr.Row():
        with gr.Column():
            image = gr.Image(type="pil", label="Picture")
            prompt = gr.Textbox(
                label="Describe the motion",
                lines=3,
                placeholder="e.g. a knight slowly raises his sword, torches flicker, mist drifts across the ground, the camera pushes in",
            )
            seconds = gr.Slider(1, 6, value=3, step=1, label="Length (seconds)")
            quality = gr.Radio(["Fast (512)", "Normal (704)", "High (960, needs 16 GB+)"], value="Fast (512)", label="Size")
            with gr.Accordion("More settings", open=False):
                steps = gr.Slider(10, 60, value=30, step=1, label="Steps (more = better but slower)")
                seed = gr.Number(value=-1, precision=0, label="Seed (-1 = random; reuse a seed to repeat a result)")
                low_vram = gr.Checkbox(value=False, label="Low memory mode (tick this if you get 'out of memory'; much slower)")
            go = gr.Button("Make video", variant="primary")
        with gr.Column():
            video = gr.Video(label="Result")
            info = gr.Markdown()
    go.click(generate, [image, prompt, seconds, quality, steps, seed, low_vram], [video, info])

if __name__ == "__main__":
    demo.queue().launch(inbrowser=True, server_name="127.0.0.1")
