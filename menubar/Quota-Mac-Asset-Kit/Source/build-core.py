from pathlib import Path
import json, math

ROOT = Path(__file__).resolve().parents[1]

def put(path, body):
    target = ROOT/path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(body, encoding='utf-8')

def js(path, obj):
    put(path, json.dumps(obj, indent=2)+'\n')

def svg(body, width, height=None, title='Quota'):
    height = height or width
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img" aria-label="{title}"><title>{title}</title>{body}</svg>\n'

def arc(cx, cy, radius, start=-30, end=300):
    p = lambda a: (cx+radius*math.cos(math.radians(a)), cy+radius*math.sin(math.radians(a)))
    a, b = p(start), p(end)
    return f'M {a[0]:.4f} {a[1]:.4f} A {radius} {radius} 0 1 1 {b[0]:.4f} {b[1]:.4f}'

def mark(color='#151B23', width=64):
    return f'<g fill="none" stroke="{color}" stroke-width="6.2" stroke-linecap="round" stroke-linejoin="round"><path d="{arc(30,30,20)}"/><path d="M44.1 44.1 54 54"/></g>'

for variant, color in [('Ink','#151B23'),('White','#FFFFFF'),('Mint','#34DDB1')]:
    put(f'Brand/Quota-Mark-{variant}.svg',svg(mark(color),64,title=f'Quota mark {variant.lower()}'))

def wordmark(name='Quota', color='#151B23'):
    body=f'<g transform="translate(2 5)">{mark(color)}</g>'
    u='<path d="M78 29v20c0 8.5 5.8 13.5 14.1 13.5S106 57.5 106 49V29"/>'
    o='<circle cx="134" cy="45.5" r="16.5"/>'
    t='<path d="M173 16v37c0 8 4 11 13 8M161 30h25"/>'
    a='<circle cx="214" cy="45.5" r="16.5"/><path d="M230.5 29v33"/>'
    if name == 'Qouta':
        u='<path d="M118 29v20c0 8.5 5.8 13.5 14.1 13.5S146 57.5 146 49V29"/>'
        o='<circle cx="92" cy="45.5" r="16.5"/>'
    body+=f'<g fill="none" stroke="{color}" stroke-width="6.4" stroke-linecap="round" stroke-linejoin="round">{u}{o}{t}{a}</g>'
    return svg(body,252,78,title=f'{name} wordmark')

for variant,color in [('Ink','#151B23'),('White','#FFFFFF'),('Mint','#34DDB1')]:
    put(f'Brand/Quota-Wordmark-{variant}.svg',wordmark(color=color))
put('Brand/Alternate-Spelling/Qouta-Wordmark-Ink.svg',wordmark('Qouta'))
put('Brand/Alternate-Spelling/Qouta-Wordmark-White.svg',wordmark('Qouta','#FFFFFF'))

small_bg='<defs><linearGradient id="bg" x1="0" y1="0" x2="0.8" y2="1"><stop stop-color="#303944"/><stop offset="1" stop-color="#11161E"/></linearGradient><linearGradient id="mint" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#AEFBD4"/><stop offset="1" stop-color="#08CCAA"/></linearGradient></defs>'
small=small_bg+'<rect x="6" y="6" width="52" height="52" rx="12" fill="url(#bg)"/><g transform="translate(8 8) scale(.75)">'+mark('url(#mint)')+'</g>'
put('AppIcon/Quota-AppIcon-Optical.svg',svg(small,64,title='Quota optical small app icon'))

layer1=f'<path d="{arc(490,475,228)}" fill="none" stroke="#34DDB1" stroke-width="76" stroke-linecap="round"/>'
layer2='<path d="M651 636 757 742" fill="none" stroke="#34DDB1" stroke-width="76" stroke-linecap="round"/>'
put('IconComposer/01-Quota-Ring.svg',svg(layer1,1024,title='Quota ring foreground layer'))
put('IconComposer/02-Quota-Tail.svg',svg(layer2,1024,title='Quota tail foreground layer'))
put('IconComposer/Quota-Unmasked-Composite.svg',svg('<rect width="1024" height="1024" fill="#151B23"/>'+layer1+layer2,1024,title='Quota unmasked flat composition'))
js('IconComposer/layer-spec.json',{'canvas':[1024,1024],'background':'#151B23','layers':['01-Quota-Ring.svg','02-Quota-Tail.svg'],'note':'Editable source SVGs for manual import into Apple Icon Composer. This folder is not a compiled .icon document.'})

base=f'<g fill="none" stroke="#000000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="{arc(8.2,8.1,5.8)}"/><path d="M12.3 12.2 15.6 15.5"/></g>'
states = {
 'Normal': ('Current usage available',''),
 'Warning': ('Remaining capacity is low','<path d="M8.2 5.4v3.1" stroke="#000" stroke-width="1.5" stroke-linecap="round"/><circle cx="8.2" cy="10.65" r=".85" fill="#000"/>'),
 'Exhausted': ('No capacity remaining','<path d="M6.25 6.15 10.15 10.05M10.15 6.15 6.25 10.05" fill="none" stroke="#000" stroke-width="1.5" stroke-linecap="round"/>'),
 'Paused': ('Usage refresh is paused','<path d="M6.65 6.15v3.9M9.75 6.15v3.9" stroke="#000" stroke-width="1.55" stroke-linecap="round"/>'),
 'Offline': ('Connection unavailable','<path d="M5.1 5 11.3 11.2" stroke="#000" stroke-width="1.6" stroke-linecap="round"/>'),
 'Refreshing': ('Refreshing usage','<path d="M6.35 10.1a2.65 2.65 0 1 1 4.2-2.8" fill="none" stroke="#000" stroke-width="1.3" stroke-linecap="round"/><path d="M8.5 7.6h2.55V5.1" fill="none" stroke="#000" stroke-width="1.3" stroke-linejoin="round" stroke-linecap="round"/>'),
 'Unknown': ('Usage is unknown or stale','<path d="M6.6 6.05c.1-1.2 2.9-1.4 3.2.1.25 1.15-1.6 1.35-1.6 2.55" fill="none" stroke="#000" stroke-width="1.3" stroke-linecap="round"/><circle cx="8.2" cy="10.85" r=".8" fill="#000"/>'),
 'Disconnected': ('No account connected','<path d="M6 8.1h4.4" stroke="#000" stroke-width="1.55" stroke-linecap="round"/>'),
}
manifest=[]
for state,(label,glyph) in states.items():
    name='QuotaMenu'+state
    put(f'MenuBar/svg/{name}.svg',svg(base+glyph,18,title=f'Quota: {label.lower()}'))
    manifest.append({'state':state.lower(),'asset_name':name,'canvas_points':[18,18],'png_scales':[1,2],'template':True,'accessibility_label':f'Quota: {label.lower()}','meaning':label})
js('MenuBar/states.json',manifest)
put('MenuBar/README.md','''# Menu bar template symbols

Eight original 18 × 18 pt vectors share one Q-shaped silhouette. `svg/` contains editable masters; `pdf/` contains 18 pt vector exports; `png/` contains 18 px (1×) and 36 px (2×) images. `Xcode/QuotaAssets.xcassets` contains the same names as vector-PDF template image sets.

Use these as template images. Their pixels are black with transparency; macOS supplies the appearance. Do not tint the menu bar glyph mint or substitute the colorful app icon. Dark/light previews are examples, not separate shipping image files.

`normal` indicates current data; `warning` means low remaining capacity; `exhausted` means zero; `paused` means the user paused refresh; `offline` means refresh cannot reach its source; `refreshing` is a static refresh symbol; `unknown` means no trustworthy current value; `disconnected` means no account is connected. Do not map a failed refresh or absent value to normal or 100% remaining. Thresholds are product decisions, not embedded in these assets.

The 18 pt canvas is this design's choice, not an Apple-mandated dimension. Supply accessible labels and meaningful values in app code. Shape and text distinguish states without relying on color. The refresh glyph is intentionally static; any future animation must respect Reduce Motion.
''')

tokens={
 'QuotaAccent': {'light':'#087A61','dark':'#34DDB1','purpose':'Accessible accent text and controls; use white on light accent, dark ink on mint'},
 'QuotaTextPrimary': {'light':'#151B23','dark':'#F3F6F4','purpose':'Primary content'},
 'QuotaTextSecondary': {'light':'#52605A','dark':'#ABB8B1','purpose':'Secondary content'},
 'QuotaSurface': {'light':'#FFFFFF','dark':'#1D252D','purpose':'Cards and controls'},
 'QuotaBackground': {'light':'#F3F5F1','dark':'#11171E','purpose':'App background'},
 'QuotaBorder': {'light':'#CAD3CD','dark':'#46544D','purpose':'Decorative separators; use native focus rings for controls'},
 'QuotaSuccess': {'light':'#087A45','dark':'#65DDA4','purpose':'Confirmed successful state'},
 'QuotaWarning': {'light':'#925A00','dark':'#FFC66F','purpose':'Low remaining capacity'},
 'QuotaDanger': {'light':'#B43243','dark':'#FF8B98','purpose':'No remaining capacity or action needed'},
}
js('Tokens/Quota-Tokens.json',{'brand':{'graphite':'#151B23','mint':'#34DDB1','ivory':'#F3F5F1'},'semantic':tokens,'spacing':[4,8,12,16,20,24,32,40,48,64],'radii':{'control':8,'card':12,'popover':16},'typography':{'family':'System UI / SF Pro on macOS','sizes':{'caption':11,'body':13,'title':17,'display':28},'numbers':'tabular'},'motion':{'micro_seconds':.16,'panel_seconds':.22,'reduced_motion':'Replace motion with an immediate state update'}})
css='/* Original Quota design tokens. Native apps should prefer adaptive AppKit/SwiftUI system materials. */\n:root {\n'
for name,v in tokens.items(): css+=f'  --quota-{name[5:].replace("TextPrimary","text-primary").replace("TextSecondary","text-secondary").lower()}: {v["light"]};\n'
css+='  --quota-brand-mint: #34DDB1;\n  --quota-brand-ink: #151B23;\n}\n@media (prefers-color-scheme: dark) { :root {\n'
for name,v in tokens.items(): css+=f'  --quota-{name[5:].replace("TextPrimary","text-primary").replace("TextSecondary","text-secondary").lower()}: {v["dark"]};\n'
css+='} }\n'
put('Tokens/Quota-Tokens.css',css)
js('Xcode/QuotaAssets.xcassets/Contents.json',{'info':{'author':'xcode','version':1}})

def rgba(hexstr):
    vals=[int(hexstr[i:i+2],16)/255 for i in (1,3,5)]
    return {'color-space':'srgb','components':{'red':f'{vals[0]:.6f}','green':f'{vals[1]:.6f}','blue':f'{vals[2]:.6f}','alpha':'1.000'}}

for name,t in tokens.items():
    js(f'Xcode/QuotaAssets.xcassets/{name}.colorset/Contents.json',{'colors':[{'idiom':'universal','color':rgba(t['light'])},{'idiom':'universal','appearances':[{'appearance':'luminosity','value':'dark'}],'color':rgba(t['dark'])}],'info':{'author':'xcode','version':1}})

put('Brand/README.md','''# Quota identity

The mark is a Q-shaped usage gauge: one open ring, a short diagonal tail, generous negative space. Mint is the identity accent, graphite supplies contrast, and ivory keeps supporting surfaces calm.

Every logo SVG is editable path geometry with no font dependency. The wordmark uses original geometric lettering. Keep at least one-quarter of the mark width as clear space. Use the dedicated menu-bar vector at small sizes. White variants belong on dark surfaces; ink variants belong on light surfaces. Mint is an accent and a dark-surface mark, not small text on white.

The primary spelling is **Quota**. `Alternate-Spelling/` also includes **Qouta** matching the spelling in the request. The icon is independent of the name.

The generated app artwork uses a material finish. The flat vector identity is a companion interpretation of the same ring-and-tail concept, not an exact automatic tracing of that raster artwork.
''')

put('Source/IMAGE-PROMPT.txt','''Built-in image generation; new artwork; transparent background requested. One refined macOS app icon, straight-on, centered on transparent square. Charcoal rounded-square tile with a luminous mint Q-shaped usage gauge: broad circular ring, subtle upper-right separation, short lower-right diagonal tail. Soft mint-to-teal material, restrained depth, clean highlights, strong negative space. No text, numerals, external shadow, mockup scene, watermark, or decorations. Original generated PNG is preserved under AppIcon/Quota-AppIcon-Source.png. Other PNG sizes are format exports, not retouched artwork. Tiny app-icon slots use the separately authored optical vector source.
''')
print('Core vector, branding, states, tokens and source files created.')
