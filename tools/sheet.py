"""Export the sprite sheet, icon and a local contact proof from D3D render passes."""
from pathlib import Path
from PIL import Image
import json,sys
pack=Path(sys.argv[1])
target=pack/json.loads(Path('pet.json').read_text(encoding='utf-8'))['spritesheetPath']
sheet=Image.new('RGBA',(1536,2288))
proof=Image.new('RGB',(192*5,208*2),'#e4edf3')
views=[]
for row,count in enumerate((6,8,8,4,5,8,6,6,6,8,8)):
    poses=[]
    for col in range(count):
        src=Image.open(f'pose-{row:02}-{col:02}.png').convert('RGBA')
        a,b,r,d=src.getbbox()
        assert 32<a<r<800 and 0<b<d<832,(row,col,src.getbbox())
        frame=src.crop((32,0,800,832)).resize((192,208),Image.Resampling.LANCZOS)
        sheet.paste(frame,(col*192,row*208))
        poses.append(frame)
        if row==col==0:
            src.crop((151,35,681,565)).resize((256,256),Image.Resampling.LANCZOS).save(pack/'face.ico')
    assert len({im.tobytes() for im in poses})==count
    views.append(poses)
for k,(r,c) in enumerate([(0,0),(1,2),(3,1),(4,2),(5,4),(6,2),(7,2),(8,2),(9,4),(10,5)]):
    im=views[r][c]
    proof.paste(im,(192*(k%5),208*(k//5)),im)
proof.save('proof.png')
sheet.save(target,lossless=True,exact=True,method=5)
with Image.open(target) as check:
    assert check.size==sheet.size and check.convert('RGBA').tobytes()==sheet.tobytes()
print('PASS 73 unique poses within their rows, 15 blank slots, lossless WebP')
