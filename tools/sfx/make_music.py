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

# ---------------- MENÜ: sakin, yormayan denizci havası (6/8, 66 BPM, re dorian)
# yumuşak pad + gitar arpeji (Karplus-Strong) + ara sıra flüt + dalga ve martı uzaktan
def ks(f, dur, damp=0.996):
    n=int(dur*SR); N=max(2,int(SR/f)); buf=rng.uniform(-1,1,N); out=np.zeros(n)
    for i in range(n):
        out[i]=buf[i%N]; buf[i%N]=damp*0.5*(buf[i%N]+buf[(i+1)%N])
    return lp(out, 2600)
def pad(notes, dur):
    n=int(dur*SR); x=sum(osc(midi(m),n,"sin")+0.35*osc(midi(m)*1.004,n,"tri") for m in notes)/len(notes)
    return lp(x,1100)*adsr(n,0.6,0.3,0.85,0.8)
def flute(m, dur):
    n=int(dur*SR); t=np.arange(n)/SR
    x=osc(midi(m),n,"sin",0.006)+0.15*osc(midi(m)*2,n,"sin")+0.04*lp(rng.standard_normal(n),3000)
    return x*adsr(n,0.08,0.1,0.8,0.25)
CALM=[(50,[50,57,62,65]),(46,[46,53,58,62]),(53,[53,57,60,65]),(48,[48,55,60,64])]
bpm=66; beat=60/bpm; bar=2*beat; bars=24
buf=np.zeros(int(SR*bar*bars)+SR*3)
mel=[69,72,74,72,69,67, 65,67,69,67,65,62, 65,64,62,64,65,67, 69,67,65,64,62,62]
for b in range(bars):
    root, ch = CALM[b % 4]
    t0=b*bar; e=beat/3
    place(buf, pad(ch, bar*1.05)*0.5, t0)
    place(buf, bass(root-12, bar*0.95)*0.35, t0)
    arp=[ch[0], ch[1], ch[2], ch[3], ch[2], ch[1]]
    for k,m in enumerate(arp):
        place(buf, ks(midi(m+12), 1.2)*0.32, t0+k*e)
    if 8 <= b < 20:
        seg=mel[(b%4)*6:(b%4)*6+6]
        for k,m in enumerate(seg):
            if k % 2 == 0 or b % 2 == 1:
                place(buf, flute(m+12, e*1.9)*0.16, t0+k*e)
# deniz: yavaş dalgalanan uğultu
n=len(buf); tt=np.arange(n)/SR
waves=lp(rng.standard_normal(n),600)*(0.5+0.5*np.sin(2*np.pi*tt/7.5))**2
buf+=waves*0.05
L=int(SR*bar*bars)
# döngü dikişi: kuyruk başa bindirilir
tail=buf[L:L+SR*3].copy(); buf=buf[:L]; buf[:len(tail)]+=tail*np.linspace(1,0,len(tail))
render(buf, "menu")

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
