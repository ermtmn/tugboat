from PIL import Image, ImageDraw, ImageFont, ImageFilter
import sys
W,H=2868,1320
FONT="/home/claude/tugboat/game/assets/fonts/Baloo2.ttf"
CAP={
 "en":{"tow":"Hook rivals and tow them onto the rocks!","water":"Blast them away with your water cannon","storm":"6 harbors: storms, mines, whirlpools, night",
       "lobby":"Upgrade your tug and climb the leagues","maps":"Unlock new harbors + weekly events","end":"Win coins, trophies and rewards","tugs":"4 tugs, each with its own style"},
 "tr":{"tow":"Halatını at, rakibi kayalığa sürükle!","water":"Su topuyla rakiplerini savur","storm":"6 liman: fırtına, mayın, girdap, gece",
       "lobby":"Römorkörünü geliştir, ligde yüksel","maps":"Yeni limanlar aç + haftalık etkinlikler","end":"Kazan: para, kupa ve ödüller","tugs":"4 römorkör, 4 ayrı tarz"},
}
order=["tow","water","tugs","storm","lobby","maps","end"]
RAW=sys.argv[1] if len(sys.argv)>1 else "/home/claude/shots/store/raw"
OUT=sys.argv[2] if len(sys.argv)>2 else "."
for L in ["en","tr"]:
    for i,n in enumerate(order,1):
        shot=Image.open(f"{RAW}/{L}_{n}.png").convert("RGB")
        bg=Image.new("RGB",(W,H))
        d=ImageDraw.Draw(bg)
        for y in range(H):
            t=y/H; d.line([(0,y),(W,y)],fill=(int(12+8*t),int(32+30*t),int(52+40*t)))
        top=210; sh=H-top-60; sw=int(sh*W/H)
        im=shot.resize((sw,sh),Image.LANCZOS)
        x=(W-sw)//2; y=top
        shadow=Image.new("L",(sw+80,sh+80),0); ImageDraw.Draw(shadow).rounded_rectangle([40,40,sw+40,sh+40],48,fill=170)
        shadow=shadow.filter(ImageFilter.GaussianBlur(24))
        bg.paste((0,0,0),(x-40,y-28),shadow)
        mask=Image.new("L",(sw,sh),0); ImageDraw.Draw(mask).rounded_rectangle([0,0,sw-1,sh-1],44,fill=255)
        bg.paste(im,(x,y),mask)
        f=ImageFont.truetype(FONT,112); f.set_variation_by_axes([800]) if hasattr(f,"set_variation_by_axes") else None
        txt=CAP[L][n]
        tw=d.textlength(txt,font=f)
        d.text(((W-tw)/2,40),txt,font=f,fill=(255,201,60))
        bg.save(f"{OUT}/{L}_{i}_{n}.png")
print("ok")
