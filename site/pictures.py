"""Cuts the pictures of store/screens.js to the parts that the website shows.

python3 site/pictures.py <folder that store/screens.js wrote>     (needs Pillow)
"""
import pathlib
import sys

from PIL import Image

source = pathlib.Path(sys.argv[1])
target = pathlib.Path(__file__).parent / 'images'
# name: picture, width of the window it was taken in, the part (left, top, right, bottom), width here
PARTS = {
    'paste': ('phone/paste', 412, (0, 0, 412, 690), 720),
    'leads': ('phone/list', 412, (0, 68, 412, 727), 720),
    'lead': ('phone/lead', 412, (0, 0, 412, 494), 720),
    'why': ('phone/why', 412, (0, 162, 412, 762), 720),
    'automations': ('phone/automations', 412, (0, 0, 412, 660), 720),
    'followups': ('phone/followups', 412, (0, 0, 412, 440), 720),
    'proposal': ('desktop/proposal', 1280, (0, 0, 1280, 800), 1600),
    'proposal-small': ('desktop/proposal', 1280, (776, 60, 1280, 700), 900),
    'invoice': ('desktop/invoice', 1280, (0, 0, 1280, 800), 1600),
    'invoice-small': ('desktop/invoice', 1280, (776, 60, 1280, 715), 900),
    'today': ('desktop/today', 1280, (0, 0, 1280, 800), 1920),
    'today-small': ('phone/today', 412, (0, 0, 412, 545), 720),
}
target.mkdir(exist_ok=True)
for name, (file, window, part, width) in PARTS.items():
    for theme in ('light', 'dark'):
        picture = Image.open(source / f'{file}-{theme}.png').convert('RGB')
        scale = picture.width / window
        picture = picture.crop(tuple(round(edge * scale) for edge in part))
        height = round(picture.height * width / picture.width)
        picture.resize((width, height), Image.LANCZOS).save(target / f'{name}-{theme}.webp', quality=82, method=6)
    print(f"'{name}': [{width}, {height}],")
