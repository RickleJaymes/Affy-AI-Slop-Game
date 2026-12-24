"""Part of tools/squeeze.py: makes the texture sheets of the painted people easier to compress, without changing their format or size.
Blocks (4 x 4 texels) that no triangle uses become empty. In the relief sheets, a block is replaced by one from shortly before it when the
difference is small for how lively the place is, so that the zip can say "same again"."""
import numpy as np
from numba import njit
from scipy.ndimage import binary_dilation

WORTH = .075                     # how much difference a saved bit may cost
CALM = 20.                       # variance below which a block counts as smooth, where nothing may show
WINDOW = 2000                    # blocks; Deflate looks back 32 KB


@njit(cache=True)
def raster(uv,t,size,m):
    for i in range(len(t)):
        a,b,c=uv[t[i,0]]*size,uv[t[i,1]]*size,uv[t[i,2]]*size
        det=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(det)<1e-9: continue
        for y in range(max(int(min(a[1],b[1],c[1])-1),0),min(int(max(a[1],b[1],c[1])+2),size)):
            for x in range(max(int(min(a[0],b[0],c[0])-1),0),min(int(max(a[0],b[0],c[0])+2),size)):
                px,py=x+.5-a[0],y+.5-a[1]
                u=(px*(c[1]-a[1])-(c[0]-a[0])*py)/det; w=((b[0]-a[0])*py-px*(b[1]-a[1]))/det
                if min(u,w,1-u-w)*abs(det)**.5>-.7: m[y,x]=True


@njit(cache=True)
def dec(b,o,pal,ix):
    a=int(b[o]);c=int(b[o+1])
    pal[0]=a;pal[1]=c
    if a>c:
        for i in range(1,7): pal[i+1]=((7-i)*a+i*c)/7
    else:
        for i in range(1,5): pal[i+1]=((5-i)*a+i*c)/5
        pal[6]=0;pal[7]=255
    bits=0
    for i in range(6): bits|=int(b[o+2+i])<<(8*i)
    for k in range(16): ix[k]=(bits>>(3*k))&7
@njit(cache=True,fastmath=True)
def pack(b,lam,soft,window):
    """b: blocks*16 bytes of BC5, changed in place"""
    n=len(b)//16
    Y=np.zeros((2,n,16),np.float32); YY=np.zeros((2,n),np.float32)
    T=np.zeros((2,n,16),np.float32); TT=np.zeros((2,n),np.float32); T1=np.zeros((2,n),np.float32); ok=np.zeros((2,n),np.bool_)
    W=np.array([0.,1.,1/7,2/7,3/7,4/7,5/7,6/7],np.float32)
    pal=np.zeros(8); ix=np.zeros(8*2,np.int64); x=np.zeros((2,16),np.float32); full=np.zeros((2,window),np.float32)
    for i in range(n):
        lo=max(0,i-window); w=np.zeros(2,np.float32)
        same=i>0
        if same:
            for q in range(16):
                if b[i*16+q]!=b[i*16-16+q]: same=False;break
        if same:
            for c in range(2):
                Y[c,i]=Y[c,i-1];YY[c,i]=YY[c,i-1];T[c,i]=T[c,i-1];TT[c,i]=TT[c,i-1];T1[c,i]=T1[c,i-1];ok[c,i]=ok[c,i-1]
            continue
        # how lively the block is: the same mistake shows more on a smooth one
        var=0.
        for c in range(2):
            dec(b,i*16+8*c,pal,ix); s=0.;s2=0.
            for k in range(16): v=pal[ix[k]];x[c,k]=v;s+=v;s2+=v*v
            var=max(var,(s2-s*s/16)/16)
        weight=1./(soft+var)
        cost=np.zeros(2); how=np.zeros(2,np.int64); who=np.zeros(2,np.int64)
        for c in range(2):
            xc=x[c]; X=np.float32(0);XX=np.float32(0)
            for k in range(16): X+=xc[k];XX+=xc[k]*xc[k]
            best=64*lam;h=0;wj=0
            for j in range(lo,i):
                d=np.float32(0);yj=Y[c,j]
                for k in range(16): d+=(xc[k]-yj[k])*(xc[k]-yj[k])
                full[c,j-lo]=d
                J=d*weight+24*lam
                if J<best: best=J;h=1;wj=j
            for j in range(lo,i):
                if not ok[c,j]: continue
                xt=np.float32(0);tj=T[c,j]
                for k in range(16): xt+=xc[k]*tj[k]
                # least squares: x = p + r t
                det=16*TT[c,j]-T1[c,j]*T1[c,j]
                if det<1e-3: continue
                r=(16*xt-X*T1[c,j])/det; p=(X-r*T1[c,j])/16
                d=XX-p*X-r*xt+1.
                J=d*weight+42*lam
                if J<best and r<-.6 and p<=255 and p+r>=0: best=J;h=2;wj=j
            cost[c]=best;how[c]=h;who[c]=wj
        jb=-1;J=cost[0]+cost[1]
        for j in range(lo,i):
            v=(full[0,j-lo]+full[1,j-lo])*weight+26*lam
            if v<J: J=v;jb=j
        for c in range(2):
            o=i*16+8*c
            if jb>=0:
                for q in range(8): b[o+q]=b[jb*16+8*c+q]
            elif how[c]==1:
                for q in range(8): b[o+q]=b[who[c]*16+8*c+q]
            elif how[c]==2:
                j=who[c];xt=0.;X=0.
                for k in range(16): xt+=x[c,k]*T[c,j,k];X+=x[c,k]
                det=16*TT[c,j]-T1[c,j]*T1[c,j]; r=(16*xt-X*T1[c,j])/det; p=(X-r*T1[c,j])/16
                b[o]=int(p+.5); b[o+1]=min(int(p+r+.5),int(b[o])-1)
                for q in range(2,8): b[o+q]=b[j*16+8*c+q]
            dec(b,o,pal,ix); a=0.;t1=0.;tt=0.
            for k in range(16):
                v=pal[ix[k]];Y[c,i,k]=v;t=W[ix[k]];T[c,i,k]=t;t1+=t;tt+=t*t
            T1[c,i]=t1;TT[c,i]=tt;ok[c,i]=b[o]>b[o+1]


@njit(cache=True)
def colours(b, o, out):
    """The 16 texels of a DXT1 block."""
    c0, c1 = int(b[o]) | int(b[o + 1]) << 8, int(b[o + 2]) | int(b[o + 3]) << 8
    p = np.zeros((4, 3))
    for i, c in enumerate((c0, c1)):
        p[i, 0], p[i, 1], p[i, 2] = (c >> 11) * 255 / 31, (c >> 5 & 63) * 255 / 63, (c & 31) * 255 / 31
    for k in range(3):
        if c0 > c1:
            p[2, k], p[3, k] = (2 * p[0, k] + p[1, k]) / 3, (p[0, k] + 2 * p[1, k]) / 3
        else:
            p[2, k] = (p[0, k] + p[1, k]) / 2
    bits = int(b[o + 4]) | int(b[o + 5]) << 8 | int(b[o + 6]) << 16 | int(b[o + 7]) << 24
    for q in range(16):
        for k in range(3):
            out[q * 3 + k] = p[bits >> (2 * q) & 3, k]


@njit(cache=True, fastmath=True)
def pack_colours(b, lam, soft, window):
    """Like pack(), for DXT1: a block from before, or its pattern or its two colours."""
    n = len(b) // 8
    Y = np.zeros((n, 48), np.float32)
    x, y, t = np.zeros(48, np.float32), np.zeros(48, np.float32), np.zeros(8, np.uint8)
    for i in range(n):
        o = i * 8
        colours(b, o, x)
        var = 0.
        for k in range(3):
            s = s2 = 0.
            for q in range(16):
                s += x[q * 3 + k]
                s2 += x[q * 3 + k] ** 2
            var = max(var, (s2 - s * s / 16) / 16)
        weight, best, how, who = 1 / (soft + var), 64 * lam, 0, 0
        for j in range(max(0, i - window), i):
            d = np.float32(0)
            yj = Y[j]
            for q in range(48):
                d += (x[q] - yj[q]) * (x[q] - yj[q])
            if d * weight + 24 * lam < best:
                best, how, who = d * weight + 24 * lam, 1, j
        if how == 0 or best > 30 * lam:
            for j in range(max(0, i - 600), i):
                for part in (0, 4):              # the other half stays its own
                    for q in range(8):
                        t[q] = b[j * 8 + q] if (q < 4) == (part == 0) else b[o + q]
                    if (int(t[0]) | int(t[1]) << 8) <= (int(t[2]) | int(t[3]) << 8):
                        continue
                    colours(t, 0, y)
                    d = np.float32(0)
                    for q in range(48):
                        d += (x[q] - y[q]) * (x[q] - y[q])
                    if d * weight + 54 * lam < best:
                        best, how, who = d * weight + 54 * lam, 2 + part, j
        for q in range(8):
            if how == 1 or (how == 2 and q < 4) or (how == 6 and q >= 4):
                b[o + q] = b[who * 8 + q]
        colours(b, o, Y[i])


def squeeze(ctex, size, relief, triangles):
    """ctex: the file with DXT1 or RGTC_RG data; triangles: written by tools/squeeze_models.gd, None = all of it is used. Returns the new file."""
    used = np.ones((size, size), bool)
    if triangles:
        used[:] = False
        points, corners = np.frombuffer(triangles[:8], np.uint32)
        uv = np.frombuffer(triangles, np.float32, points * 2, 8).reshape(-1, 2).astype(np.float64)
        tris = np.frombuffer(triangles, np.int32, corners, 8 + points * 8).reshape(-1, 3)
        raster(uv, tris, size, used)
        used = binary_dilation(used, np.ones((3, 3), bool))
    bytes_per_block = 16 if relief else 8
    levels = [max(1, (size >> i) // 4) for i in range(int(np.log2(size)) + 1)]
    start = len(ctex) - sum(n * n for n in levels) * bytes_per_block
    data = np.frombuffer(ctex, np.uint8)[start:].copy()
    at = 0
    for n in levels:
        blocks = data[at:at + n * n * bytes_per_block]
        rows = blocks.reshape(-1, bytes_per_block)
        keep = used.reshape(n, size // n, n, size // n).any((1, 3)).ravel()
        if relief:
            rows[~keep] = (128, 128, 0, 0, 0, 0, 0, 0) * 2
            changed = blocks.copy()
            pack(changed, WORTH, CALM, WINDOW)
            blocks[:] = changed
        elif keep.any():
            c = rows[keep][:, 0].astype(int) | rows[keep][:, 1].astype(int) << 8
            mean = int((c >> 11).mean()) << 11 | int((c >> 5 & 63).mean()) << 5 | int((c & 31).mean())
            rows[~keep] = (mean & 255, mean >> 8, mean & 255, mean >> 8, 0, 0, 0, 0)
            changed = blocks.copy()
            pack_colours(changed, WORTH, CALM, WINDOW)
            blocks[:] = changed
        at += len(blocks)
    return ctex[:start] + data.tobytes()
