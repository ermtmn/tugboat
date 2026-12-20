import asyncio, base64, sys, subprocess, time, json
from playwright.async_api import async_playwright
JS = r"""
async ([portSize, life, out, which]) => {
  const R=REIS, G3=R.g3d, T=THREE;
  const ports=Object.keys(R.PORTS).filter(k=>(R.PORTS[k].size||'')===portSize);
  const port=ports[0];
  for (let i=0;i<40 && !(G3.hasKit && G3.hasKit());i++) await new Promise(r=>setTimeout(r,250));
  if(!life) G3.harborLife=null;
  R.ui.harborBoats=null;
  const state={port, weather:[{force:1, dir:'K'}], boat:{type:R.STARTER_BOAT, home:port, gear:null}, boatName:'Test', fleet:[], crew:[], day:1, hour:12, money:0, level:1, flags:{}, stats:{}, log:[]};
  const view=G3.View({});
  let H;
  try { H=G3.HarborWorld(view, state, {}); } catch(e) { return {err:String(e), stack:e.stack.slice(0,600), port}; }
  const sc=view.scene;
  for(let i=0;i<40;i++){ let n=0; sc.traverse(o=>{ if(o.name==='kitInst') n++; }); if(n>0 && i>8) break; await new Promise(r=>setTimeout(r,250)); }
  await new Promise(r=>setTimeout(r,1500));
  const drop=new Set();
  (H.boats||[]).forEach(b=>{ if(b && b.B && b.B.group) drop.add(b.B.group); if(b && b.group) drop.add(b.group); });
  (H.svc||[]).forEach(s=>s.sb && drop.add(s.sb.group));
  (H.people||[]).concat(H.agents||[], H.anglers||[], (H.life&&H.life.people)||[], (H.life&&H.life.cars)||[], (H.life&&H.life.agents)||[]).forEach(p=>{ if(p && p.root) drop.add(p.root); if(p && p.h && p.h.root) drop.add(p.h.root); });
  (H.lines||[]).forEach(l=>{ if(l.a) drop.add(l.a); if(l.b) drop.add(l.b); });
  if(H.ocean && H.ocean.mesh) drop.add(H.ocean.mesh);
  const kill=[];
  sc.traverse(o=>{ if(o===sc) return; if(drop.has(o)) {kill.push(o); return;}
    if(o.isLight||o.isCamera||o.isSprite||o.isPoints||o.isLine||o.isSkinnedMesh) kill.push(o);
    else if(o.isMesh && o.material && (o.material.isShaderMaterial||o.material.type==='ShaderMaterial')) kill.push(o);
  });
  kill.forEach(o=>o.parent&&o.parent.remove(o));
  // ocean / sky meshes are often ShaderMaterial; skinned humans removed above
  sc.updateMatrixWorld(true);
  // instanced -> ayrı mesh (Godot EXT_mesh_gpu_instancing okumuyor)
  const insts=[]; sc.traverse(o=>{ if(o.isInstancedMesh) insts.push(o); });
  insts.forEach(im=>{ const g=new T.Group(); g.name=im.name+'_inst'; g.position.copy(im.position); g.quaternion.copy(im.quaternion); g.scale.copy(im.scale);
    const m4=new T.Matrix4(); for(let i=0;i<im.count;i++){ im.getMatrixAt(i,m4); const mm=new T.Mesh(im.geometry, im.material); m4.decompose(mm.position, mm.quaternion, mm.scale); g.add(mm); }
    im.parent.add(g); im.parent.remove(im); });
  sc.updateMatrixWorld(true);

  // Bölge kırpma: dünya koordinatında kutu içinde ağırlık merkezi olan üçgenler alınır; pivot tabana taşınır
  const REG = {
    fuel: {x:[19.0,30.0], z:[-13.2,-7.55], y:[1.83,10], piv:[23.5,1.8,-9.6], noText:false},
    sg:   {x:[43.5,57.0], z:[-16.5,-8.7],  y:[1.83,18], piv:[50,1.8,-12], noText:true},
    bank: {x:[-43.5,-28.5], z:[-45.5,-36.6], y:[1.83,15], piv:[-36,1.8,-41], noText:false},
  };
  const R0 = REG[which];
  const outG = new T.Group(); outG.name = which;
  const v=new T.Vector3(), n3=new T.Vector3();
  const isText = (m) => { const mt = Array.isArray(m.material)?m.material[0]:m.material; return !!(mt && mt.map && (mt.map.isCanvasTexture || (mt.map.image && mt.map.image.tagName==='CANVAS'))); };
  let kept=0;
  sc.traverse(o=>{
    if(!o.isMesh || o.isInstancedMesh) return;
    if(R0.noText && isText(o)) return;
    const g0=o.geometry; if(!g0 || !g0.attributes.position) return;
    const g=g0.index? g0.toNonIndexed(): g0;
    const pos=g.attributes.position, nor=g.attributes.normal, uv=g.attributes.uv, col=g.attributes.color;
    const mw=o.matrixWorld, nm=new T.Matrix3().getNormalMatrix(mw);
    const mats=Array.isArray(o.material)?o.material:[o.material];
    const groups=(g.groups&&g.groups.length&&Array.isArray(o.material))?g.groups:[{start:0,count:pos.count,materialIndex:0}];
    groups.forEach(gr=>{
      const P=[],N=[],U=[],C=[];
      for(let t=gr.start;t<gr.start+gr.count;t+=3){
        const w=[]; let cx=0,cy=0,cz=0;
        for(let k=0;k<3;k++){ v.fromBufferAttribute(pos,t+k).applyMatrix4(mw); w.push(v.clone()); cx+=v.x/3; cy+=v.y/3; cz+=v.z/3; }
        if(cx<R0.x[0]||cx>R0.x[1]||cz<R0.z[0]||cz>R0.z[1]||cy<R0.y[0]||cy>R0.y[1]) continue;
        for(let k=0;k<3;k++){ P.push(w[k].x-R0.piv[0], w[k].y-R0.piv[1], w[k].z-R0.piv[2]);
          if(nor){ n3.fromBufferAttribute(nor,t+k).applyMatrix3(nm).normalize(); N.push(n3.x,n3.y,n3.z); }
          if(uv){ U.push(uv.getX(t+k), uv.getY(t+k)); }
          if(col){ C.push(col.getX(t+k), col.getY(t+k), col.getZ(t+k)); } }
      }
      if(!P.length) return;
      const ng=new T.BufferGeometry();
      ng.setAttribute('position', new T.Float32BufferAttribute(P,3));
      if(N.length) ng.setAttribute('normal', new T.Float32BufferAttribute(N,3)); else ng.computeVertexNormals();
      if(U.length) ng.setAttribute('uv', new T.Float32BufferAttribute(U,2));
      if(C.length) ng.setAttribute('color', new T.Float32BufferAttribute(C,3));
      const mm=new T.Mesh(ng, mats[gr.materialIndex||0]); mm.name=(o.name||'m')+'_'+kept; outG.add(mm); kept++;
    });
  });
  const info={port, which, kept};
  const { GLTFExporter } = await import('/cc_export/GLTFExporter.js');
  const buf=await new GLTFExporter().parseAsync(outG,{binary:true, onlyVisible:true, maxTextureSize:1024});
  let bin=''; const u8=new Uint8Array(buf); for(let i=0;i<u8.length;i+=8192) bin+=String.fromCharCode.apply(null,u8.subarray(i,i+8192));
  info.b64=btoa(bin); return info;
}
"""
async def main():
    size, life, out, which = sys.argv[1], sys.argv[2]=="1", sys.argv[3], sys.argv[4]
    srv=subprocess.Popen(["python3","-m","http.server","8767","--directory","/home/claude"],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    time.sleep(1)
    try:
        async with async_playwright() as p:
            b=await p.chromium.launch(executable_path="/usr/bin/google-chrome",args=["--use-gl=angle","--use-angle=swiftshader","--enable-unsafe-swiftshader","--ignore-gpu-blocklist"])
            pg=await b.new_page(viewport={"width":1280,"height":800})
            logs=[]
            pg.on("pageerror", lambda e: logs.append("ERR "+str(e)))
            await pg.goto("http://localhost:8767/catch-and-capital/index.html")
            await pg.wait_for_timeout(7000)
            print("sizes:", await pg.evaluate("[...new Set(Object.values(REIS.PORTS).map(p=>p.size))]"))
            res=await pg.evaluate(JS,[size,life,out,which])
            if "b64" in res:
                open(out,"wb").write(base64.b64decode(res.pop("b64")))
            print(json.dumps(res)[:1500])
            print("\n".join(logs)[:1500])
            await b.close()
    finally:
        srv.terminate()
asyncio.run(main())
