from pathlib import Path
import base64, html, json

ROOT = Path(__file__).resolve().parents[1]
def embed(rel,x,y,w,h):
    p=ROOT/rel
    mime='image/svg+xml' if p.suffix=='.svg' else 'image/png'
    data=base64.b64encode(p.read_bytes()).decode()
    return f'<image x="{x}" y="{y}" width="{w}" height="{h}" href="data:{mime};base64,{data}"/>'
def tx(x,y,s,size=20,fill='#151B23',weight=400,spacing=0):
    return f'<text x="{x}" y="{y}" font-family="DejaVu Sans, sans-serif" font-size="{size}" fill="{fill}" font-weight="{weight}" letter-spacing="{spacing}">{html.escape(s)}</text>'
def rect(x,y,w,h,fill,rx=0,stroke='none'):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{stroke}"/>'
def canvas(w,h,body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><title>Quota asset system</title>{body}</svg>'
def put(rel,s):
    p=ROOT/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_text(s)

body=rect(0,0,1600,1320,'#F3F5F1')+rect(0,0,1600,460,'#151B23')
body+=tx(74,68,'QUOTA  /  MACOS ASSET SYSTEM',15,'#A9BCB2',500,2.5)
body+=embed('Brand/Quota-Wordmark-White.svg',70,104,370,115)
body+=tx(74,278,"Know what’s left.",47,'#F3F5F1',400,-1.7)
body+=tx(77,323,'A quiet presence. A clear signal.',21,'#A9BCB2')
body+=rect(76,365,185,35,'#26372F',17)
body+=tx(94,388,'DESIGNED FOR MAC',12,'#83EBC2',600,1)
body+=embed('AppIcon/Quota-AppIcon-1024.png',1050,20,425,425)
body+=tx(77,524,'01  /  A signal for every state',23,weight=600)
body+=tx(77,557,'One native template. Eight distinct shapes. 18 pt · 1× and 2× · editable vectors.',16,'#52605A')
states=json.loads((ROOT/'MenuBar/states.json').read_text())
for i,state in enumerate(states):
    x=76+i*182
    body+=rect(x,588,165,148,'#FFFFFF',15)
    body+=embed(f'MenuBar/svg/{state["asset_name"]}.svg',x+60,606,44,44)
    body+=embed(f'MenuBar/svg/{state["asset_name"]}.svg',x+73,662,18,18)
    body+=tx(x+16,716,state['state'].title(),14,'#52605A',500)

body+=tx(77,801,'02  /  Made to feel at home',23,weight=600)
body+=rect(76,830,610,380,'#FFFFFF',18)
body+=rect(76,830,610,37,'#E8EDE7',18)
body+=rect(76,848,610,19,'#E8EDE7')
body+=tx(97,855,'Quota',13,weight=600)+tx(172,855,'File    Edit    View',12)
body+=embed('MenuBar/svg/QuotaMenuNormal.svg',594,840,18,18)+tx(621,854,'72%',12)
body+=rect(305,880,358,311,'#151B23',17)
body+=tx(328,916,'Quota',18,'#F3F6F4',600)
body+=tx(328,945,'Primary account',12,'#ABB8B1')
body+=tx(328,1004,'72%',48,'#F3F6F4',500)
body+=tx(329,1031,'capacity remaining',14,'#ABB8B1')
body+=rect(328,1054,310,7,'#3A4842',3)+rect(328,1054,223,7,'#34DDB1',3)
body+=tx(328,1092,'Updated just now',12,'#ABB8B1')
body+=rect(328,1113,310,1,'#34423C')
body+=tx(328,1144,'Refresh usage',13,'#F3F6F4')+tx(328,1174,'Settings…',13,'#F3F6F4')
body+=embed('Brand/Quota-Mark-Ink.svg',109,925,100,100)
body+=tx(103,1081,'Quiet by design.',15,weight=500)
body+=tx(103,1110,'Light + dark',13,'#52605A')
body+=tx(103,1136,'Illustrative UI',11,'#52605A')

body+=tx(735,801,'03  /  One visual language',23,weight=600)
body+=rect(734,830,790,200,'#FFFFFF',18)
icons=sorted((ROOT/'UI').glob('*.svg'))
for i,p in enumerate(icons):
    x=760+(i%12)*62;y=855+(i//12)*56
    body+=embed('UI/'+p.name,x,y,25,25)
body+=tx(758,1011,'36 ORIGINAL INTERFACE ICONS',11,'#52605A',500,1.4)
palette=[('Graphite','#151B23'),('Mint','#34DDB1'),('Ivory','#F3F5F1'),('Amber','#FFC66F'),('Rose','#FF8B98')]
for i,(name,color) in enumerate(palette):
    x=734+i*161
    body+=rect(x,1052,146,65,color,10,'#D7DED7' if name=='Ivory' else 'none')
    body+=tx(x,1142,name,13,weight=500)+tx(x,1166,color,12,'#52605A')
body+=tx(76,1270,'APP ICON  •  MENU BAR  •  BRAND  •  INTERFACE  •  ILLUSTRATIONS  •  XCODE',13,'#52605A',500,1.6)
body+=tx(1358,1270,'QUOTA / 01',13,'#52605A',500,1.6)
put('Preview/Quota-Asset-Overview.svg',canvas(1600,1320,body))

for width,height,name in [(1200,630,'Quota-Social-Card'),(2400,1200,'Quota-Wide-Banner')]:
    scale=width/1200
    b=rect(0,0,width,height,'#151B23')
    b+=f'<g transform="scale({scale})">'
    b+=tx(68,74,'QUOTA FOR MAC',14,'#A9BCB2',500,2.4)
    b+=embed('Brand/Quota-Wordmark-White.svg',62,126,364,113)
    b+=tx(68,324,"Know what’s left.",49,'#F3F5F1',500,-1.3)
    b+=tx(70,372,'Your capacity, always in reach.',23,'#A9BCB2')
    b+=rect(70,452,232,40,'#26372F',20)
    b+=tx(90,478,'A QUIETER WAY TO KEEP TRACK',10,'#83EBC2',500,1)
    b+=embed('AppIcon/Quota-AppIcon-1024.png',704,102,420,420)
    b+='</g>'
    put(f'Marketing/{name}.svg',canvas(width,height,b))

# A disk-image installer background: real file icons are placed in Finder,
# so the artwork deliberately contains only labels and a directional arrow.
b=rect(0,0,660,420,'#F3F5F1')
b+=embed('Brand/Quota-Wordmark-Ink.svg',40,32,170,53)
b+=tx(42,114,'A little clarity, one drag away.',16,'#52605A')
b+='<path d="M284 230h91m-13-13 13 13-13 13" fill="none" stroke="#087A61" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
b+=tx(145,310,'Quota',16,weight=500)+tx(430,310,'Applications',16,weight=500)
b+=tx(125,376,'Drag Quota to Applications to install.',15,'#52605A')
put('Marketing/Quota-DMG-Background.svg',canvas(660,420,b))
put('Marketing/README.md','''# Supporting graphics

The social card (1200×630) and wide banner (2400×1200) are ready-to-use promotional artwork with the editable SVG sources included. Their text is original proposed copy, not a claim about measured performance or supported integrations.

The disk-image background has a logical size of 660×420 points, with PNG exports at 1× and 2×. In the DMG-building tool, place the real Quota app at approximately (178,230) and the Applications alias at (478,230), use 72-point Finder icons, and apply the background. The asset does not create, sign, or notarize a DMG.

Marketing SVGs include text using DejaVu Sans with a sans-serif fallback. The brand wordmark itself is outlined vector geometry and has no font dependency. Marketing PNGs preserve the rendered typography.
''')
print('Overview, social card, wide banner, and installer background SVGs built.')
