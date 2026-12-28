"""Edge collapse that keeps UV seams, hems and skin weights.

Vertices only move onto a neighbour, so every attribute stays original.
Collapses run in passes: cheapest first, one per neighbourhood.
"""
import numba as nb
import numpy as np


@nb.njit(cache=True)
def _pass(P, W, T, Q, lock, goal, limit):
    # P position of a point, W point index of each wedge, T wedge triangles
    n = len(P)
    m = len(T)
    count = np.zeros(n+1, np.int64)
    for t in range(m):
        for j in range(3):
            count[W[T[t, j]]+1] += 1
    start = np.cumsum(count)
    fill = start.copy()
    tri = np.empty(3*m, np.int64)
    for t in range(m):
        for j in range(3):
            p = W[T[t, j]]
            tri[fill[p]] = t
            fill[p] += 1
    cost = np.empty(6*m)
    src = np.empty(6*m, np.int64)
    dst = np.empty(6*m, np.int64)
    k = 0
    for t in range(m):
        for j in range(3):
            a = W[T[t, j]]
            b = W[T[t, (j+1) % 3]]
            for u, v in ((a, b), (b, a)):
                if lock[u] or u == v:
                    continue
                x, y, z = P[v]
                q = Q[u]+Q[v]
                e = (q[0]*x*x+2*q[1]*x*y+2*q[2]*x*z+2*q[3]*x+q[4]*y*y+2*q[5]*y*z+2*q[6]*y+q[7]*z*z+2*q[8]*z+q[9])
                d = (P[u, 0]-x)**2+(P[u, 1]-y)**2+(P[u, 2]-z)**2
                cost[k] = abs(e)+1.e-7*d
                src[k] = u
                dst[k] = v
                k += 1
    order = np.argsort(cost[:k])
    touched = np.zeros(n, np.bool_)
    left = m
    done = 0
    dead = np.zeros(m, np.bool_)
    budget = max(40, int((m-goal)*.35))
    wu = np.empty(64, np.int64)
    wv = np.empty(64, np.int64)
    for o in order:
        if left <= goal or done >= budget or cost[o] > limit:
            break
        u, v = src[o], dst[o]
        if touched[u] or touched[v]:
            continue
        # Wedges of u must each have a partner on v inside a shared triangle.
        c = 0
        shared = 0
        good = True
        for i in range(start[u], start[u+1]):
            t = tri[i]
            a = b = -1
            for j in range(3):
                if W[T[t, j]] == u:
                    a = T[t, j]
                elif W[T[t, j]] == v:
                    b = T[t, j]
            if b >= 0:
                shared += 1
                found = False
                for r in range(c):
                    if wu[r] == a:
                        found = True
                        if wv[r] != b:
                            good = False
                if not found and c < 64:
                    wu[c] = a
                    wv[c] = b
                    c += 1
        if not good or shared == 0 or shared > 2:
            continue
        for i in range(start[u], start[u+1]):
            t = tri[i]
            w = -1
            has = False
            for j in range(3):
                if W[T[t, j]] == u:
                    w = T[t, j]
                if W[T[t, j]] == v:
                    has = True
            ok = False
            for r in range(c):
                if wu[r] == w:
                    ok = True
            if not ok:
                good = False
                break
            if has:
                continue
            a, b, d = P[W[T[t, 0]]], P[W[T[t, 1]]], P[W[T[t, 2]]]
            n0 = np.cross(b-a, d-a)
            a1 = P[v] if W[T[t, 0]] == u else a
            b1 = P[v] if W[T[t, 1]] == u else b
            d1 = P[v] if W[T[t, 2]] == u else d
            n1 = np.cross(b1-a1, d1-a1)
            l0 = np.sqrt((n0*n0).sum())
            l1 = np.sqrt((n1*n1).sum())
            if l1 < 1.e-12 or (n0*n1).sum() < .35*l0*l1:
                good = False
                break
        if not good:
            continue
        # Link condition: only the two wings may be common neighbours.
        common = 0
        for i in range(start[u], start[u+1]):
            for j in range(3):
                p = W[T[tri[i], j]]
                if p == u or p == v or touched[p] and False:
                    continue
                hit = False
                for g in range(start[v], start[v+1]):
                    for h in range(3):
                        if W[T[tri[g], h]] == p:
                            hit = True
                if hit:
                    common += 1
        if common > 2*shared:
            continue
        for i in range(start[u], start[u+1]):
            t = tri[i]
            has = False
            for j in range(3):
                touched[W[T[t, j]]] = True
                if W[T[t, j]] == v:
                    has = True
            if has:
                if not dead[t]:
                    dead[t] = True
                    left -= 1
                continue
            for j in range(3):
                for r in range(c):
                    if T[t, j] == wu[r]:
                        T[t, j] = wv[r]
                        break
        touched[v] = True
        Q[v] += Q[u]
        done += 1
    return T[~dead], done


def quadrics(P, W, T, importance):
    a, b, c = (P[W[T[:, j]]] for j in range(3))
    n = np.cross(b-a, c-a)
    l = np.linalg.norm(n, axis=1)
    n = n/np.maximum(l, 1.e-14)[:, None]
    Q = np.zeros((len(P), 10))

    def plane(n, p, w):
        d = -(n*p).sum(1)
        x, y, z = n.T
        return np.stack([x*x, x*y, x*z, x*d, y*y, y*z, y*d, z*z, z*d, d*d], 1)*w[:, None]
    q = plane(n, a, l*.5)
    for j in range(3):
        np.add.at(Q, W[T[:, j]], q)
    # Edges with one triangle, and wedge seams, get upright guard planes.
    e = np.vstack([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    f = np.tile(np.arange(len(T)), 3)
    key = np.sort(e, 1)
    _, inv, cnt = np.unique(key, axis=0, return_inverse=True, return_counts=True)
    rim = cnt[inv.ravel()] == 1
    ea, eb = P[W[e[rim, 0]]], P[W[e[rim, 1]]]
    side = np.cross(eb-ea, n[f[rim]])
    ln = np.linalg.norm(side, axis=1)
    side /= np.maximum(ln, 1.e-14)[:, None]
    q = plane(side, ea, ln*ln*4.)
    for j in range(2):
        np.add.at(Q, W[e[rim, j]], q)
    return Q*importance[:, None]


def simplify(points, wedge, tris, goal, importance=None, limit=1.e9, lock=None):
    """points: positions, wedge: point of each vertex, tris: vertex indices."""
    T = np.array(tris, np.int64)
    P = np.ascontiguousarray(points, np.float64)
    W = np.ascontiguousarray(wedge, np.int64)
    w = np.ones(len(P)) if importance is None else importance
    Q = quadrics(P, W, T, w)
    lock = np.zeros(len(P), bool) if lock is None else lock
    for _ in range(400):
        if len(T) <= goal:
            break
        T, done = _pass(P, W, T, Q, lock, goal, limit)
        a, b, c = W[T[:, 0]], W[T[:, 1]], W[T[:, 2]]
        T = T[(a != b) & (b != c) & (a != c)]
        if not done:
            break
    return T


@nb.njit(cache=True, parallel=True)
def occlusion(V, N, A, B, C, rays, reach):
    """Share of the sky that each vertex sees past the body itself."""
    out = np.empty(len(V))
    for i in nb.prange(len(V)):
        n = N[i]
        t1 = np.array([0., 1., 0.]) if abs(n[1]) < .9 else np.array([1., 0., 0.])
        u = np.cross(t1, n)
        u /= np.sqrt((u*u).sum())+1.e-12
        w = np.cross(n, u)
        o = V[i]+n*.006
        hit = 0.
        for r in range(len(rays)):
            d = u*rays[r, 0]+w*rays[r, 1]+n*rays[r, 2]
            best = reach
            for k in range(len(A)):
                x = A[k, 0]-o[0]
                y = A[k, 1]-o[1]
                z = A[k, 2]-o[2]
                along = x*d[0]+y*d[1]+z*d[2]
                if along < -.12 or along > reach+.12 or x*x+y*y+z*z-along*along > .0144:
                    continue
                e1x, e1y, e1z = B[k, 0]-A[k, 0], B[k, 1]-A[k, 1], B[k, 2]-A[k, 2]
                e2x, e2y, e2z = C[k, 0]-A[k, 0], C[k, 1]-A[k, 1], C[k, 2]-A[k, 2]
                px, py, pz = d[1]*e2z-d[2]*e2y, d[2]*e2x-d[0]*e2z, d[0]*e2y-d[1]*e2x
                det = e1x*px+e1y*py+e1z*pz
                if abs(det) < 1.e-14:
                    continue
                f = 1./det
                a = -(x*px+y*py+z*pz)*f
                if a < 0. or a > 1.:
                    continue
                qx, qy, qz = -(y*e1z-z*e1y), -(z*e1x-x*e1z), -(x*e1y-y*e1x)
                b = (d[0]*qx+d[1]*qy+d[2]*qz)*f
                if b < 0. or a+b > 1.:
                    continue
                t = (e2x*qx+e2y*qy+e2z*qz)*f
                if .002 < t < best:
                    best = t
            hit += 1.-best/reach
        out[i] = 1.-hit/len(rays)
    return out
