import fs from 'node:fs'
import {join} from 'node:path'
import {fileURLToPath} from 'node:url'
import assert from 'node:assert/strict'
import fengari from 'fengari'
const {lua,lauxlib,lualib,to_luastring:bytes,to_jsstring:str}=fengari
const dir=fileURLToPath(new URL('../',import.meta.url))
const project=process.env.COAST_PROJECT||join(dir,'_no_installed_project_')
const exported=join(dir,'Import','ServiceNodes')
const text=p=>fs.readFileSync(p,'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n')
const relative='StartPlayer/StarterPlayerScripts/CoastUI.lua'
const source=[text(join(dir,'CoastUI.lua')),text(join(dir,'UIAssets.lua')),text(join(dir,'Battle.lua'))].join('\n')
const installed=join(project,'data','scriptFiles','game',relative)
const serverPath='ServerScriptService/CoastPractice.lua'
const serverSource=text(join(dir,'CoastPractice.lua'))
const liveServer=join(project,'data','scriptFiles','game',serverPath)
const projectMatch=!!process.env.COAST_PROJECT&&fs.existsSync(installed)&&source===text(installed)&&fs.existsSync(liveServer)&&text(liveServer)===serverSource
const exportMatch=source===text(join(exported,relative))&&text(join(exported,serverPath))===serverSource
const fixture=[],seen=new Set(),images=new Set()
let outlinedButtons=0
function checkButton(folder,key){
  const props=file=>Object.assign({},...JSON.parse(text(file+'.json')).reflex)
  const p=join(folder,key)
  const front=props(join(p,'Skin'))
  assert(front.Icon.startsWith('sandboxId://Story/')&&!front.IsTouchEventBlocked&&front.ClickPass,p)
  assert(![join(p,'Edge.json'),p+'Rim.json',p+'Plate.json'].some(f=>fs.existsSync(f)),p+' legacy layers')
  outlinedButtons++
}
function tree(folder,obj,top=false){
  const idx=join(folder,'childrenIndex')
  if(!fs.existsSync(idx))return
  for(const line of text(idx).trim().split('\n').filter(Boolean)){
    const [id,key]=line.split(';')
    if(top&&!['CoastHUD','DefaultUIMain','TouchUIMain','LoadingUIMain'].includes(key))continue
    assert.match(key,/^[a-zA-Z0-9_]+$/)
    const node=JSON.parse(text(join(folder,key+'.json')))
    assert(String(node.NodeId)===id&&!seen.has(id),'Invalid node '+key)
    seen.add(id)
    const props=Object.assign({},...node.reflex)
    if(obj.startsWith('root["CoastHUD"]')){
      if(node.ClassType==='UIButton')checkButton(folder,key)
      if(node.ClassType==='UIPanel')assert(props.FillColor?.[3]===0&&!props.LineSize&&!props.Round,'Painted panel '+key)
      if(node.ClassType==='UIImage')assert(props.Icon?.startsWith('sandboxId://'),'Missing art '+key)
    }
    const dst=obj+'["'+key+'"]'
    fixture.push(dst+'=node('+(node.ClassType==='UIButton'?'"UIButton"':'"UI"')+','+(props.Visible!==false)+')')
    if(props.Size)fixture.push(dst+'.Size=Vector2.new('+props.Size.join(',')+')')
    if(/^(Rank|Unit)[0-7]$/.test(key))fixture.push(dst+'.Title='+JSON.stringify(props.Title))
    if(/^Pet(Left|Right)$/.test(key)){
      assert.equal(node.ClassType,'UIPanel')
      assert(!props.Icon&&!props.IsTouchEventBlocked&&props.FillColor[3]===0)
      fixture.push(dst+'.Position=Vector2.new('+(640+props.HRelationLength)+','+(360+props.VRelationLength)+')')
      fixture.push(dst+'.Scale=Vector2.new('+props.Scale.join(',')+')')
    }
    if(props.Icon?.startsWith('sandboxId://Story/')){
      const path=props.Icon.slice('sandboxId://'.length)
      const img=fs.readFileSync(join(dir,path))
      assert(img.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',path))),path+' export mismatch')
      if(projectMatch)assert(img.equals(fs.readFileSync(join(project,'assets','sandbox_assets',path))),path+' project mismatch')
    }
    if(props.Icon?.startsWith('sandboxId://Battle/')){
      fixture.push(dst+'.Icon='+JSON.stringify(props.Icon))
      const path=props.Icon.slice('sandboxId://'.length)
      assert.match(path,/^Battle\/(Arena|(?:Idle|Prop|FX)\/(?:Kaeya|Amber|Lisa|Barbara)_(?:[1-9]|[1-3][0-9]|4[0-8]))\.png$/)
      const img=fs.readFileSync(join(dir,path))
      assert.equal(img.subarray(1,4).toString(),'PNG')
      assert(img.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',path))),path+' export mismatch')
      if(projectMatch)assert(img.equals(fs.readFileSync(join(project,'assets','sandbox_assets',path))),path+' project mismatch')
      images.add(path)
    }
    if(!top||key==='CoastHUD')tree(join(folder,key),dst)
  }
}
tree(join(exported,'StarterGui'),'root',true)
assert.equal(outlinedButtons,15)
assert.equal((source.match(/\.Click:Connect\(/g)||[]).length,1,'Only feedback.bind may subscribe directly')
for(const path of ['Story/Tap.ogg',...['Liyue','Inazuma','Sumeru','Fontaine','Natlan','Snezhnaya'].map(k=>'Story/Regions/'+k+'.png')]){
  const file=fs.readFileSync(join(dir,path))
  assert(file.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',path))))
  if(projectMatch) assert(file.equals(fs.readFileSync(join(project,'assets','sandbox_assets',path))))
  if(path.endsWith('ogg'))assert.equal(file.toString('ascii',0,4),'OggS')
}
for(const name of ['Sheet','Result/Home',...['Score','Blue','Red','Back','Pause','Stats','Info','Effects','Feed','Speed','Clock'].map(key=>'Field/'+key)]){
  for(const ext of ['', '.json'])assert(!fs.existsSync(join(exported,'StarterGui/CoastHUD/Duel',name+ext)),name+' is obsolete')
}
assert(!source.includes('Story/Versus.png')&&!fs.existsSync(join(dir,'Import/sandbox/assets/Story/Versus.png')))
for(const name of ['Victory','Empty','Lit','Coin','Crystal']){
  const file='Story/Settlement/'+name+'.png',img=fs.readFileSync(join(dir,file))
  assert(img.equals(fs.readFileSync(join(dir,'Import/sandbox/assets',file))))
  if(projectMatch)assert(img.equals(fs.readFileSync(join(project,'assets/sandbox_assets',file))))
  assert(source.includes('{"sandboxId://'+file+'",'+img.readUInt32BE(16)+','+img.readUInt32BE(20)+'}'))
}
for(const key of ['Ribbon','Team','TierR','TierSR','TierSSR','Diluc','Jean','Venti','Klee','Xingqiu','Xiangling','Ningguang','Yaoyao','Zhongli','Hutao','Xiao','Keqing','Hall','Frame','Pyro','Hydro','Anemo','Electro','Dendro','Cryo','Geo','Kaeya','Amber','Lisa','Barbara','U1','U2','U3','U4','U5','U6','U7']){
  const file='Story/Gallery/'+key+'.png'
  const bytes=fs.readFileSync(join(dir,file))
  assert(bytes.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',file))),file+' export mismatch')
  if(projectMatch)assert(bytes.equals(fs.readFileSync(join(project,'assets','sandbox_assets',file))),file+' project mismatch')
  assert(source.includes('{"sandboxId://'+file+'",'+bytes.readUInt32BE(16)+','+bytes.readUInt32BE(20)+'}'),file)
}
for(const key of ['ArtPortOn','ArtTempleOn','ArtDisabled','Royal','RoyalGold','Voyage','Flow','Polaris','Nightfall','Ledger','Banner','Jade','Ruby','Socket','Azure','Divider','Footfall']){
  const path=join('Story',key+'.png')
  const img=fs.readFileSync(join(dir,path))
  assert(img.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',path))),path+' export mismatch')
  if(projectMatch)assert(img.equals(fs.readFileSync(join(project,'assets','sandbox_assets',path))),path+' project mismatch')
}
for (const key of [...Array.from({length:16},(_,i)=>'OldTown'+(i+1)),'Wayfinder','CompassBack','TravelSeal','AnemoSails','DriftingClock','ExpressVista',...Array.from({length:72},(_,i)=>'Express'+String(i+1).padStart(2,'0')),'Wishlight','SunCorona','GoldFlare','RoundBloom','FirstLight','JourneyFill']){
  const file='Story/Worlds/'+key+'.png'
  const img=fs.readFileSync(join(dir,file))
  assert(source.includes('{"sandboxId://'+file+'",'+img.readUInt32BE(16)+','+img.readUInt32BE(20)+'}'),file)
}
for(const file of fs.readdirSync(join(dir,'Story','Worlds'))){
  const part=join('Story','Worlds',file)
  const bytes=fs.readFileSync(join(dir,part))
  assert(bytes.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',part))),part+' export mismatch')
  if(projectMatch)assert(bytes.equals(fs.readFileSync(join(project,'assets','sandbox_assets',part))),part+' project mismatch')
}
assert.equal(images.size,433,'Missing battle images')
for(let id=1;id<=7;id++)for(const layer of id===7?['Body','Weapon','FX']:['Body','Weapon']){
  const size=layer==='FX'?128:320, count=layer==='FX'?24:48
  const distinct=new Set()
  for(let f=1;f<=count;f++){
    const path='Battle/Troops/U'+id+layer+'_'+f+'.png'
    const img=fs.readFileSync(join(dir,path))
    assert.equal(img.subarray(1,4).toString(),'PNG')
    assert(img.readUInt32BE(16)===size&&img.readUInt32BE(20)===size&&img[25]===6,path)
    assert(img.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',path))),path+' export mismatch')
    if(projectMatch)assert(img.equals(fs.readFileSync(join(project,'assets','sandbox_assets',path))),path+' project mismatch')
    distinct.add(img.toString('base64'))
    images.add(path)
  }
  assert.equal(distinct.size,count,'Repeated frames U'+id+layer)
}
assert.equal(images.size,1129)
for(let i=1;i<=7;i++)for(const layer of ['Body','Weapon','FX']){
  const distinct=new Set()
  for(let f=1;f<=21;f++){
    const path='Battle/Troops/Basic/U'+i+layer+'_'+f+'.png'
    const img=fs.readFileSync(join(dir,path))
    assert.equal(img.subarray(1,4).toString(),'PNG')
    assert(img.readUInt32BE(16)===480&&img.readUInt32BE(20)===384&&img[25]===6,path)
    assert(img.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',path))),path+' export mismatch')
    if(projectMatch)assert(img.equals(fs.readFileSync(join(project,'assets','sandbox_assets',path))),path+' project mismatch')
    distinct.add(img.toString('base64'))
    images.add(path)
  }
  assert(distinct.size>=20,'Repeated basic frames U'+i+layer+' '+distinct.size)
}
assert.equal(images.size,1570)
function verifySequence(name,count,w,h,folder="Combat"){
  const distinct=new Set()
  for(let i=1;i<=count;i++){
    const path='Battle/'+folder+'/'+name+'_'+i+'.png'
    const img=fs.readFileSync(join(dir,path))
    assert.equal(img.subarray(1,4).toString(),'PNG')
    assert(img.readUInt32BE(16)===w&&img.readUInt32BE(20)===h&&img[25]===6,path)
    assert(img.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',path))),path+' export mismatch')
    if(projectMatch)assert(img.equals(fs.readFileSync(join(project,'assets','sandbox_assets',path))),path+' project mismatch')
    images.add(path)
    distinct.add(img.toString('base64'))
  }
  assert(distinct.size>=(count==21?14:folder==="Ultimate"&&count===24?20:count),name+' duplicate frames '+distinct.size)
}
for(const name of ['Kaeya','Amber','Lisa','Barbara']){
  for(const layer of name==='Barbara'?['Body','FX']:['Body','Weapon','FX'])verifySequence(name+layer,21,480,384)
}
for(const type of ['Frost','Flame','Volt','Tide','Leaf','Bullet','Mend']){
  if(type!=='Mend')verifySequence(type+'Shot',8,192,96)
  verifySequence(type+'Hit',10,192,192)
}
verifySequence('PaimonIdle',48,256,256,'Pets')
verifySequence('PaimonFX',24,128,128,'Pets')
assert.equal(images.size,1991)
for(const name of ["Kaeya","Amber","Lisa","Barbara","U1","U2","U3","U4","U5","U6","U7"]){
 const [w,h]=name.startsWith('U')?[280,280]:[320,256]
 verifySequence(name+'Body',24,w,h,'Ultimate')
 if(name!=='Barbara')verifySequence(name+'Weapon',24,w,h,'Ultimate')
 verifySequence(name+'FX',9,256,name==='Kaeya'?128:256,'Ultimate')
 if(name==='Kaeya')verifySequence('KaeyaFront',9,256,128,'Ultimate')
}
for(const extra of ['Downpour','Lantern'])verifySequence(extra+'FX',9,256,256,'Ultimate')
verifySequence('Icicle',1,192,64,'Ultimate')
verifySequence('Bolt',1,384,128,'Ultimate')
for(const [name,[w,h]] of Object.entries({"Focus":[320,82],"WardShell":[320,320],"Orbit":[448,160],"Glacier":[256,112],"IceStrike":[320,288],"Bulwark":[288,224],"StoneWard":[288,144],"Fracture":[288,288]})){
 const parts=["Focus","Orbit","WardShell","Bulwark","StoneWard"].includes(name)?2:1
 verifySequence(name,parts,w,h/parts,'Auras')
}
assert.equal(images.size,2636)
for(const e of ['Pyro','Hydro','Anemo','Electro','Dendro','Cryo','Geo'])verifySequence(e,1,960,200,'CutIn')
for(const n of ['Kaeya','Amber','Lisa','Barbara','U1','U2','U3','U4','U5','U6','U7'])verifySequence(n,3,320,272,'CutIn')
assert.equal(images.size,2676)
for(let i=1;i<=15;i++)verifySequence('M'+i,4,384,384,'Hilichurls')
for(let i=1;i<=8;i++){
  verifySequence('Mob'+i+'Shot',1,192,96,'Hilichurls')
  verifySequence('Mob'+i+'Hit',1,192,192,'Hilichurls')
}
assert.equal(images.size,2752)
for(const key of ['Diluc','Jean','Venti','Klee','Xingqiu','Xiangling','Ningguang','Yaoyao','Zhongli','Hutao','Xiao','Keqing']){
  verifySequence(key,4,320,320,'Idle')
  verifySequence(key,3,320,272,'CutIn')
  verifySequence(key+'Body',4,480,384)
  verifySequence(key+'Body',8,320,256,'Ultimate')
  verifySequence(key+'FX',4,256,256,'Ultimate')
  verifySequence(key+'Hit',3,192,192)
  verifySequence(key+(['Klee','Venti','Ningguang','Yaoyao'].includes(key)?'Shot':'Slash'),1,192,['Venti','Ningguang'].includes(key)?96:192)
}
assert.equal(images.size,3076)
for(const key of ['dawn','breeze','vortex','sparks','meteor','spirit','mask','thunder'])verifySequence(key,8,320,320,'Radiance')
for(const [key,size] of Object.entries({Star:96,Ray:256}))verifySequence(key,1,size,size,'Radiance')
assert.equal(images.size,3142)
for (const base of [dir,join(dir,'Import/sandbox/assets')]) {
  const files=fs.readdirSync(join(base,'Battle/Radiance')).filter(f=>f.endsWith('.png'))
  assert.equal(files.length,66,'Unexpected files in '+base+'/Battle/Radiance')
}
let sounds=0
for(const name of ['Kaeya','Amber','Lisa','Barbara','Diluc','Jean','Venti','Klee','Xingqiu','Xiangling','Ningguang','Yaoyao','Zhongli','Hutao','Xiao','Keqing']){
  for(const cue of ['Voice','VoiceFast']){
    const p='Battle/Audio/'+name+'_'+cue+'.ogg', b=fs.readFileSync(join(dir,p))
    assert(b.subarray(0,4).toString()==='OggS'&&b.includes(Buffer.from('vorbis')),p)
    assert(b.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',p))),p+' export mismatch')
    if(projectMatch)assert(b.equals(fs.readFileSync(join(project,'assets','sandbox_assets',p))),p+' project mismatch')
    sounds++
  }
}
for(const name of ['Kaeya','Amber','Lisa','Barbara','U1','U2','U3','U4','U5','U6','U7']){
  for(const cue of ['Attack','Hit','Burst','Fast']){
    const p='Battle/Audio/'+name+'_'+cue+'.ogg', b=fs.readFileSync(join(dir,p))
    assert(b.subarray(0,4).toString()==='OggS'&&b.includes(Buffer.from('vorbis')),p)
    assert(b.equals(fs.readFileSync(join(dir,'Import','sandbox','assets',p))),p+' export mismatch')
    if(projectMatch)assert(b.equals(fs.readFileSync(join(project,'assets','sandbox_assets',p))),p+' project mismatch')
    sounds++
  }
}
for(const base of [dir,join(dir,'Import','sandbox','assets'),...(projectMatch?[join(project,'assets','sandbox_assets')]:[])]) {
  const files=fs.readdirSync(join(base,'Battle'),{recursive:true}).filter(f=>f.endsWith('.png')).map(f=>'Battle/'+f.replaceAll('\\','/'))
  assert.deepEqual(files.filter(f=>!images.has(f)),[],'Unexpected battle textures')
}
const tick=Number(process.argv[2])
const level=Number(process.argv[3]??1)
const seed=Number(process.argv[4]??1234)
assert([1,100,10000,100000].includes(level)&&Number.isInteger(seed)&&seed>0&&seed<2147483647)
assert(Number.isInteger(tick)&&tick>=0&&tick<=1200)
const code='local sampleTick,sampleLevel,sampleSeed='+[tick,level,seed].join(',')+'\n'+text(join(dir,'mcp','scenario.lua'))
  .replace('-- PRACTICE_SERVER',()=>serverSource.replace('local fullRoster={}', 'local fullRoster={[900001]=true}'))
  .replace('-- NODES',()=>fixture.join('\n')).replace('-- GAME',()=>source)
const L=lauxlib.luaL_newstate()
for(const [name,fn] of [['_G','base'],['math','math'],['string','string'],['table','table']]){
  lauxlib.luaL_requiref(L,bytes(name),lualib['luaopen_'+fn],1)
  lua.lua_pop(L,1)
}
for(const key of ['dofile','load','loadfile','print']){
  lua.lua_pushnil(L)
  lua.lua_setglobal(L,bytes(key))
}
if(lauxlib.luaL_dostring(L,bytes(code))!==lua.LUA_OK){
  const msg=str(lua.lua_tostring(L,-1)),line=Number(msg.match(/\]:(\d+):/)?.[1])
  throw Error(msg+' '+(code.split('\n')[line-1]||''))
}
const [event,summary,frames1,frames2,clock,phase,feed,...units]=str(lua.lua_tostring(L,-1)).split('\n')
lua.lua_getglobal(L,bytes("mobReport"))
const monsterEncounters=str(lua.lua_tostring(L,-1)).trim().split('\n')
assert.equal(monsterEncounters.length,4)
lua.lua_close(L)
const result=event.match(/^\[Battle\] result (.+) (\d+) (\d+):(\d+)$/)
assert(result&&Number(result[2])<=Number(frames1)&&(frames1-result[2])%22===0,'Unexpected battle result')
const report={mode:'lua-simulation',projectMatch,exportMatch,checkedNodes:seen.size,images:images.size,sounds,
  level,seed,monsterEncounters,checks:['pet-opening-both','pet-opening-freeze','pet-opening-single','pet-opening-none','pet-opening-skip','pet-opening-cd','melee-contact','melee-mirror','status-on-hit','status-fade-stack','status-skip','practice-drag','practice-scroll','practice-swap','practice-both-sides','practice-pets','practice-cloud-restore','practice-skip-retry','practice-timeout','practice-invalid','practice-user-isolation','story-stars-0-3','zero-repeat','one-to-three','lower-repeat','earned-reload','next-return','last-stage','no-pay-on-failure','save-error','win-layout','C-15-growth','C-four-encounters','C-no-energy','C-restored-tracks','C-no-cast-resources','C-ranged-release','C-skip','skip-outcome','skip-final-state','skip-once','skip-story','home-only-exit','minimal-hud','corner-speed','audio-roster','audio-frozen','audio-timing','audio-cleanup','main-load',...(level===1?['main-load-retry']:[]),'world-completion','stage-gate','stage-stars','stage-scroll-1000','stage-zero-star-unlock','win-equal-buttons','world-breath','world-particles','express-72','express-locked','world-halo','world-tiles','teyvat-motion','world-tap','world-wrap','card-drag','world-swipe','world-fade','responsive-layout','image-buttons','transparent-layout-only','leader-avatar','guild-level-gate','story-stage','story-return','seven-recruits','troop-body-weapon-48','troop-fx-24','gunner-strike','shield-absorption','shield-refresh-expiry','cryo-self-shield-lane-reset','original-home','restore-starters','showcase','idle-48','props-48','fx-24','home','start','actor-stats','growth','back','no-battle-sheet','cutin-replace','cutin-hold','cast-rate-lock','settlement','retry','2x','return-home','exit-callback'],
  summary,verdict:result[1],gameSeconds:Number(result[2])/20,presentationSeconds:(frames1-result[2])/20,casts:(frames1-result[2])/22,frames1x:Number(frames1),frames2x:Number(frames2),
  snapshot:{tick:Math.min(tick,Number(result[2])),clock,phase,feed,barWidth:112,units:units.map((line,i)=>{
    const [name,hp,energy]=line.split('|')
    return {team:i<4?'潮汐队':'暮影队',name,hpWidth:Number(hp),energyWidth:Number(energy)}
  })}}
report.checks.push('startup-idle-first-38','team-pet','team-swap','team-vacancy','tier-frames','unified-back','gallery-23','liyue-8-casts','liyue-skip','liyue-stone','liyue-fields','liyue-cloud','swords-cooldown','hutao-healing','xiao-hp-floor','radish-lowest','jade-retarget','gallery-filter-combined','gallery-no-results','gallery-no-playback','account-roster','account-isolation','ssr-lock','ssr-frames','ssr-mirror','ssr-simultaneous','ssr-pulses','ssr-skip','gallery-elements-7','gallery-base-level','gallery-idle-48','gallery-fx-24','gallery-lock','gallery-8-stats','gallery-tap-drag','gallery-resize','gallery-unlock','cast-stop-time','cast-handoff','cast-pause','cast-cleanup','icicle-orbit','lightning-lantern','party-song','skill-targets','follow-shield','ice-strikes','guard-armor','effect-expiry','depth-crossing','split-rings','priority-taunt','same-lane-vs-row')
if(level===1) report.checks.push('gallery-auto-idle-8','full-energy-same-tick','basic-resume','full-hp-healers','vortex-all','vortex-absorb-transfer','skip-mid-cast','skip-mid-2x','skill-timing-15x60s','eight-simultaneous-casts','shuffle-order')
report.checks.push('cutin-side','cutin-portrait-3','cutin-wave-9','cutin-cleanup','simultaneous-ko','heal-threshold','skill-11','skill-fx','clash-heal-shield','class-stats','rarity-once','all-11-growth','paimon-idle-48','paimon-stars-24','paimon-charge','paimon-mirror','pet-slots','pet-active-cd','pet-passive','pet-restart','pet-empty','mirror-all-11','mirror-shots','head-bars','loading-screen','lineup-assets','all-skill-predraw','cast-node-pairs','hold-late-body-gear','warm-cache-skip','evicted-front-frame','cache-recheck','late-textures','failed-retry','stale-callback','size-fallback','sr-attacks','shot-8','impact-10','aoe-hits','projectile-cleanup','heal-ward','basic-21','basic-projectile-release','basic-impact','basic-recover')
report.checks.push('stone-grayscale','stone-frozen-gear','stone-restore','pet-toggle-both','pet-dual-save','pet-dual-bonus','voice-actor','voice-tail','voice-fast','voice-cleanup')
if(level===1)report.checks.push('ssr-radiance-preload','eight-cast-light-isolation','ssr-camera-resize','ssr-skip-restore-2x')
console.log(JSON.stringify(report))
