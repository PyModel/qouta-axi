/* Run after the SVG builders. Requires Node.js, sharp, and Inkscape on PATH. */
const fs = require('node:fs/promises');
const path = require('node:path');
const { promisify } = require('node:util');
const execFile = promisify(require('node:child_process').execFile);
const sharp = require('sharp');
const root = path.resolve(__dirname,'..');
const catalog = path.join(root,'Xcode/QuotaAssets.xcassets');
const info = {author:'xcode',version:1};
const full = p => path.join(root,p);

async function write(p,bytes) { await fs.mkdir(path.dirname(p),{recursive:true});await fs.writeFile(p,bytes); }
async function json(p,obj) { await write(p,JSON.stringify(obj,null,2)+'\n'); }
async function render(source,dest,width,height=width) {
  await fs.mkdir(path.dirname(dest),{recursive:true});
  await sharp(source,{density:288}).resize(width,height,{fit:'contain'}).png().toFile(dest);
}
async function pdf(source,dest,points) {
  await fs.mkdir(path.dirname(dest),{recursive:true});
  let sourcePath=source;
  if(points) {
    const original=await fs.readFile(source,'utf8');
    const adjusted=original.replace(/width="[^"]+"/,`width="${points}pt"`).replace(/height="[^"]+"/,`height="${points}pt"`);
    sourcePath=dest+'.source.svg';
    await write(sourcePath,adjusted);
  }
  try { await execFile('inkscape',[sourcePath,'--export-type=pdf','--export-text-to-path','--export-area-page',`--export-filename=${dest}`],{maxBuffer:1024*1024}); }
  finally { if(points) await fs.unlink(sourcePath); }
}
async function template(source,name,size,exportFolder) {
  const base=full(exportFolder);
  const destPDF=path.join(base,'pdf',name+'.pdf');
  await pdf(source,destPDF,size);
  await render(source,path.join(base,'png',name+'.png'),size);
  await render(source,path.join(base,'png',name+'@2x.png'),size*2);
  const set=path.join(catalog,name+'.imageset');
  await write(path.join(set,name+'.pdf'),await fs.readFile(destPDF));
  await json(path.join(set,'Contents.json'),{images:[{idiom:'universal',filename:name+'.pdf'}],info,properties:{'preserves-vector-representation':true,'template-rendering-intent':'template'}});
}
async function pool(items,fn) {
  let cursor=0;
  await Promise.all(Array.from({length:4},async()=>{while(cursor<items.length){const i=cursor++;await fn(items[i]);}}));
}
function icnsChunk(type,data){const h=Buffer.alloc(8);h.write(type,0,'ascii');h.writeUInt32BE(data.length+8,4);return Buffer.concat([h,data]);}

async function main() {
 const master=full('AppIcon/Quota-AppIcon-Source.png');
 const optical=full('AppIcon/Quota-AppIcon-Optical.svg');
 const slots=[16,32,128,256,512].flatMap(size=>[1,2].map(scale=>({size,scale,pixels:size*scale,filename:`icon_${size}x${size}${scale===2?'@2x':''}.png`})));
 const entries=[];
 for(const slot of slots){
   // The optical vector improves the 16pt and 32pt representations at both scales.
   const source=slot.size<=32 ? optical : master;
   const target=full('AppIcon/Quota.iconset/'+slot.filename);
   await render(source,target,slot.pixels);
   await write(path.join(catalog,'AppIcon.appiconset',slot.filename),await fs.readFile(target));
   entries.push({idiom:'mac',size:`${slot.size}x${slot.size}`,scale:`${slot.scale}x`,filename:slot.filename});
 }
 await json(path.join(catalog,'AppIcon.appiconset/Contents.json'),{images:entries,info});
 for(const pixels of [64,128,256,512,1024]) await render(master,full(`AppIcon/Quota-AppIcon-${pixels}.png`),pixels);
 const codes=[['icp4','icon_16x16.png'],['icp5','icon_32x32.png'],['icp6','icon_32x32@2x.png'],['ic07','icon_128x128.png'],['ic08','icon_256x256.png'],['ic09','icon_512x512.png'],['ic10','icon_512x512@2x.png'],['ic11','icon_16x16@2x.png'],['ic12','icon_32x32@2x.png'],['ic13','icon_128x128@2x.png'],['ic14','icon_256x256@2x.png']];
 const chunks=[];
 for(const [code,file] of codes) chunks.push(icnsChunk(code,await fs.readFile(full('AppIcon/Quota.iconset/'+file))));
 const container=Buffer.concat(chunks);const head=Buffer.alloc(8);head.write('icns',0,'ascii');head.writeUInt32BE(container.length+8,4);
 await write(full('AppIcon/Quota.icns'),Buffer.concat([head,container]));
 console.log('App icons: standard ten slots, optical tiny sizes, PNG exports, ICNS container.');

 const states=JSON.parse(await fs.readFile(full('MenuBar/states.json'),'utf8'));
 await pool(states,state=>template(full(`MenuBar/svg/${state.asset_name}.svg`),state.asset_name,18,'MenuBar'));
 console.log('Menu bar: eight vector PDFs at 18 pt, 1x/2x PNGs, template image sets.');
 const ui=(await fs.readdir(full('UI'))).filter(x=>x.endsWith('.svg'));
 const uiMapping=[];
 await pool(ui,async file=>{
   const name='QuotaUI'+path.basename(file,'.svg').split('-').map(s=>s[0].toUpperCase()+s.slice(1)).join('');
   await template(full('UI/'+file),name,24,'UI');uiMapping.push({file,asset_name:name});
 });
 await json(full('UI/xcode-names.json'),uiMapping.sort((a,b)=>a.asset_name.localeCompare(b.asset_name)));
 console.log(`Interface icons: ${ui.length} template vectors, PDFs, PNGs and Xcode image sets.`);

 const concepts=['connect-provider','no-usage','all-clear','connection-lost'];
 for(const concept of concepts){
  const name='QuotaIllustration'+concept.split('-').map(s=>s[0].toUpperCase()+s.slice(1)).join('');
  const images=[];
  for(const appearance of ['light','dark'])for(const scale of [1,2]){
   const filename=`${concept}-${appearance}${scale===2?'@2x':''}.png`;
   const source=full(`Illustrations/${concept}-${appearance}.svg`);
   const dest=full(`Illustrations/png/${filename}`);
   await render(source,dest,320*scale,240*scale);
   await write(path.join(catalog,name+'.imageset',filename),await fs.readFile(dest));
   const item={idiom:'universal',filename,scale:`${scale}x`};
   if(appearance==='dark')item.appearances=[{appearance:'luminosity',value:'dark'}];
   images.push(item);
  }
  await json(path.join(catalog,name+'.imageset','Contents.json'),{images,info,properties:{'template-rendering-intent':'original'}});
 }
 const brand=(await fs.readdir(full('Brand'))).filter(x=>x.endsWith('.svg'));
 for(const file of brand){
  const source=full('Brand/'+file);
  const isWord=file.includes('Wordmark');
  await render(source,full('Brand/png/'+file.replace('.svg','.png')),isWord?1008:512,isWord?312:512);
  await pdf(source,full('Brand/pdf/'+file.replace('.svg','.pdf')));
 }
 for(const kind of ['Mark','Wordmark']){
   const name='QuotaBrand'+kind;
   const images=[];
   for(const [variant,appearance] of [['Ink',null],['White','dark']]){
     const filename=`Quota-${kind}-${variant}.pdf`;
     await write(path.join(catalog,name+'.imageset',filename),await fs.readFile(full('Brand/pdf/'+filename)));
     const item={idiom:'universal',filename};
     if(appearance)item.appearances=[{appearance:'luminosity',value:appearance}];
     images.push(item);
   }
   await json(path.join(catalog,name+'.imageset','Contents.json'),{images,info,properties:{'preserves-vector-representation':true,'template-rendering-intent':'original'}});
 }
 const badge=[];
 for(const scale of [1,2]){
   const filename=`QuotaAppBadge${scale===2?'@2x':''}.png`;
   await write(path.join(catalog,'QuotaAppBadge.imageset',filename),await fs.readFile(full(`AppIcon/Quota-AppIcon-${128*scale}.png`)));
   badge.push({idiom:'universal',filename,scale:`${scale}x`});
 }
 await json(path.join(catalog,'QuotaAppBadge.imageset/Contents.json'),{images:badge,info,properties:{'template-rendering-intent':'original'}});
 console.log('Illustrations and brand exports completed.');
}
main().catch(error=>{console.error(error);process.exit(1)});
