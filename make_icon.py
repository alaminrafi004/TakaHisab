# Build-time app icon generator (runs on GitHub's Mac server)
from PIL import Image, ImageDraw, ImageFont
import os

S = 1024
img = Image.new("RGB", (S, S))
d = ImageDraw.Draw(img)
for y in range(S):
    for x in range(0, S, 4):
        t = (x + y) / (2 * S)
        if x + y < S:
            c = (int(5 * t), int(106 + 60 * t), int(78 + 30 * t))
        else:
            c = (int(13 + 20 * t), int(26 + 60 * t), int(115 + 90 * t))
        d.line([(x, y), (x + 3, y)], fill=c)

font = None
for p in ["/System/Library/Fonts/Supplemental/Arial Bold.ttf",
          "/Library/Fonts/Arial Bold.ttf",
          "/System/Library/Fonts/Helvetica.ttc"]:
    if os.path.exists(p):
        try:
            font = ImageFont.truetype(p, 250)
            break
        except Exception:
            pass
if font is None:
    font = ImageFont.load_default(size=250)

d.text((300, 330), "Tk", font=font, fill="white", anchor="mm")
d.text((710, 700), "RM", font=font, fill="white", anchor="mm")
d.line([(S, 0), (0, S)], fill=(255, 255, 255), width=14)
img.save("Sources/Assets.xcassets/AppIcon.appiconset/icon.png")
print("icon ok")
