"""The existing umbrella model in the vertex format of the new figures."""
import numpy as np
import outerwear
from folk_gait import ALL

SLOT = {outerwear.METAL: 10, outerwear.LINING: 8, outerwear.BAG: 6, outerwear.SECOND: 3, outerwear.TOP: 3}


def umbrella(hi):
    v, t = outerwear.umbrella(hi).arrays()
    slot = np.floor(v[:, 13]*16).astype(int)
    slot = np.array([SLOT.get(k, 8) for k in slot], float)
    b = np.zeros((len(v), 8), np.uint8)
    b[:, 0] = ALL.index('ferrule')
    b[:, 4] = 255
    c = np.zeros((len(v), 4), np.uint8)
    c[:, 0] = np.clip(v[:, 10]*255, 0, 255)
    return [[v[:, :3], v[:, 3:6], v[:, 6:8], np.stack([np.full(len(v), -1.), slot], 1), b, c, t]]
