"""After `node tools/icons.js`: compress the two launcher layers."""
import os
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'app/res/mipmap-xxxhdpi/')
for n, mode in (('ic_back', 'RGB'), ('ic_front', 'RGBA')):
    Image.open(R + n + '.png').convert(mode).save(R + n + '.webp', quality=90)
    os.remove(R + n + '.png')
