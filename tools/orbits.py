"""Numerical regression test for the ray equation in shaders/flight.glsl.
Float32 emulation of the shader versus the exact critical impact parameter,
the conserved radial integral, and a double precision, short-step RK4 solve.
No external simulation data.
"""
import numpy as np

def integrate(impact,observer,kind=np.float32,ref=False):
    b = impact.astype(kind)
    u = np.full_like(b,1/observer)
    v = np.sqrt(1-b*b*u*u*(1-2*u))/b
    phi = np.zeros_like(u)
    status = np.zeros_like(u, dtype=np.int8)
    peak = 0.
    max_iters = 4200 if ref else 512
    force = lambda p: p*(3*p-1)
    for it in range(max_iters):
        active = (status == 0)
        if not active.any():
            break
        x = np.clip((np.abs(.33333-u)-.008)/.212,0,1)
        full = (.0038 if ref else .038+.043*x*x*(3-2*x))*np.minimum(1,b)*active
        h = full/2
        a = force(u)
        k = force(u+h*v)
        m = force(u+h*(v+h*a))
        n = force(u+full*(v+h*k))
        nxt = u + full*(v+h*(a+k+m)/3)
        v += full*(a+2*k+2*m+n)/6
        phi += full*np.where(nxt<0,u/np.maximum(u-nxt,1e-14),1.)
        u = nxt
        status[u>=.5] = -1
        status[u<0] = 1
        residual = np.abs((v*v+u*u*(1-2*u))*b*b-1)
        peak = max(peak, np.max(residual))
    assert np.isfinite(phi).all() and np.isfinite(peak)
    assert np.all(status!=0), 'unterminated ray'
    return phi,status,peak,it

def check():
    bc = np.sqrt(27)
    for observer in [42., 100., 2525.]:
        b = np.r_[np.geomspace(.00001,observer*.96,1200),
                  bc*(1-np.geomspace(1e-5,.12,300)),
                  bc*(1+np.geomspace(1e-5,.12,300))]
        phi,status,energy,count=integrate(b,observer)
        ref,types,_,_=integrate(b,observer,np.float64,True)
        assert np.all(status==np.sign(b-bc)) and np.all(types==status)
        normal=(b>bc*1.001)
        err=np.abs(phi[normal]-ref[normal])
        print(f'r={observer:g}M | {len(b)} rays | max iterations {count} | peak relative energy error {energy:.3g} | max angular error for b > 1.001 bc = {np.max(err):.6g} rad')
        assert energy<.0001 and np.max(err)<.001
if __name__=='__main__':
    check()
