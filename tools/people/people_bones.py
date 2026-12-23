"""Bone numbers and the resting skeleton, the same as scripts/art/human_rig.gd."""
import numpy as np

HIPS, SPINE, CHEST, NECK, HEAD = range(5)
COLLAR, ARM, FORE, HAND, KNUCKLE, TIP = {-1: 5, 1: 11}, {-1: 6, 1: 12}, {-1: 7, 1: 13}, {-1: 8, 1: 14}, {-1: 9, 1: 15}, {-1: 10, 1: 16}
THIGH, SHIN, FOOT, TOE = {-1: 17, 1: 21}, {-1: 18, 1: 22}, {-1: 19, 1: 23}, {-1: 20, 1: 24}
EYES, GAZE, BROWS, MOUTH, BUN, LOCKS, SIDE, SPOOL = range(25, 33)
SLOPE = 0.66
DIMS = dict(hip_y=0.85, hip_x=0.082, spine=0.11, chest=0.15, neck=0.196, head=0.054, shoulder_x=0.134, shoulder_y=0.128, upper=0.235, fore=0.205, thigh=0.375, shin=0.385, toe=0.115)


def rest(**over):
    """Where every bone rests, in game metres."""
    d = dict(DIMS, **over)
    r = {HIPS: np.array([0, d['hip_y'], 0.0])}
    r[SPINE] = r[HIPS] + [0, d['spine'], 0]
    r[CHEST] = r[SPINE] + [0, d['chest'], 0]
    r[NECK] = r[CHEST] + [0, d['neck'], 0.012]
    r[HEAD] = r[NECK] + [0, d['head'], -0.008]
    for s in (-1, 1):
        f = np.array([np.sin(SLOPE) * s, -np.cos(SLOPE), 0])
        r[COLLAR[s]] = r[CHEST] + [0.03 * s, d['shoulder_y'] + 0.01, 0.012]
        r[ARM[s]] = r[CHEST] + [d['shoulder_x'] * s, d['shoulder_y'], 0.012]
        r[FORE[s]] = r[ARM[s]] + f * d['upper']
        r[HAND[s]] = r[FORE[s]] + f * d['fore']
        r[KNUCKLE[s]] = r[HAND[s]] + f * 0.082
        r[TIP[s]] = r[KNUCKLE[s]] + f * 0.036
        r[THIGH[s]] = r[HIPS] + [d['hip_x'] * s, -0.02, 0]
        r[SHIN[s]] = r[THIGH[s]] + [0, -d['thigh'], 0]
        r[FOOT[s]] = r[SHIN[s]] + [0, -d['shin'], 0]
        r[TOE[s]] = np.array([r[THIGH[s]][0], 0.022, -d['toe']])
    h = r[HEAD]
    r[EYES] = h + [0, 0.125, 0]
    r[GAZE] = r[EYES]
    r[BROWS] = h + [0, 0.155, 0]
    r[MOUTH] = h + [0, 0.050, -0.085]
    r[BUN] = h + [0, 0.245, 0.055]
    r[LOCKS] = h + [0, 0.20, 0]
    r[SIDE] = r[HIPS] + [-0.15, 0.08, 0.02]
    r[SPOOL] = r[CHEST] + [0, 0.035, 0.158]
    return r
