from pathlib import Path
import json, re, xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT/'UI'
ILL = ROOT/'Illustrations'
for p in (UI, ILL): p.mkdir(parents=True, exist_ok=True)

icons = {
'dashboard': ('Dashboard', '<rect x="3" y="3" width="7" height="7" rx="2"/><rect x="14" y="3" width="7" height="11" rx="2"/><rect x="3" y="14" width="7" height="7" rx="2"/><rect x="14" y="18" width="7" height="3" rx="1.5"/>'),
'gauge': ('Usage overview', '<path d="M5.05 18.2a8.5 8.5 0 1 1 13.9 0"/><path d="m12 12 4.2-4.2"/><circle cx="12" cy="12" r="1.5"/><path d="M6 18h12"/>'),
'providers': ('Connected providers', '<rect x="2.75" y="3.25" width="7.5" height="7.5" rx="2"/><rect x="13.75" y="13.25" width="7.5" height="7.5" rx="2"/><path d="M14 6.5h2.75a2.75 2.75 0 0 1 2.75 2.75v.75M10 17.5H7.25a2.75 2.75 0 0 1-2.75-2.75V14"/>'),
'account': ('Account', '<circle cx="12" cy="8" r="3.5"/><path d="M4.5 20v-1.25a5.25 5.25 0 0 1 5.25-5.25h4.5a5.25 5.25 0 0 1 5.25 5.25V20"/>'),
'settings': ('Settings', '<path d="m9.7 3-.65 2.2-2 .95-2.15-.55-2 3.45 1.5 1.65v2.6L2.9 14.95l2 3.45 2.15-.55 2 .95.65 2.2h4.6l.65-2.2 2-.95 2.15.55 2-3.45-1.5-1.65v-2.6l1.5-1.65-2-3.45-2.15.55-2-.95L14.3 3Z"/><circle cx="12" cy="12" r="3.2"/>'),
'refresh': ('Refresh usage', '<path d="M20 9a8.25 8.25 0 0 0-14.1-3.1L3 9m0-5v5h5M4 15a8.25 8.25 0 0 0 14.1 3.1L21 15m0 5v-5h-5"/>'),
'bell': ('Notifications', '<path d="M5 17h14l-1.8-2.5V10a5.2 5.2 0 0 0-10.4 0v4.5L5 17ZM10 20a2.3 2.3 0 0 0 4 0M12 3v1.75"/>'),
'bell-off': ('Notifications off', '<path d="M9.7 5.3a5.2 5.2 0 0 1 7.5 4.7v3.2M6.9 8.9v5.6L5 17h11M10 20a2.3 2.3 0 0 0 4 0M12 3v1.75M3 3l18 18"/>'),
'clock': ('Reset time', '<circle cx="12" cy="12" r="8.5"/><path d="M12 6.75V12l3.5 2"/>'),
'calendar': ('Schedule', '<rect x="3.5" y="5" width="17" height="16" rx="2.75"/><path d="M7.5 3v4M16.5 3v4M3.5 10h17M7.5 14h2M14.5 14h2M7.5 17.5h2"/>'),
'history': ('Usage history', '<path d="M3 11a8.5 8.5 0 1 1 2.5 7M3 4.5V11h6"/><path d="M12 7v5l3.25 2"/>'),
'chart': ('Usage chart', '<path d="M3.5 3.5v17h17M7.5 16V11M12 16V7M16.5 16v-3.5"/>'),
'link': ('Connect', '<path d="m9.2 7.1 2.5-2.5a5 5 0 0 1 7.1 7.1l-2.5 2.5M14.8 16.9l-2.5 2.5a5 5 0 0 1-7.1-7.1l2.5-2.5M8.8 15.2l6.4-6.4"/>'),
'unlink': ('Disconnect', '<path d="m14 5 1-1a4.25 4.25 0 0 1 6 6l-1 1M10 19l-1 1a4.25 4.25 0 0 1-6-6l1-1M9.5 14.5l5-5M4 4l3.5 3.5M16.5 16.5 20 20M10.5 2.5v3M2.5 10.5h3M18.5 13.5h3M13.5 18.5v3"/>'),
'lock': ('Security', '<rect x="4.5" y="10" width="15" height="11" rx="2.5"/><path d="M7.5 10V7.25a4.5 4.5 0 0 1 9 0V10M12 14v3"/>'),
'privacy': ('Privacy', '<path d="M12 2.75c2.2 1.65 4.65 2.5 7.5 2.75V12c0 4.4-3.15 7.5-7.5 9.25C7.65 19.5 4.5 16.4 4.5 12V5.5c2.85-.25 5.3-1.1 7.5-2.75Z"/><path d="m8.5 11.75 2.25 2.5 4.75-5"/>'),
'key': ('Access key', '<circle cx="7.5" cy="8.5" r="4.75"/><path d="m11 12 8.5 8.5M16 17l2.5-2.5M18.5 19.5 21 17"/>'),
'search': ('Search', '<circle cx="10.5" cy="10.5" r="6.75"/><path d="m15.5 15.5 5 5"/>'),
'info': ('Information', '<circle cx="12" cy="12" r="8.5"/><path d="M12 11v6"/><circle cx="12" cy="7.5" r=".8" fill="#000" stroke="none"/>'),
'warning': ('Attention required', '<path d="m13.8 4.1 7.2 12.5a2.1 2.1 0 0 1-1.8 3.15H4.8A2.1 2.1 0 0 1 3 16.6l7.2-12.5a2.08 2.08 0 0 1 3.6 0Z"/><path d="M12 8.5v4.75"/><circle cx="12" cy="16.5" r=".8" fill="#000" stroke="none"/>'),
'check': ('Completed', '<path d="m4.5 12 5 5L20 6.5"/>'),
'close': ('Close', '<path d="m5.5 5.5 13 13M18.5 5.5l-13 13"/>'),
'add': ('Add', '<path d="M12 4v16M4 12h16"/>'),
'remove': ('Remove', '<path d="M4 12h16"/>'),
'external-link': ('Open in browser', '<path d="M13.5 3.5h7v7M20 4 11 13M10 5H6.25A2.75 2.75 0 0 0 3.5 7.75v10A2.75 2.75 0 0 0 6.25 20.5h10A2.75 2.75 0 0 0 19 17.75V14"/>'),
'chevron-left': ('Previous', '<path d="m14.5 5-7 7 7 7"/>'),
'chevron-right': ('Next', '<path d="m9.5 5 7 7-7 7"/>'),
'chevron-up': ('Expand upward', '<path d="m5 14.5 7-7 7 7"/>'),
'chevron-down': ('Expand downward', '<path d="m5 9.5 7 7 7-7"/>'),
'pause': ('Pause updates', '<rect x="5.5" y="4" width="4" height="16" rx="1.3"/><rect x="14.5" y="4" width="4" height="16" rx="1.3"/>'),
'play': ('Resume updates', '<path d="M7.25 4.25v15.5L20 12 7.25 4.25Z"/>'),
'offline': ('Offline', '<path d="M3.25 8.1a14.75 14.75 0 0 1 3.5-2M10.4 4.8a14.75 14.75 0 0 1 10.35 3.3M6.4 11.5a9.1 9.1 0 0 1 3.6-1.65M13.4 9.7a9.1 9.1 0 0 1 4.2 1.8M9.5 15a4 4 0 0 1 4.6-.25M3 3l18 18"/><circle cx="12" cy="18.5" r="1" fill="#000" stroke="none"/>'),
'download': ('Download', '<path d="M12 3v12m-4-4 4 4 4-4M4 15v4a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-4"/>'),
'copy': ('Copy', '<rect x="8" y="8" width="13" height="13" rx="2.5"/><path d="M16 8V5.5A2.5 2.5 0 0 0 13.5 3h-8A2.5 2.5 0 0 0 3 5.5v8A2.5 2.5 0 0 0 5.5 16H8"/>'),
'quit': ('Quit Quota', '<path d="M12 3v8M7 5.8a8 8 0 1 0 10 0"/>'),
'sliders': ('Preferences', '<path d="M4 6h3M11 6h9M4 12h9M17 12h3M4 18h3M11 18h9"/><circle cx="9" cy="6" r="2"/><circle cx="15" cy="12" r="2"/><circle cx="9" cy="18" r="2"/>')
}

manifest=[]
for name,(title,body) in icons.items():
 svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" role="img" aria-labelledby="title"><title id="title">{title}</title><g fill="none" stroke="#000000" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">{body}</g></svg>\n'''
 (UI/f'{name}.svg').write_text(svg)
 manifest.append({'file':f'{name}.svg','title':title,'accessibility_label':title,'view_box':'0 0 24 24','width_pt':24,'height_pt':24,'stroke_width':1.75,'rendering':'template','source':'original custom geometry'})
(UI/'manifest.json').write_text(json.dumps({'collection':'Quota Interface Icons','count':len(manifest),'license_note':'Original artwork created for this Quota asset kit. No third-party icon pack or provider trademarks included.','icons':manifest},indent=2)+'\n')
(UI/'README.md').write_text('''# Quota interface icons\n\n36 original 24 × 24 SVG line icons, with a consistent 1.75 px round stroke. Artwork is black with transparent backgrounds for native template rendering.\n\nUse 20–24 pt in controls and inspectors. Menu bar icons belong to the separate MenuBar folder. Do not simply substitute these 24 pt controls for the optically adjusted menu bar templates.\n\nSet a meaningful accessibility label on the enclosing control, using the manifest label as a starting point. Hide decorative copies from assistive technology. Runtime labels should reflect the actual action and state.\n\nThe SVG `<title>` is for browser use; native AppKit and SwiftUI controls still need accessibility labels.\n''')

palette = {
'light': {'card':'#FFFFFF','cardAlt':'#EEF4F0','line':'#D7E2DB','ink':'#21382E','muted':'#91A89B','halo':'#EEF6F1','mint':'#34DDB1','mintSoft':'#D6F5E7','mintInk':'#147655','shadow':'#DAE8DF','amber':'#BC832F'},
'dark': {'card':'#1C2723','cardAlt':'#25352D','line':'#3A4D42','ink':'#E5F2E9','muted':'#81988A','halo':'#17241D','mint':'#34DDB1','mintSoft':'#234B3C','mintInk':'#9AF0CC','shadow':'#112019','amber':'#E7B567'}
}

def svgframe(title, body):
 return f'<svg xmlns="http://www.w3.org/2000/svg" width="320" height="240" viewBox="0 0 320 240" role="img" aria-labelledby="title"><title id="title">{title}</title>{body}</svg>\n'

def connect(p):
 return f'''<circle cx="160" cy="121" r="90" fill="{p['halo']}"/>
 <path d="M88 133h145" fill="none" stroke="{p['line']}" stroke-width="2" stroke-dasharray="3 6" stroke-linecap="round"/>
 <g transform="rotate(-8 95 131)"><rect x="47" y="70" width="94" height="119" rx="17" fill="{p['shadow']}"/><rect x="47" y="65" width="94" height="119" rx="17" fill="{p['card']}" stroke="{p['line']}" stroke-width="1.5"/>
 <rect x="66" y="84" width="35" height="35" rx="11" fill="{p['mintSoft']}"/><path d="M91 92a10 10 0 1 0 0 18m-1-1 6 6" fill="none" stroke="{p['mintInk']}" stroke-width="3.5" stroke-linecap="round"/>
 <rect x="66" y="137" width="53" height="5" rx="2.5" fill="{p['line']}"/><rect x="66" y="150" width="35" height="5" rx="2.5" fill="{p['line']}"/></g>
 <g transform="rotate(7 225 106)"><rect x="181" y="47" width="90" height="119" rx="17" fill="{p['shadow']}"/><rect x="181" y="42" width="90" height="119" rx="17" fill="{p['card']}" stroke="{p['line']}" stroke-width="1.5"/>
 <rect x="200" y="61" width="34" height="34" rx="10" fill="{p['cardAlt']}"/>
 <g fill="{p['muted']}"><rect x="208" y="69" width="6" height="6" rx="2"/><rect x="220" y="69" width="6" height="6" rx="2"/><rect x="208" y="81" width="6" height="6" rx="2"/><rect x="220" y="81" width="6" height="6" rx="2"/></g>
 <rect x="200" y="112" width="52" height="5" rx="2.5" fill="{p['line']}"/><rect x="200" y="125" width="32" height="5" rx="2.5" fill="{p['line']}"/></g>
 <circle cx="158" cy="132" r="28" fill="{p['mint']}" stroke="{p['card']}" stroke-width="5"/>
 <g fill="none" stroke="{p['ink']}" stroke-width="2.6" stroke-linecap="round"><path d="m155 126 3-3a6 6 0 0 1 8.5 8.5l-3 3M161 138l-3 3a6 6 0 0 1-8.5-8.5l3-3M153 137l10-10"/></g>
 <circle cx="72" cy="48" r="4" fill="{p['mint']}"/><circle cx="251" cy="191" r="5" fill="{p['line']}"/>'''

def nousage(p):
 return f'''<circle cx="160" cy="122" r="89" fill="{p['halo']}"/>
 <rect x="83" y="38" width="172" height="143" rx="19" transform="rotate(6 169 109)" fill="{p['cardAlt']}" stroke="{p['line']}" stroke-width="1.5"/>
 <rect x="65" y="55" width="186" height="149" rx="20" fill="{p['shadow']}"/>
 <rect x="65" y="50" width="186" height="149" rx="20" fill="{p['card']}" stroke="{p['line']}" stroke-width="1.5"/>
 <circle cx="88" cy="74" r="5" fill="{p['mint']}"/><rect x="103" y="71.5" width="57" height="5" rx="2.5" fill="{p['line']}"/><rect x="212" y="69" width="17" height="9" rx="4.5" fill="{p['cardAlt']}"/>
 <path d="M88 105h140M88 131h140M88 157h140" fill="none" stroke="{p['line']}" stroke-width="1" stroke-dasharray="2 5"/>
 <g fill="{p['cardAlt']}" stroke="{p['muted']}" stroke-width="1.5" stroke-dasharray="3 5"><rect x="100" y="143" width="23" height="24" rx="5"/><rect x="146" y="123" width="23" height="44" rx="5"/><rect x="192" y="103" width="23" height="64" rx="5"/></g>
 <path d="M88 172h140" fill="none" stroke="{p['line']}" stroke-width="2" stroke-linecap="round"/>
 <circle cx="247" cy="183" r="25" fill="{p['mintSoft']}" stroke="{p['card']}" stroke-width="5"/>
 <circle cx="247" cy="183" r="12" fill="none" stroke="{p['mintInk']}" stroke-width="2.2"/><path d="M247 176v7l4.5 3" fill="none" stroke="{p['mintInk']}" stroke-width="2.2" stroke-linecap="round"/>
 <circle cx="52" cy="98" r="4" fill="{p['line']}"/>'''

def allclear(p):
 return f'''<circle cx="160" cy="120" r="88" fill="{p['halo']}"/>
 <rect x="64" y="52" width="192" height="149" rx="22" fill="{p['shadow']}"/>
 <rect x="64" y="47" width="192" height="149" rx="22" fill="{p['card']}" stroke="{p['line']}" stroke-width="1.5"/>
 <rect x="83" y="66" width="43" height="5" rx="2.5" fill="{p['line']}"/><circle cx="233" cy="68" r="4" fill="{p['mint']}"/>
 <circle cx="160" cy="119" r="35" fill="none" stroke="{p['mintSoft']}" stroke-width="10"/>
 <path d="M185 94a35 35 0 1 0 9 35" fill="none" stroke="{p['mint']}" stroke-width="10" stroke-linecap="round"/>
 <path d="m146 118 9 9 20-21" fill="none" stroke="{p['mintInk']}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
 <rect x="125" y="170" width="70" height="5" rx="2.5" fill="{p['line']}"/>
 <circle cx="63" cy="167" r="18" fill="{p['mintSoft']}" stroke="{p['card']}" stroke-width="4"/>
 <path d="m57 167 4 4 8-8" fill="none" stroke="{p['mintInk']}" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
 <circle cx="265" cy="99" r="4" fill="{p['mint']}"/><circle cx="80" cy="35" r="3" fill="{p['line']}"/>'''

def lost(p):
 return f'''<circle cx="160" cy="120" r="87" fill="{p['halo']}"/>
 <rect x="68" y="53" width="184" height="144" rx="20" fill="{p['shadow']}"/>
 <rect x="68" y="48" width="184" height="144" rx="20" fill="{p['card']}" stroke="{p['line']}" stroke-width="1.5"/>
 <circle cx="91" cy="71" r="5" fill="{p['muted']}"/><rect x="105" y="68.5" width="55" height="5" rx="2.5" fill="{p['line']}"/>
 <path d="M95 142h28M198 142h26" fill="none" stroke="{p['muted']}" stroke-width="2" stroke-dasharray="3 5" stroke-linecap="round"/>
 <g transform="rotate(-12 143 125)" fill="none" stroke="{p['muted']}" stroke-width="2.7" stroke-linecap="round" stroke-linejoin="round"><path d="M126 126h18v17h-18a8.5 8.5 0 0 1 0-17ZM144 130h8M144 139h8M117.5 134.5H108"/></g>
 <g transform="rotate(12 180 125)" fill="none" stroke="{p['muted']}" stroke-width="2.7" stroke-linecap="round" stroke-linejoin="round"><path d="M177 113h15a8.5 8.5 0 0 1 0 17h-15v-17ZM177 117h-7M177 126h-7M200.5 121.5H211"/></g>
 <path d="M158 103v-7M153 111l-5-5M164 110l5-5" fill="none" stroke="{p['amber']}" stroke-width="2.3" stroke-linecap="round"/>
 <rect x="125" y="166" width="71" height="5" rx="2.5" fill="{p['line']}"/>
 <circle cx="248" cy="181" r="23" fill="{p['cardAlt']}" stroke="{p['card']}" stroke-width="5"/>
 <path d="M258 179a10.25 10.25 0 1 0-2 9M258 173v7h-7" fill="none" stroke="{p['ink']}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
 <circle cx="53" cy="89" r="4" fill="{p['line']}"/>'''

scenes = [('connect-provider','Connect a provider',connect), ('no-usage','Waiting for usage data',nousage), ('all-clear','Quota available',allclear), ('connection-lost','Connection unavailable',lost)]
illmanifest=[]
for name,title,fn in scenes:
 for appearance,p in palette.items():
  file=f'{name}-{appearance}.svg'
  (ILL/file).write_text(svgframe(title,fn(p)))
  illmanifest.append({'file':file,'title':title,'accessibility_label':title,'appearance':appearance,'view_box':'0 0 320 240','background':'transparent','contains_text':False})
(ILL/'manifest.json').write_text(json.dumps({'collection':'Quota Empty State Illustrations','count':len(illmanifest),'colors':palette,'illustrations':illmanifest},indent=2)+'\n')
(ILL/'README.md').write_text('''# Quota supporting illustrations\n\nFour original text-free vector concepts, each supplied for light and dark appearances. The 320 × 240 canvas is transparent outside the artwork.\n\n- **connect-provider:** invitation to connect the first service or account.\n- **no-usage:** pending or unavailable usage data; graph forms are intentionally dashed placeholders.\n- **all-clear:** successful connection or available capacity.\n- **connection-lost:** unavailable connection with a retry symbol.\n\nPair each illustration with real UI copy and a working action when appropriate. Decorative placement should be hidden from assistive technology; otherwise use the manifest label as a starting point. Artwork never substitutes for a textual error or success message.\n\nLight and dark palettes are intentionally explicit; select the matching asset through an Xcode image set or the current appearance. No provider trademarks or actual account data are embedded.\n''')

for path in list(UI.glob('*.svg'))+list(ILL.glob('*.svg')):
 root=ET.parse(path).getroot()
 assert root.tag.endswith('svg')
 assert 'viewBox' in root.attrib
 assert not any(n.tag.endswith('text') for n in root.iter()),path
 assert not any('href' in k for n in root.iter() for k in n.attrib),path
 assert all('NaN' not in v and 'Infinity' not in v for n in root.iter() for v in n.attrib.values()),path
print(json.dumps({'ui_icons':len(icons),'illustrations':len(illmanifest),'validated_svg_files':len(icons)+len(illmanifest),'output':str(ROOT)},indent=2))

# Rebuild presentation reference sheets from the generated source SVGs.
import subprocess, shutil
for folder in (UI, ILL): (folder/'.review').mkdir(exist_ok=True)
sheet = ['<svg xmlns="http://www.w3.org/2000/svg" width="960" height="720" viewBox="0 0 960 720"><rect width="960" height="720" fill="#F4F6F5"/>']
for i,p in enumerate(sorted(UI.glob('*.svg'))):
 x=160*(i%6); y=120*(i//6)
 body=p.read_text().split('</title>')[1].rsplit('</svg>',1)[0]
 sheet.append(f'<rect x="{x+8}" y="{y+8}" width="144" height="104" rx="12" fill="#FFFFFF"/><g transform="translate({x+56},{y+23}) scale(2)">{body}</g><text x="{x+80}" y="{y+92}" font-family="sans-serif" font-size="12" text-anchor="middle" fill="#34463E">{p.stem}</text>')
sheet.append('</svg>'); (UI/'.review'/'preview.svg').write_text(''.join(sheet))
sheet=['<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="560" viewBox="0 0 1280 560">']
for row,appearance in enumerate(['light','dark']):
 bg='#F7FAF8' if row==0 else '#101A15'; fg='#34463E' if row==0 else '#BDD2C4'
 sheet.append(f'<rect y="{row*280}" width="1280" height="280" fill="{bg}"/>')
 for col,name in enumerate(['connect-provider','no-usage','all-clear','connection-lost']):
  p=ILL/f'{name}-{appearance}.svg'; body=p.read_text().split('</title>')[1].rsplit('</svg>',1)[0]
  sheet.append(f'<g transform="translate({col*320},{row*280+2})">{body}</g><text x="{col*320+160}" y="{row*280+262}" font-family="sans-serif" font-size="13" text-anchor="middle" fill="{fg}">{name} · {appearance}</text>')
sheet.append('</svg>'); (ILL/'.review'/'preview.svg').write_text(''.join(sheet))
for folder,filename in [(UI,'interface-icon-sheet.png'),(ILL,'illustration-sheet.png')]:
 subprocess.run(['inkscape',str(folder/'.review'/'preview.svg'),'--export-type=png','--export-filename='+str(folder/filename)],check=True,capture_output=True)
 shutil.rmtree(folder/'.review')
print('Reference sheets rendered from current SVGs.')
