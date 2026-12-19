"""Tugboat Arena ses efektleri: tamamen sentezle üretilir (telif yok).
python3 tools/sfx/make_sfx.py  ->  game/assets/sfx/*.wav (22.05 kHz, 16 bit, mono)"""
import numpy as np, wave, os
from scipy.signal import butter, lfilter
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/sfx")
rng = np.random.default_rng(7)
def t(d): return np.arange(int(SR*d))/SR
def env(n, a=0.005, r=0.2, shape=3.0):
    x = np.arange(n)/SR; e = np.minimum(1, x/max(a,1e-4)); return e*np.exp(-x/max(r,1e-4)*shape/3)
def lp(x, f, o=2): b,a = butter(o, min(f/(SR/2),0.99)); return lfilter(b,a,x)
def hp(x, f, o=2): b,a = butter(o, min(f/(SR/2),0.99), 'high'); return lfilter(b,a,x)
def bp(x, f1, f2, o=2): b,a = butter(o, [f1/(SR/2), min(f2/(SR/2),0.99)], 'band'); return lfilter(b,a,x)
def noise(d): return rng.standard_normal(int(SR*d))
def save(name, x, gain=0.9):
    x = np.asarray(x, float); m = np.max(np.abs(x)) or 1; x = x/m*gain
    fade = min(len(x), int(SR*0.004)); x[-fade:] *= np.linspace(1,0,fade)
    with wave.open(os.path.join(OUT, name+".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype(np.int16).tobytes())
def tone(f, d, kind="sine"):
    tt = t(d); ph = 2*np.pi*np.cumsum(np.broadcast_to(f, tt.shape))/SR
    if kind == "sine": return np.sin(ph)
    if kind == "tri": return 2/np.pi*np.arcsin(np.sin(ph))
    if kind == "saw": return 2*((ph/(2*np.pi)) % 1)-1
    if kind == "sq": return np.sign(np.sin(ph))*0.6

# UI: yumuşak, kibar sesler (sinüs, kısa ve yuvarlak zarf; tiz tık yok)
def soft(f, d, decay):
    n=int(SR*d); tt=np.arange(n)/SR
    e=np.minimum(1, tt/0.004)*np.exp(-tt/decay)
    return (np.sin(2*np.pi*f*tt)+0.18*np.sin(2*np.pi*f*2*tt))*e
save("click", lp(soft(740, 0.09, 0.025), 3000), 0.32)
x=soft(988, 0.16, 0.05); o=int(SR*0.045); y=soft(1319, 0.16, 0.06)[:len(x)-o]; x[o:o+len(y)] += y*0.8
save("select", lp(x, 3500), 0.3)
d=0.35; x=np.concatenate([tone(f,0.11,"tri")*env(int(SR*0.11),0.003,0.08) for f in (660,880,1320)]); save("play", x, 0.7)
# halat atma: hızlanan hışırtı
d=0.4; n=noise(d); f=np.linspace(400,2600,len(n)); x=np.zeros_like(n)
for i in range(0,len(n),256): x[i:i+256]=bp(n[i:i+256] if i==0 else n[i-256:i+256],f[i]*0.6,f[i]*1.4)[-len(n[i:i+256]):]
save("rope_throw", x*np.sin(np.linspace(0,np.pi,len(x)))**1.5, 0.55)
# halat tutundu: tok vuruş + gıcırtı
d=0.3; x=lp(noise(d),500)*env(int(SR*d),0.001,0.05)*2 + tone(np.linspace(180,120,int(SR*d)),d,"saw")*env(int(SR*d),0.01,0.15)*0.3
save("rope_hit", x, 0.8)
# halat koptu: sert çıt
d=0.35; x=hp(noise(d),1500)*env(int(SR*d),0.0005,0.04)*1.5 + tone(np.linspace(900,200,int(SR*d)),d,"saw")*env(int(SR*d),0.001,0.1)*0.5
save("rope_snap", x, 0.85)
# sarma: cırcır (tekrar çalınır)
d=0.25; x=np.zeros(int(SR*d))
for k in range(6):
    s=int(k*SR*0.04); seg=hp(noise(0.012),2500)*env(int(SR*0.012),0.0005,0.006); x[s:s+len(seg)]+=seg
save("reel", x, 0.5)
# çarpışma: metal gövde + tok darbe
d=0.7; tt=t(d); x=lp(noise(d),300)*env(len(tt),0.001,0.12)*2.5
for f,a in ((210,1),(347,0.7),(523,0.45),(811,0.3)): x+=a*np.sin(2*np.pi*f*tt)*np.exp(-tt*6)*0.5
save("crash", x, 0.9)
d=0.25; tt=t(d); x=lp(noise(d),400)*env(len(tt),0.001,0.05)*2 + 0.3*np.sin(2*np.pi*300*tt)*np.exp(-tt*20)
save("bump", x, 0.6)
# su sıçraması
d=0.8; x=bp(noise(d),300,3500)*env(int(SR*d),0.01,0.25)*(1+0.5*lp(noise(d),8)); save("splash", x, 0.6)
# mayın patlaması
d=1.4; tt=t(d); x=lp(noise(d),180,3)*np.exp(-tt*2.5)*3 + lp(noise(d),1200)*np.exp(-tt*9) + np.sin(2*np.pi*np.linspace(70,35,len(tt))*tt)*np.exp(-tt*3)
save("boom", x, 0.95)
# yetenek: yükselen ışıltı
d=0.45; tt=t(d); x=tone(np.linspace(500,1500,len(tt)),d,"tri")*env(len(tt),0.01,0.3)+0.4*tone(np.linspace(750,2250,len(tt)),d)*env(len(tt),0.01,0.2)
save("ability", x, 0.55)
# eleme: korna
def horn(d, f0, glide=0.0):
    tt=t(d); f=f0*(1+glide*tt/d); x=sum(tone(f*h,d,"saw")/h for h in (1,1.5,2)); x=lp(x,900)
    e=np.minimum(1,tt/0.06)*np.minimum(1,(d-tt)/0.15); return x*e
save("horn", horn(1.1,110), 0.8)
save("elim", horn(0.7,180,-0.35), 0.7)
# kazanma / kaybetme
notes=[523,659,784,1047]; x=np.concatenate([tone(f,0.16,"tri")*env(int(SR*0.16),0.003,0.12) for f in notes[:-1]]+[ (tone(1047,0.6,"tri")+0.5*tone(1319,0.6))*env(int(SR*0.6),0.003,0.45)])
save("win", x, 0.7)
notes=[392,349,311,262]; x=np.concatenate([tone(f,0.22,"tri")*env(int(SR*0.22),0.003,0.2) for f in notes]); save("lose", x, 0.6)
d=0.18; save("beep", tone(880,d,"sq")*env(int(SR*d),0.002,0.12), 0.45)
d=0.5; save("go", (tone(1320,d,"sq")+0.5*tone(660,d))*env(int(SR*d),0.002,0.35), 0.5)
d=0.5; save("levelup", np.concatenate([tone(f,0.1,"tri")*env(int(SR*0.1),0.002,0.08) for f in (784,988,1175,1568,1976)]), 0.6)
# motor döngüsü: dizel tıkırtısı, kesintisiz döngü (1 s, 30 Hz ateşleme)
d=1.0; tt=t(d); fire=16.0
pulse=np.zeros_like(tt)
for k in range(int(fire*d)):
    s=int(k*SR/fire); L=int(SR*0.02); seg=np.exp(-np.arange(L)/SR*180); pulse[s:s+L]+=seg[:len(pulse[s:s+L])]
x=lp(pulse*(0.7+0.3*rng.random(len(tt))),300)*3.5 + 0.5*np.sin(2*np.pi*48*tt) + 0.25*np.sin(2*np.pi*90*tt) + 0.15*lp(noise(d),200)
save("engine", x, 0.6)
# su topu: basınçlı su hışırtısı (0,5 s, art arda çalınır)
d=0.55; x=bp(noise(d),900,6000)*(0.8+0.2*np.sin(np.linspace(0,40,int(SR*d))))*env(int(SR*d),0.03,0.45)
save("spray", x, 0.55)
print("ok", sorted(os.listdir(OUT)))
