
import numpy as np, wave, sys

def read_wav(p):
    w = wave.open(p)
    sr = w.getframerate(); n = w.getnframes(); ch = w.getnchannels()
    x = np.frombuffer(w.readframes(n), dtype=np.int16).astype(np.float64)/32768
    if ch > 1: x = x.reshape(-1, ch).mean(1)
    return x, sr

def yin(frame, sr, fmin=65, fmax=500, thr=0.15):
    W = len(frame)
    tau_max = min(int(sr/fmin), W//2)
    tau_min = max(2, int(sr/fmax))
    # difference function via autocorrelation (FFT)
    n = 1 << int(np.ceil(np.log2(2*W)))
    F = np.fft.rfft(frame, n)
    acf = np.fft.irfft(F*np.conj(F))[:tau_max+1]
    cs = np.concatenate([[0], np.cumsum(frame**2)])
    d = np.zeros(tau_max+1)
    for t in range(1, tau_max+1):
        e1 = cs[W-t] - cs[0]
        e2 = cs[W] - cs[t]
        d[t] = e1 + e2 - 2*acf[t]
    cmnd = np.ones(tau_max+1)
    run = 0
    for t in range(1, tau_max+1):
        run += d[t]
        cmnd[t] = d[t]*t/run if run > 0 else 1
    tau = -1
    for t in range(tau_min, tau_max):
        if cmnd[t] < thr:
            while t+1 < tau_max and cmnd[t+1] < cmnd[t]: t += 1
            tau = t; break
    if tau < 0:
        tau = tau_min + int(np.argmin(cmnd[tau_min:tau_max]))
        if cmnd[tau] > 0.45: return 0, cmnd[tau]
    # parabolic interpolation
    if 1 <= tau < tau_max:
        a, b, c = cmnd[tau-1], cmnd[tau], cmnd[tau+1]
        den = a - 2*b + c
        if den != 0: tau = tau + 0.5*(a-c)/den
    return sr/tau, cmnd[min(int(round(tau)), tau_max)]

def track(x, sr, hop_ms=10, win_ms=40):
    hop = int(sr*hop_ms/1000); win = int(sr*win_ms/1000)
    out = []; rms = []
    for s in range(0, len(x)-win, hop):
        fr = x[s:s+win]
        r = np.sqrt(np.mean(fr**2)); rms.append(r)
        f, c = yin(fr - fr.mean(), sr)
        out.append(f)
    return np.array(out), np.array(rms)

if __name__ == "__main__":
    for p in sys.argv[1:]:
        x, sr = read_wav(p)
        f, r = track(x, sr)
        thr = r.max()*0.08
        v = (f > 0) & (r > thr)
        st = 12*np.log2(f[v]/np.median(f[v]))
        print(p, "voiced", v.sum(), "median Hz", round(np.median(f[v]),1))
        # print every 3rd frame as semitones
        print(" ".join(f"{s:+.1f}" if ok else "." for s, ok in zip(12*np.log2(np.where(f>0,f,1)/np.median(f[v])), v))[::1][:3000])
