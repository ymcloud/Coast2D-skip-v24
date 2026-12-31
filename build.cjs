const fs = require('node:fs');
const path = require('node:path');
const join = path.join;
const src = path.resolve(__dirname,'..');
const out = join(__dirname,'Import');
const nodes = join(out,'ServiceNodes');
fs.mkdirSync(out,{recursive:true});
for(const file of ['version.json','sandboxData.json','sandbox','ServiceNodes']){
  fs.cpSync(join(src,file),join(out,file),{recursive:true});
}
const read = p => JSON.parse(fs.readFileSync(p,'utf8').replace(/^\uFEFF/,''));
const write = (p,v) => fs.writeFileSync(p,JSON.stringify(v,null,2)+'\n');
const node = name => read(join(nodes,name+'.json'));
function update(n,props) {
  for(const [key,value] of Object.entries(props)){
    const prop=n.reflex.find(p=>Object.hasOwn(p,key));
    if(prop) prop[key]=value;
    else n.reflex.push({[key]:value});
  }
  return n;
}
function patch(name,props){write(join(nodes,name+'.json'),update(node(name),props));}
const sandbox=read(join(out,'sandboxData.json'));
let cursor=Math.max(18000,sandbox.SandboxNodeIdCursor+1);
const indices=new Map();
function add(name,spec,props){
  const folder=path.dirname(name), index=join(nodes,folder,'childrenIndex');
  const file=path.basename(name);
  fs.mkdirSync(join(nodes,folder),{recursive:true});
  if(!indices.has(index)){
    const orig=join(src,'ServiceNodes',folder,'childrenIndex');
    indices.set(index,fs.existsSync(orig)?fs.readFileSync(orig,'utf8').trim().split(/\r?\n/):[]);
  }
  spec.NodeId=String(cursor++);spec.realNodeName=file;
  indices.get(index).push(spec.NodeId+';'+file);
  write(join(nodes,name+'.json'),update(spec,{Name:file,...props}));
}
function fresh(type,id){
  return {ClassID:id,ClassType:type,attribute:[],flags:0,reflex:[{Enabled:true},{SyncMode:0},{LocalSyncFlag:0},{ResourceDynamicLoad:false},{IgnoreSafeMode:false},{ResourceLoadMode:0},{Labels:[]}]};
}
const tex='sandboxId://Coast.png';
fs.copyFileSync(join(__dirname,'Coast.png'),join(out,'sandbox/assets/Coast.png'));
patch('WorkSpace/Canvas',{Visible:true,ShowGridLine:false,TextureId:tex,Color:[255,255,255,255]});
// 1.14.16's built-in keyboard script expects an actor even on a still screen.
patch('GameSetting',{WithoutCharacter:false,ShowAssetLoading:false});
patch('StartPlayer',{PCMovementMode:3,TouchMovementMode:5});
for (const template of ['PlayerActorTemplate','PlayerActorTemplate2D']){
  patch('StartPlayer/'+template,{Visible:false,EnableGravity:false,Anchored:true,CanCollide:false,CanTouch:false});
}
patch('StarterGui',{ChatFrameVisible:false,RockerZoneVisible:false});
for(const layer of ['DefaultUIMain','TouchUIMain','LoadingUIMain']){
  const root='StarterGui/'+layer;
  patch(root,{Visible:false});
  for (const f of fs.readdirSync(join(nodes,root)).filter(f=>f.endsWith('.json'))){
    patch(root+'/'+f.slice(0,-5),{Visible:false});
  }
}
const hud='StarterGui/CoastHUD';
add(hud,node('StarterGui/DefaultUIMain'),{Visible:true,RenderIndex:100});
const rect={LayoutHRelation:2,LayoutVRelation:0,Pivot:[1,0],HRelationLength:-24,VRelationLength:20,Size:[120,52],
  Visible:true,Scale:[1,1],LayoutSizeRelation:0,WidthRelationLength:10000000,HeightRelationLength:10000000,
  Active:true,Grayed:false,Locked:false,Rotation:0,LineSize:0,RenderIndex:0,ClickPass:true};
add(hud+'/Exit',node('StarterGui/DefaultUIMain/BtnExit'),{...rect,Icon:'',IconColor:[0,0,0,0],IsAutoSize:false,
  Title:'',EnableDefaultSound:false,RenderIndex:2,ClickPass:false,IsTouchEventBlocked:true});
add(hud+'/Exit/Caption',fresh('UITextLabel',151),{...rect,LayoutHRelation:1,LayoutVRelation:1,Pivot:[0.5,0.5],
  HRelationLength:0,VRelationLength:0,Size:[100,46],Title:'退出',TitleColor:[255,255,255,255],FillColor:[0,0,0,0],
  TextHAlignment:1,TextVAlignment:1,IsAutoSize:3,FontSize:23,AutoTranslator:false,Alpha:1});
const script='StartPlayer/StarterPlayerScripts/CoastUI';
add(script,fresh('LocalScript',85),{Scriptid:0,Mode:1,Luafile:''});
require('./duel.cjs')({add,node,fresh,hud,rect,patch});
fs.cpSync(join(__dirname,'Story'),join(out,'sandbox/assets/Story'),{recursive:true});
fs.cpSync(join(__dirname,'Battle'),join(out,'sandbox/assets/Battle'),{recursive:true});
// Keep the home screen hidden even while the LocalScript is starting.
for (const key of ['Entry','Guild','Exit','Coast']) patch(hud+'/'+key,{Visible:false});
const files=['Coast.png',...fs.readdirSync(join(__dirname,'Story'),{recursive:true})
  .filter(f=>f.endsWith('.png')).sort().map(f=>'Story/'+f.split(path.sep).join('/'))];
// Only the first idle frame of every layer is shared with the startup gate.
for(const folder of ['Idle','Prop','FX','Troops']){
  for(const f of fs.readdirSync(join(__dirname,'Battle',folder)).sort()){
    if(!/_1\.png$/.test(f))continue
    if(folder==='Troops'&&!/^U[1-7](Body|Weapon|FX)_/.test(f))continue
    files.push('Battle/'+folder+'/'+f)
  }
}
const records=files.map(file=>{
  const header=fs.readFileSync(join(__dirname,file))
  return '    {"sandboxId://'+file+'",'+header.readUInt32BE(16)+','+header.readUInt32BE(20)+'},'
});
fs.writeFileSync(join(__dirname,'UIAssets.lua'),'-- Generated by build.cjs\nlocal uiAssets={\n'+records.join('\n')+'\n}\n');
fs.writeFileSync(join(nodes,script+'.lua'),['CoastUI.lua','UIAssets.lua','Battle.lua'].map(f=>fs.readFileSync(join(__dirname,f),'utf8').replace(/^\uFEFF/,'')).join('\n'));
const practice='ServerScriptService/CoastPractice';
add(practice,fresh('Script',84),{Scriptid:0,Mode:1,Luafile:''});
fs.copyFileSync(join(__dirname,'CoastPractice.lua'),join(nodes,practice+'.lua'));
for(const [p,lines] of indices)fs.writeFileSync(p,lines.join('\n')+'\n');
sandbox.SandboxNodeIdCursor=cursor+1;
write(join(out,'sandboxData.json'),sandbox);
const seen=new Set();
for(const file of fs.readdirSync(nodes,{recursive:true}).filter(f=>f.endsWith('.json'))){
  const {NodeId}=read(join(nodes,file));
  if(seen.has(NodeId))throw new Error('Duplicate '+NodeId);
  seen.add(NodeId);
}
console.log(seen.size,'unique nodes');
