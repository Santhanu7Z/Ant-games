"""Cuts Pip out of the menu picture, so Game Over can put him in shadow.

The hand-drawn outline in art.html (menu_pip_mask) is only roughly right; this
refines it against the picture's own edges. build.mjs runs it after drawing that piece.
"""
import os
import cv2
import numpy as np
from PIL import Image

UI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets/ui")
MASK = os.path.join(UI, "menu_pip_mask.webp")

picture = np.array(Image.open(os.path.join(UI, "menu_backdrop.webp")).convert("RGB"))
rough = np.array(Image.open(MASK).convert("L").resize((picture.shape[1], picture.shape[0])))
inside = (rough > 128).astype(np.uint8)


def round_brush(size):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (size, size))


guess = np.full(inside.shape, cv2.GC_BGD, np.uint8)
guess[cv2.dilate(inside, round_brush(41)) > 0] = cv2.GC_PR_BGD
guess[inside > 0] = cv2.GC_PR_FGD
guess[cv2.erode(inside, round_brush(13)) > 0] = cv2.GC_FGD
# The shadow behind his left foot is as dark as he is; it is ground.
guess[695:762, 925:1000] = cv2.GC_BGD
models = np.zeros((1, 65)), np.zeros((1, 65))
cv2.setRNGSeed(1)
cv2.grabCut(picture, guess, None, models[0], models[1], 8, cv2.GC_INIT_WITH_MASK)
found = np.isin(guess, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.uint8) * 255
found = cv2.morphologyEx(found, cv2.MORPH_CLOSE, round_brush(5))
found = cv2.GaussianBlur(found, (0, 0), 0.8)
Image.fromarray(found).convert("RGBA").save(MASK, quality=93, method=6)
