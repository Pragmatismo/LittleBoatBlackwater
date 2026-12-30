"""Offline, linear shallow-water response on the shipped upper Blackwater bed.
Run with OPENBLAS_NUM_THREADS=1. See README for conventions and limitations.
"""
from pathlib import Path
import gzip
import numpy as np
from scipy import ndimage as nd, sparse
from scipy.sparse.linalg import spsolve

ROOT = Path(__file__).resolve().parents[2] / 'game/upper'
N, M, DX = 500, 750, 16
OMEGA = 2*np.pi/(12.4206*3600)
LEVELS = np.arange(-26,27,4)/10
# Linearised quadratic bed stress using one characteristic velocity.
DRAG = .003*.55

def bed():
    def strips(prefix,count,width):
        b = b''.join(gzip.decompress((ROOT/f'{prefix}{i}.bin').read_bytes()) for i in range(count))
        return np.frombuffer(b,'<f4').reshape(-1,width).copy()
    grid = strips('bed',5,M*4)
    grid[360:681,360:921] = strips('maldon',6,2241)[::4,::4]
    return grid

def block_sum(a):
    return a.reshape(N,4,M,4).sum(axis=(1,3),dtype=float)

def solve(grid,z):
    # Only four-neighbour wet paths to the seaward boundary admit tidal flow.
    wet = grid < z-.05
    seed = np.zeros_like(wet)
    seed[:, -1] = wet[:, -1]
    wet = nd.binary_propagation(seed,mask=wet)
    depth = np.where(wet,z-grid,0.)
    area = block_sum(wet)*16
    h = block_sum(depth)/16
    ocean = np.zeros_like(h,bool)
    ocean[:,-1] = seed[:,-1].reshape(N,4).any(axis=1)
    # Face cross-section using the shallower of each pair of 4 m samples.
    east = np.minimum(depth[:,3:-1:4],depth[:,4::4]).reshape(N,4,M-1).mean(axis=1,dtype=float)
    south = np.minimum(depth[3:-1:4],depth[4::4]).reshape(N-1,M,4).mean(axis=2,dtype=float)
    idx = np.arange(h.size).reshape(h.shape)
    row,col = [],[]
    def faces(a,b,opening):
        x,y = a[opening>0],b[opening>0]
        d = np.minimum(opening[opening>0],(h.flat[x]+h.flat[y])*.5)
        row.append(x)
        col.append(y)
        return d
    ds = [faces(idx[:,:-1],idx[:,1:],east),faces(idx[:-1],idx[1:],south)]
    x,y = np.concatenate(row),np.concatenate(col)
    d = np.concatenate(ds)
    # Re{eta exp(i omega t)}. Volume flux between square cells is
    # g * d * (eta_left - eta_right) / (r + i omega).
    admittance = 9.81*d/(DRAG/np.maximum(d,.04)+1j*OMEGA)
    edges = sparse.csr_matrix((admittance,(x,y)),shape=(h.size,h.size))
    edges = edges+edges.T
    lap = sparse.diags(np.asarray(edges.sum(axis=1)).ravel()+1j*OMEGA*area.ravel())-edges
    unknown = ((area>0)&~ocean).ravel()
    eta = ocean.astype(complex).ravel()
    eta[unknown] = spsolve(lap[unknown][:,unknown],-(lap@eta)[unknown],permc_spec='MMD_AT_PLUS_A')
    # Reference elevation in the main channel south of Osea.
    ref = eta[idx[3600//DX,7600//DX]]
    assert abs(ref)>.5
    eta /= ref
    residual = np.max(abs((lap@eta)[unknown]))
    assert residual < 1e-6
    flux = admittance*(eta[x]-eta[y])
    uv = np.zeros((h.size,2),complex)
    for dim,q in enumerate(np.split(flux,[len(ds[0])])):
        # Average opposing face transports, including zero at solid walls.
        uv[row[dim],dim] += q
        uv[col[dim],dim] += q
    uv /= (2*DX*np.maximum(h.ravel(),.12))[:,None]
    uv = uv.reshape(N,M,2)
    print(f'{z:+.1f} m, {area.sum()/1e6:.2f} km², max balance error {residual:.2g} m³/s, peak per metre {np.max(abs(uv)):.3f}')
    return uv,wet,eta.reshape(h.shape)

def write(name,buf):
    dest=ROOT/(name+'.bin')
    dest.write_bytes(gzip.compress(buf,compresslevel=6,mtime=0))
    print(name,dest.stat().st_size)

def sill_heights(grid):
    # Threshold for a 4 m parcel to exchange water with the sea. Finer
    # sampling here prevents a neighbouring channel driving an isolated pool.
    sill=np.full(grid.shape,255,'u1')
    seed=np.zeros_like(grid,bool)
    for i in range(105):
        level=(i-52)*.05
        wet=grid < level-.05
        seed[:,-1]=wet[:,-1]
        seed=nd.binary_propagation(seed,mask=wet)
        sill[(sill==255)&seed]=i
    write('spill',sill.tobytes())

def main():
    grid=bed()
    sill_heights(grid)
    for i,z in enumerate(LEVELS):
        v,_,_=solve(grid,z)
        # Signed bytes, little-endian RGBA with zero at byte 128.
        packed=np.concatenate((v.real*512,v.imag*192),axis=-1)
        write('stream%02d'%i,np.clip(np.rint(packed)+128,1,255).astype('u1').tobytes())


if __name__=='__main__':main()
