# Čekistu sejas ādas varianti no assets/textures/characters26/cekists-skin.png (gludi skūta seja): mainīta tikai matu krāsa.
# Matu maska: tumšie pikseļi ārpus sejas vidus (acis, uzacis, mute paliek neskarti).
# Lietošana (no project mapes): python3 tests/guard_skins.py
import numpy as np
from PIL import Image, ImageFilter
src = Image.open("assets/textures/characters26/cekists-skin.png").convert("RGB")
rgb = np.asarray(src).astype(np.float32)/255.0
h, w = rgb.shape[:2]
lum = rgb@np.array([0.299,0.587,0.114],dtype=np.float32)
mask = np.clip((0.50-lum)/0.22,0,1)
ys, xs = np.mgrid[0:h,0:w]
mask[(ys>0.62*h)] = 0                                            # kakls un krūtis
mask[(xs>0.29*w)&(xs<0.71*w)&(ys>0.24*h)&(ys<0.66*h)] = 0        # sejas vidus
mask = np.asarray(Image.fromarray((mask*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))).astype(np.float32)/255.0
for name, tint, lift in [("cek-blond",(0.60,0.52,0.38),0.26),("cek-brown",(0.50,0.36,0.24),0.16)]:
    hair = np.clip((lum[...,None]+lift)*np.array(tint,dtype=np.float32)*1.6,0,1)  # saglabā matu faktūru, maina krāsu un gaišumu
    out = rgb*(1-mask[...,None])+hair*mask[...,None]
    Image.fromarray((np.clip(out,0,1)*255).astype(np.uint8)).save("assets/textures/characters46/%s.png" % name)
    print(name)
