import asyncio, base64, sys, subprocess, time, json
from playwright.async_api import async_playwright

# Catch & Capital resmî tekne (serviceBoat) gövdesi üzerine römorkör donanımı:
# baş itme usturmacası, lastik usturmaçalar, çekme vinci, H babası, çekme kemeri, bacalar.
JS = r"""
async ([kind]) => {
  const R=REIS, G3=R.g3d, T=THREE, hex3=G3.hex3, C=G3.C, mix3=G3.mix3;
  const SPEC = {
    tug_hafif:    { name:'Hafif römorkör',    L:14.5, B:4.7, draft:1.3, free:1.35, hull:'#C8102E', sup:'#F3F4F5', s1:'#FFFFFF', s2:'#1D3557', text:'RÖMORKÖR', no:'TA-07', light:0xFFB030, stack:'#C8102E', band:'#FFFFFF' },
    tug_standart: { name:'Standart römorkör', L:16,   B:5.7, draft:1.5, free:1.45, hull:'#1D3557', sup:'#F3F4F5', s1:'#F2C230', s2:'#FFFFFF', text:'RÖMORKÖR', no:'TA-16', light:0xFFB030, stack:'#F2C230', band:'#1D3557' },
    tug_agir:     { name:'Ağır römorkör',     L:21,   B:6.9, draft:1.9, free:1.7,  hull:'#23282D', sup:'#F2EFE6', s1:'#E2571E', s2:'#F2C230', text:'RÖMORKÖR', no:'TA-21', light:0xFFB030, stack:'#E2571E', band:'#23282D' },
    tug_destek:   { name:'Destek römorkörü',  L:16,   B:5.25,draft:1.4, free:1.45, hull:'#E2571E', sup:'#F6F6F4', s1:'#FFFFFF', s2:'#1D3557', text:'RÖMORKÖR', no:'TA-12', light:0xFFB030, stack:'#F6F6F4', band:'#E2571E', fire:true },
  };
  const K = SPEC[kind]; G3.SVC[kind] = K;
  for (let i=0;i<40 && !(G3.texReady && G3.texReady());i++) await new Promise(r=>setTimeout(r,250));
  const sb = G3.serviceBoat(kind), root = sb.group;
  const L=K.L, B=K.B, free=K.free;
  const hw = (u) => B / 2 * (u < 0.55 ? 0.92 + 0.08 * Math.sin(u / 0.55 * Math.PI / 2) : Math.sqrt(Math.max(0, 1 - Math.pow((u - 0.55) / 0.45, 2))));
  const sheer = (u) => free + 0.55 * Math.pow(Math.max(0, u - 0.45) / 0.55, 2);
  const dY = (u) => Math.max(0.35, sheer(u) - 0.45);
  const z0 = -L*0.2, z1 = L*0.16, cw = B*0.72, base = dY(0.5), rf = base + 1.15 + 0.85;
  const g = new G3.Geo();
  // baş itme usturmacası (kalın kauçuk silindirler, pruva eğrisini izler) — römorkörün imzası
  g.mat = 'rubber';
  const BF = Math.max(0.3, B*0.07);
  for (let row=0; row<2; row++) {
    const yo = -0.15 - row*BF*1.7;
    let prev = null;
    for (let i=-10;i<=10;i++) {
      const s=i/10, u = 1 - 0.3*Math.abs(s)*Math.abs(s) - 0.02, side=Math.sign(s)||1;
      const w = Math.abs(s)<0.05 ? 0 : side*hw(u);
      const p=[w*1.0 + side*BF*0.4*Math.abs(s), sheer(u)+yo, (u-0.5)*L + BF*0.5*(1-Math.abs(s))];
      if (prev) g.cyl(prev, p, BF, BF, 10, C.black, true);
      prev=p;
    }
  }
  // kıç usturmacası
  for (let i=-6;i<6;i++) { const x0=i/6*hw(0)*0.95, x1=(i+1)/6*hw(0)*0.95; g.cyl([x0, free-0.25, -L/2-0.15],[x1, free-0.25, -L/2-0.15], BF*0.8, BF*0.8, 8, C.black, true); }
  // yanlarda asılı lastikler
  [0.07,0.5,0.62].forEach((u)=>[1,-1].forEach((sd)=>g.torus([sd*(hw(u)+0.16), sheer(u)-0.55, (u-0.5)*L], 0.34, 0.13, C.black, 14, 6, 'x')));
  // çekme vinci
  const vz = -L*0.28, vy = dY(0.22);
  g.mat='paint';
  [1,-1].forEach((sd)=>g.box(sd*B*0.2, vy+0.45, vz, 0.12, 0.9, 1.0, hex3('#2B4A5A')));
  g.mat='metal'; g.cyl([-B*0.19, vy+0.55, vz],[B*0.19, vy+0.55, vz], 0.42, 0.42, 16, hex3('#3A3F45'), true);
  g.mat='rope'; g.cyl([-B*0.16, vy+0.55, vz],[B*0.16, vy+0.55, vz], 0.47, 0.47, 16, C.rope, true);
  g.mat='paint'; g.box(B*0.27, vy+0.3, vz, 0.5, 0.6, 0.7, hex3('#2B4A5A'));
  // H babası ve çekme kancası
  g.mat='metal';
  [1,-1].forEach((sd)=>g.cyl([sd*0.4, vy, -L*0.42],[sd*0.4, vy+0.75, -L*0.42], 0.13, 0.13, 10, C.dark, true));
  g.cyl([-0.55, vy+0.6, -L*0.42],[0.55, vy+0.6, -L*0.42], 0.08, 0.08, 8, C.dark, true);
  // çekme kemeri (aft deck üstünden geçen çelik kemer)
  { const az=-L*0.36, ah=2.3; let prev=null; for (let i=0;i<=12;i++){ const a=i/12*Math.PI, x=-Math.cos(a)*hw(0.14)*0.9, y=vy+Math.sin(a)*ah; const p=[x,y,az]; if(prev) g.cyl(prev,p,0.1,0.1,8,hex3(K.stack),true); prev=p; } }
  // bacalar
  [1,-1].forEach((sd)=>{ const x=sd*cw*0.3, z=z0-0.55; g.mat='paint';
    g.cyl([x, base, z],[x, rf+0.9, z], 0.3, 0.27, 14, hex3(K.stack), true);
    g.cyl([x, rf+0.3, z],[x, rf+0.55, z], 0.31, 0.3, 14, hex3(K.band), false);
    g.cyl([x, rf+0.9, z],[x, rf+1.02, z], 0.28, 0.28, 14, C.black, true); });
  // baş güvertede ikinci babalar
  g.mat='metal'; [1,-1].forEach((sd)=>g.cyl([sd*0.35, dY(0.9), L*0.38],[sd*0.35, dY(0.9)+0.5, L*0.38], 0.12, 0.12, 10, C.dark, true));
  if (K.fire) { // destek: köprü üstünde yangın monitörleri
    g.mat='paint'; [1,-1].forEach((sd)=>{ g.cyl([sd*cw*0.28, rf+0.16, z1-1.2],[sd*cw*0.28, rf+0.6, z1-1.2], 0.09, 0.09, 8, C.red, true); g.cyl([sd*cw*0.28, rf+0.6, z1-1.2],[sd*cw*0.28+sd*0.1, rf+0.75, z1-0.55], 0.07, 0.05, 8, C.red, true); }); }
  // ---- kaptan köşkü içi: pano, ekranlar, dümen, koltuklar, gaz kolları, radar, harita masası
  { const wh = 1.15, fy = base + wh + 0.01, zf = z1 - 0.75;
    g.mat = 'wood'; g.box(0, fy, (z0 + z1) / 2 - 0.3, cw * 0.9, 0.02, z1 - z0 - 0.8, hex3('#5B3A22'));
    g.mat = 'metal'; g.box(0, fy + 0.14, zf, cw * 0.8, 0.28, 0.3, hex3('#3A4048'));
    g.box(0, fy + 0.29, zf, cw * 0.82, 0.03, 0.34, hex3('#22272C'));
    g.mat = 'emit';
    g.box(-cw * 0.14, fy + 0.31, zf, 0.3, 0.015, 0.18, [0.25, 0.95, 0.55]);   // seyir ekranı (ECDIS)
    g.box(cw * 0.14, fy + 0.31, zf, 0.3, 0.015, 0.18, [0.35, 0.65, 1.0]);     // makine ekranı
    g.box(0, fy + 0.31, zf + 0.06, 0.1, 0.015, 0.08, [1.0, 0.7, 0.25]);       // pusula
    g.mat = 'metal'; g.cyl([-cw * 0.34, fy + 0.29, zf], [-cw * 0.34, fy + 0.32, zf], 0.11, 0.11, 16, hex3('#1E2226'), true);
    g.mat = 'emit'; g.cyl([-cw * 0.34, fy + 0.32, zf], [-cw * 0.34, fy + 0.325, zf], 0.095, 0.095, 16, [0.2, 0.9, 0.35], true); // radar
    // dümen (pirinç) ve göbeği
    g.mat = 'metal'; g.torus([0, fy + 0.4, zf - 0.24], 0.13, 0.02, hex3('#C9A24A'), 18, 6, 'z');
    for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3; g.cyl([0, fy + 0.4, zf - 0.24], [Math.cos(a) * 0.16, fy + 0.4 + Math.sin(a) * 0.16, zf - 0.24], 0.01, 0.01, 5, hex3('#C9A24A')); }
    g.cyl([0, fy + 0.4, zf - 0.14], [0, fy + 0.4, zf - 0.26], 0.025, 0.025, 8, hex3('#C9A24A'), true);
    // gaz kolları (kırmızı topuzlu)
    [0.24, 0.31].forEach((x) => { g.cyl([cw * x, fy + 0.3, zf - 0.05], [cw * x, fy + 0.44, zf - 0.12], 0.012, 0.012, 5, hex3('#A0A6AD')); g.box(cw * x, fy + 0.45, zf - 0.12, 0.05, 0.05, 0.05, hex3('#C8102E')); });
    // koltuklar
    [[0, '#8B1E1E'], [cw * 0.3, '#2B3A4A']].forEach(([x, c]) => {
      g.mat = 'metal'; g.cyl([x, fy, zf - 0.75], [x, fy + 0.22, zf - 0.75], 0.03, 0.03, 8, hex3('#4A4F55'), true);
      g.mat = 'paint'; g.box(x, fy + 0.25, zf - 0.75, 0.3, 0.06, 0.3, hex3(c)); g.box(x, fy + 0.42, zf - 0.9, 0.3, 0.3, 0.05, hex3(c)); });
    // harita masası ve harita
    g.mat = 'wood'; g.box(-cw * 0.25, fy + 0.18, z0 + 0.45, 0.6, 0.36, 0.4, hex3('#7A5230'));
    g.mat = 'paint'; g.box(-cw * 0.25, fy + 0.365, z0 + 0.45, 0.5, 0.01, 0.32, hex3('#EDE6CF'));
  }
  const em = g.build(); root.add(em);
  // yazıları koyu gövdede okunur yap
  const plates=[]; root.children.forEach((o)=>{ if(o.isMesh && o.material && o.material.map && o.geometry.type==='PlaneGeometry' && o!==sb.parts.flag && !o.userData.wave) plates.push(o); });
  plates.forEach((o)=>{ const p=o.geometry.parameters;
    if (p.width>2.2) { // ana yazı Godot'da Label3D ile (dil + Türkçe harfler) yazılır: yalnız yer işareti
      const mk=new T.Object3D(); mk.name='NamePlate_'+(o.position.x>0?'R':'L')+'_w'+Math.round(p.width*100)+'_h'+Math.round(p.height*100);
      mk.position.copy(o.position); mk.rotation.copy(o.rotation); root.remove(o); root.add(mk); return; }
    const n=G3.textPlate(K.no, p.width, p.height, { fg:'#FFFFFF', lit:true }); n.material.emissiveIntensity=0.55; n.material.depthWrite=true; n.material.alphaTest=0.4; n.material.transparent=false; n.position.copy(o.position); n.rotation.copy(o.rotation); n.position.add(new T.Vector3(Math.sin(o.rotation.y)*0.03, 0, Math.cos(o.rotation.y)*0.03)); root.remove(o); root.add(n); });
  if (sb.parts.flag) sb.parts.flag.name='FlagCloth';
  const kill=[]; root.traverse(x=>{ if(x.isLight||x.isSprite||x.isPoints||x.visible===false) kill.push(x); }); kill.forEach(x=>x.parent.remove(x));
  window.__tugs=window.__tugs||{}; window.__tugs[kind]=root;
  root.updateMatrixWorld(true);
  let tris=0; root.traverse(o=>{ if(o.isMesh){ const geo=o.geometry; tris += (geo.index?geo.index.count:geo.attributes.position.count)/3; }});
  const box=new T.Box3().setFromObject(root), s=new T.Vector3(); box.getSize(s);
  const { GLTFExporter } = await import('/cc_export/GLTFExporter.js');
  const buf=await new GLTFExporter().parseAsync(root,{binary:true, onlyVisible:true, maxTextureSize:512});
  let bin=''; const u8=new Uint8Array(buf); for(let i=0;i<u8.length;i+=8192) bin+=String.fromCharCode.apply(null,u8.subarray(i,i+8192));
  const pl=[]; root.children.forEach(o=>{ if(o.isMesh&&o.material&&o.material.map&&o.geometry.type==='PlaneGeometry') pl.push([o.position.toArray().map(v=>+v.toFixed(2)), +o.rotation.y.toFixed(2), o.material.side, o.material.transparent]); });
  return {b64:btoa(bin), size:[s.x,s.y,s.z], tris, pl};
}
"""
SHOT = r"""
async ([kinds]) => {
  const T=THREE, G3=REIS.g3d;
  const r=new T.WebGLRenderer({antialias:true, preserveDrawingBuffer:true}); r.setSize(1600,500); r.toneMapping=T.ACESFilmicToneMapping;
  const sc=new T.Scene(); sc.background=new T.Color('#9fc3dd');
  sc.add(new T.HemisphereLight(0xffffff,0x406080,1.4)); const d=new T.DirectionalLight(0xffffff,2.2); d.position.set(10,20,15); sc.add(d);
  kinds.forEach((k,i)=>{ const b=window.__tugs[k]; b.position.set((i-1.5)*13,0,0); b.rotation.y=-0.9; const s=12/G3.SVC[k].L*0.85; b.scale.setScalar(s); sc.add(b); });
  const cam=new T.PerspectiveCamera(32,3.2,0.1,500); cam.position.set(0,16,34); cam.lookAt(0,1,0);
  r.render(sc,cam); return r.domElement.toDataURL('image/png');
}
"""
async def main():
    srv=subprocess.Popen(["python3","-m","http.server","8771","--directory","/home/claude"],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    time.sleep(1)
    try:
        async with async_playwright() as p:
            b=await p.chromium.launch(executable_path="/usr/bin/google-chrome",args=["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--ignore-gpu-blocklist"])
            pg=await b.new_page()
            logs=[]; pg.on("pageerror", lambda e: logs.append("ERR "+str(e)))
            await pg.goto("http://localhost:8771/catch-and-capital/index.html")
            await pg.wait_for_timeout(7000)
            kinds=sys.argv[1:]
            for n in kinds:
                r=await pg.evaluate(JS,[n])
                open(f"out/{n}.glb","wb").write(base64.b64decode(r.pop("b64")))
                print(n, json.dumps(r))
            png=await pg.evaluate(SHOT,[kinds])
            open("/home/claude/shots/tugs_cc.png","wb").write(base64.b64decode(png.split(",")[1]))
            print("\n".join(logs)[:1500])
            await b.close()
    finally: srv.terminate()
asyncio.run(main())
