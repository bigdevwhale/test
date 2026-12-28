"""Engelsa: the houses stand in tools/photo_avenues.py, here is only what pan:av_s1190
(25 May 2025) adds. Two lindens cover the white portico of no. 5 from the bend."""
import numpy as np

LINDENS = [(-166.6,194.9,3.,1.),(-171.6,190.6,3.,.95)]


def trees(tr, height):
    rows = [(x,height(x,z)-.12,z,k,size,1.3+x) for x,z,k,size in LINDENS]
    return np.vstack((tr,np.array(rows))).astype("<f4")
