"""Places on the shared texture and the baking of fine shape into it: red and green a normal, blue how hollow the spot is."""
import numpy as np
from scipy.ndimage import distance_transform_edt

SIZE = 2048


class Place:
    """A rectangle of the texture that holds a sheet whose lines sit at `us` and `vs`. Closely set lines get more room."""

    def __init__(self, x, y, w, h, us, vs, wu=None, wv=None, pad=3):
        self.box = (x, y, w, h)
        self.us, self.vs = np.asarray(us, float), np.asarray(vs, float)
        share = lambda k, w: np.concatenate([[0], np.cumsum(np.ones(len(k) - 1) if w is None else np.asarray(w, float))])
        su, sv = share(self.us, wu), share(self.vs, wv)
        self.su, self.sv = su / su[-1], sv / sv[-1]
        self.pad = pad

    def place(self, u, v):
        x, y, w, h = self.box
        a = np.interp(u, self.us, self.su)
        b = np.interp(v, self.vs, self.sv)
        return np.stack([(x + self.pad + a * (w - 2 * self.pad)) / SIZE, (y + self.pad + b * (h - 2 * self.pad)) / SIZE], 1).astype(np.float32)

    def texels(self):
        """The sheet place of every texel, padding included."""
        x, y, w, h = self.box
        a = np.clip((np.arange(w) + 0.5 - self.pad) / (w - 2 * self.pad), 0, 1)
        b = np.clip((np.arange(h) + 0.5 - self.pad) / (h - 2 * self.pad), 0, 1)
        return np.meshgrid(np.interp(a, self.su, self.us), np.interp(b, self.sv, self.vs))


class Canvas:
    def __init__(self):
        self.px = np.zeros((SIZE, SIZE, 3), np.float32)
        self.px[:] = [0.5, 0.5, 1.0]

    def bake(self, place, hi, lo_n, lo_t, shade=None):
        """`hi`, `lo_n` and `lo_t` are (h, w, 3) or (h, w, 4) fields in game axes; writes the tangent-space normal."""
        x, y, w, h = place.box
        n = lo_n / np.maximum(np.linalg.norm(lo_n, axis=-1, keepdims=True), 1e-9)
        t = lo_t[..., :3] - n * (lo_t[..., :3] * n).sum(-1, keepdims=True)
        t /= np.maximum(np.linalg.norm(t, axis=-1, keepdims=True), 1e-9)
        b = np.cross(n, t) * np.sign(lo_t[..., 3:4])
        m = np.stack([(hi * t).sum(-1), (hi * b).sum(-1), (hi * n).sum(-1)], -1)
        m[..., 2] = np.maximum(m[..., 2], 0.25)
        m /= np.linalg.norm(m, axis=-1, keepdims=True)
        out = self.px[y:y + h, x:x + w]
        out[..., 0] = m[..., 0] * 0.5 + 0.5
        out[..., 1] = m[..., 1] * 0.5 + 0.5
        out[..., 2] = 1.0 if shade is None else np.clip(shade, 0, 1)

    def flat(self, place, dx, dy, shade=None):
        """Writes a height field's slopes straight in, for sheets that are close to flat."""
        x, y, w, h = place.box
        k = 1 / np.sqrt(1 + dx * dx + dy * dy)
        out = self.px[y:y + h, x:x + w]
        out[..., 0], out[..., 1] = -dx * k * 0.5 + 0.5, dy * k * 0.5 + 0.5
        out[..., 2] = 1.0 if shade is None else np.clip(shade, 0, 1)


def between(place, us, vs, field):
    """A sheet's values at its lines (len(vs), len(us), k), read at every texel."""
    from scipy.interpolate import RegularGridInterpolator
    U, V = place.texels()
    f = RegularGridInterpolator((np.asarray(vs, float), np.asarray(us, float)), field, bounds_error=False, fill_value=None)
    return f(np.stack([np.clip(V, vs[0], vs[-1]), np.clip(U, us[0], us[-1])], -1))
