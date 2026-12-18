"""Tugboat Arena müzikleri: tamamen sentezle üretilir (telif yok). Döngüye uygun.
menu.ogg  : sakin denizci havası (6/8, re minör, akordeon + bas + hafif davul)
battle.ogg: hareketli arena teması (4/4, 132 BPM, re minör, sürükleyici bas + davul + melodi)
python3 tools/sfx/make_music.py"""
import numpy as np, os, subprocess, wave
from scipy.signal import butter, lfilter
SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/music")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(3)
def lp(x, f): b, a = butter(2, min(f/(SR/2), 0.99)); return lfilter(b, a, x)
def hp(x, f): b, a = butter(2, min(f/(SR/2), 0.99), 'high'); return lfilter(b, a, x)
def midi(n): return 440.0 * 2 ** ((n - 69) / 12)
def adsr(n, a, d, s, r):
    e = np.ones(n) * s; A = int(a*SR); D = int(d*SR); R = int(r*SR)
    A = min(A, n); e[:A] = np.linspace(0, 1, A, endpoint=False)
    D = min(D, n - A); e[A:A+D] = np.linspace(1, s, D, endpoint=False)
    if R > 0 and R < n: e[-R:] *= np.linspace(1, 0, R)
    return e
def osc(f, n, kind, vib=0.0):
    t = np.arange(n) / SR
    fm = f * (1 + vib * np.sin(2*np.pi*5.5*t))
    ph = 2*np.pi*np.cumsum(fm)/SR
    if kind == "saw": return 2*((ph/(2*np.pi)) % 1) - 1
    if kind == "sq": return np.sign(np.sin(ph))
    if kind == "pulse": return np.where((ph/(2*np.pi)) % 1 < 0.3, 1.0, -1.0)
    if kind == "tri": return 2/np.pi*np.arcsin(np.sin(ph))
    return np.sin(ph)
def place(buf, x, start):
    s = int(start*SR); e = min(len(buf), s+len(x)); buf[s:e] += x[:e-s]
def kick(): n=int(0.25*SR); t=np.arange(n)/SR; f=50+90*np.exp(-t*35); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*12)
def snare(): n=int(0.2*SR); t=np.arange(n)/SR; return (hp(rng.standard_normal(n),1500)*0.7+np.sin(2*np.pi*190*t)*0.5)*np.exp(-t*22)
def hat(o=False): n=int((0.12 if o else 0.04)*SR); t=np.arange(n)/SR; return hp(rng.standard_normal(n),7000)*np.exp(-t*(25 if o else 90))
def accordion(notes, dur):
    n=int(dur*SR); x=sum(osc(midi(m),n,"saw",0.004)+0.5*osc(midi(m)*1.003,n,"sq") for m in notes)/len(notes)
    return lp(x, 2200)*adsr(n,0.02,0.1,0.8,0.06)
def pluck(m, dur, kind="pulse", cut=3000):
    n=int(dur*SR); x=osc(midi(m),n,kind)*np.exp(-np.arange(n)/SR*4)
    return lp(x, cut)
def bass(m, dur):
    n=int(dur*SR); x=osc(midi(m),n,"saw")*0.7+osc(midi(m)/2,n,"sin")*0.6
    return lp(x, 500)*adsr(n,0.005,0.08,0.7,0.03)
def render(buf, name):
    buf = buf / (np.max(np.abs(buf)) + 1e-9) * 0.85
    # yumuşak sınırlayıcı
    buf = np.tanh(buf * 1.2) / np.tanh(1.2)
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((buf*32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",wav,"-c:a","libvorbis","-q:a","3",os.path.join(OUT,name+".ogg")], check=True)
    os.remove(wav)

# Akor dizisi (re minör): Dm C Bb A  |  Dm F C A
PROG = [(62,[50,57,62,65]),(60,[48,55,60,64]),(58,[46,53,58,62]),(57,[45,52,57,61]),
        (62,[50,57,62,65]),(65,[53,57,60,65]),(60,[48,55,60,64]),(57,[45,52,57,61])]

# ---------------- MENÜ: 6/8 denizci havası, 96 BPM (dotted quarter = 1 vuruş)
bpm=96; beat=60/bpm; bar=2*beat; bars=16
buf=np.zeros(int(SR*bar*bars)+SR)
mel_a=[74,76,77,76,74,72, 74,72,70,69,70,72, 70,69,67,69,70,72, 69,67,65,64,65,69]
for b in range(bars):
    root, ch = PROG[b % 8]
    t0=b*bar
    e=beat/3  # sekizlik
    # bas: oom (1) - pah (4)
    place(buf, bass(root-24, e*2)*0.9, t0); place(buf, bass(root-17, e*2)*0.7, t0+beat)
    # akordeon: 2,3 ve 5,6'da
    for k in (1,2,4,5): place(buf, accordion(ch, e*0.9)*0.35, t0+k*e)
    # hafif davul
    place(buf, kick()*0.5, t0); place(buf, snare()*0.25, t0+beat)
    for k in range(6): place(buf, hat()*0.12, t0+k*e)
    # melodi (ikinci 8 ölçüde)
    if b >= 8:
        seg = mel_a[(b%4)*6:(b%4)*6+6]
        for k,m in enumerate(seg): place(buf, pluck(m, e*1.1, "tri", 2500)*0.55, t0+k*e)
render(buf[:int(SR*bar*bars)], "menu")

# ---------------- MAÇ: 4/4, 132 BPM, sürükleyici
bpm=132; beat=60/bpm; bar=4*beat; bars=16
buf=np.zeros(int(SR*bar*bars)+SR)
hook=[74,74,77,74,72,70,69,72, 74,74,77,79,77,76,74,72]
for b in range(bars):
    root, ch = PROG[b % 8]
    t0=b*bar; s=beat/2
    # bas: sekizlikler, oktav sıçramalı
    for k in range(8):
        m = root-24 + (12 if k % 2 else 0)
        place(buf, bass(m, s*0.9)*0.8, t0+k*s)
    # davul
    for k in range(4): place(buf, kick()*0.9, t0+k*beat)
    place(buf, snare()*0.6, t0+beat); place(buf, snare()*0.6, t0+3*beat)
    for k in range(8): place(buf, hat(k%2==1)*0.18, t0+k*s)
    if b % 4 == 3: 
        for k in range(4): place(buf, snare()*0.35, t0+3*beat+k*s/2)
    # akor stab
    for k in (1,3,5,7): place(buf, accordion(ch, s*0.6)*0.22, t0+k*s)
    # melodi (4. ölçüden sonra)
    if b >= 4:
        seg = hook[(b%2)*8:(b%2)*8+8]
        for k,m in enumerate(seg): place(buf, pluck(m, s*1.2, "pulse", 3500)*0.42, t0+k*s)
render(buf[:int(SR*bar*bars)], "battle")
print("ok", os.listdir(OUT))
