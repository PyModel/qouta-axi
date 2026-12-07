const path=require('node:path');
const sharp=require('sharp');
const root=path.resolve(__dirname,'..');
async function main(){
 const files=[['Preview/Quota-Asset-Overview',1600,1320],['Marketing/Quota-Social-Card',1200,630],['Marketing/Quota-Wide-Banner',2400,1200],['Marketing/Quota-DMG-Background',660,420]];
 for(const [name,w,h] of files){await sharp(path.join(root,name+'.svg'),{density:96}).resize(w,h).png().toFile(path.join(root,name+'.png'));}
 await sharp(path.join(root,'Marketing/Quota-DMG-Background.svg'),{density:192}).resize(1320,840).png().toFile(path.join(root,'Marketing/Quota-DMG-Background@2x.png'));
 console.log('Presentation PNGs rendered.');
}
main().catch(e=>{console.error(e);process.exit(1)});
