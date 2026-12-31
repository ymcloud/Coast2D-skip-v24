module.exports=({add,node,fresh,hud,rect,patch})=>{
const clear=[0,0,0,0],ink=[16,36,63,244],gold=[255,213,106,255],white=[255,255,248,255];
const centered={...rect,LayoutHRelation:1,LayoutVRelation:1,Pivot:[.5,.5],LineColor:clear,IsTouchEventBlocked:false};
const full={LayoutSizeRelation:3,WidthRelationLength:0,HeightRelationLength:0};
const box=(x,y,w,h,z)=>({...centered,HRelationLength:x,VRelationLength:y,Size:[w,h],RenderIndex:z});
// Panels are transform / input anchors only. All surfaces are illustrated sprites.
function panel(p,x,y,w,h,z,extra={}){
 add(p,fresh('UIPanel',602),{...box(x,y,w,h,z),FillColor:clear,...extra});return p;
}
function image(p,asset,x,y,w,h,z,extra={}){
 add(p,node('StarterGui/LoadingUIMain/bg'),{...box(x,y,w,h,z),Icon:'sandboxId://Story/'+asset+'.png',IsAutoSize:false,IsNotifyEventStop:false,ClickPass:true,...extra});return p;
}
function title(p,x,y,w,h,z,str,size=22,color=white,extra={}){
 add(p,fresh('UITextLabel',151),{...box(x,y,w,h,z),Title:str,TitleColor:color,FillColor:clear,TextHAlignment:1,TextVAlignment:1,IsAutoSize:3,FontSize:size,AutoTranslator:false,Alpha:1,...extra});
}
function button(p,x,y,w,h,z,str,accent=false,size=23){
 add(p,node('StarterGui/DefaultUIMain/BtnExit'),{...box(x,y,w,h,z+2),Icon:'',IconColor:clear,IsAutoSize:false,Title:'',EnableDefaultSound:false,ClickPass:false,IsTouchEventBlocked:true});
 if(p.includes('/Duel/'))image(p+'/Skin',accent?'ArtEnter':'Royal',0,0,w+10,h+6,0);
 title(p+'/Caption',0,0,w-14,h,2,str,size,accent?ink:white,{OutlineEnable:!accent,OutlineSize:1,OutlineColor:[5,16,35,255]});
}
patch(hud+'/Exit',{RenderIndex:402});
const home=panel(hud+'/Entry',0,220,260,82,5);
button(home+'/Fight',0,0,244,68,1,'战斗测试',true,30);
button(home+'/Show',0,78,244,54,1,'待机展示',false,24);
const scene=panel(hud+'/Duel',0,0,0,0,20,{...full,Visible:false});
add(scene+'/Sea',node('StarterGui/LoadingUIMain/bg'),{...box(0,0,0,0,0),...full,Icon:'sandboxId://Battle/Arena.png',IsAutoSize:false,IsNotifyEventStop:false});
const field=panel(scene+'/Field',0,0,1280,720,2);
image(field+'/ShowBanner','Banner',0,-311,676,74,2,{Visible:false});
// Anchor the combat HUD to the viewport independently of the centered field.
image(scene+'/ClockPlate','Royal',640,46,188,60,6,{Visible:false});
title(scene+'/Clock',640,46,144,54,7,'01:00',34,gold,{Visible:false});
button(scene+'/Speed',1180,670,146,54,10,'1 倍速',true,24);
patch(scene+'/Speed',{Visible:false});
const heroes=['Kaeya','Amber','Lisa','Barbara'];
function sequence(parent,track,i,z){
 const fx=track==='FX',size=fx?68:168;
 for(let f=1;f<=(fx?24:48);f++){
   const Icon='sandboxId://Battle/'+track+'/'+heroes[i]+'_'+f+'.png';
   add(parent+'/'+track+f,node('StarterGui/DefaultUIMain/BtnExit/icon'),{
     ...box(0,0,size,size,z),Icon,
     Visible:f===1,IsAutoSize:false
   });
 }
}
// Reuse the combat roster for both UI views.
const battleSource=require('node:fs').readFileSync(require('node:path').join(__dirname,'Battle.lua'),'utf8');
const rosterText=battleSource.split('local heroes = {')[1].split('\n}')[0];
const rows=rosterText.trim().split('\n').map(line=>JSON.parse(line.trim().replace(/^\{/,'[').replace(/\},?$/,']')));
const gradeColors={R:[127,206,255,255],SR:[224,174,255,255],SSR:gold};
if(rows.length!==JSON.parse(battleSource.match(/^local artNames=(.*)$/m)[1].replace('{','[').replace('}',']')).length||rows.some(s=>!gradeColors[s[2]]))throw Error('Invalid battle roster or rarity');
const names=rows.map(s=>s[0]);
title(field+'/ShowTitle',0,-306,580,52,8,'潮汐队    ·    待机展示',27,gold,{Visible:false});
names.slice(0,4).forEach((name,i)=>{
 image(field+'/Card'+i,'Royal',(i-1.5)*304,176,190,56,35,{Visible:false});
 title(field+'/Card'+i+'/Reserve',0,0,174,42,1,'',22,gradeColors.R,{Visible:false});
 title(field+'/Card'+i+'/Text',0,0,164,42,1,rows[i][2]+"   "+name,22,gradeColors[rows[i][2]]);
});
// Share the exact same five positions with Lua. Pet anchors have no sprite or input handler.
const formation=JSON.parse(battleSource.match(/^local formation=(.*)$/m)[1].replaceAll('{','[').replaceAll('}',']'));
const [petX,petY]=formation[4];
for(const sign of [-1,1]){
 panel(field+(sign<0?'/PetLeft':'/PetRight'),sign*petX,petY-360,152,152,9,{Scale:[-sign,1],Visible:false});
}
for(let i=0;i<8;i++){
 const id=i+1,sign=i<4?-1:1,lane=i%2;
 const [offset,top]=formation[i%4],x=sign*offset,y=top-360;
 image(field+'/Shade'+id,'Footfall',x,y+65,116,25,6,{Alpha:.56});
 if(i<4){
   const actor=panel(field+'/Body'+id,x,y,168,168,10+lane);
   sequence(actor,'Idle',i,1);
   if(i<3)sequence(actor,'Prop',i,2);
   const fx=panel(field+'/Aura'+id,x,y,68,68,25);
   sequence(fx,'FX',i,1);
 }
 // Transparent anchor. Only the two independently outlined tracks paint pixels.
 const stat=panel(field+'/State'+id,x,y-96,116,22,50);
 image(stat+'/HealthTrack','Socket',0,-5,116,13,1);
 image(stat+'/EnergyTrack','Socket',0,7,116,10,1);
 image(stat+'/HP',i<4?'Jade':'Ruby',2,-5,112,9,2,{LayoutHRelation:0,Pivot:[0,.5]});
 image(stat+'/MP','Azure',2,7,112,6,2,{LayoutHRelation:0,Pivot:[0,.5],Visible:false});
}
image(scene+'/Shade','Nightfall',0,0,0,0,110,{Alpha:.65,...full,Visible:false,ClickPass:false,IsTouchEventBlocked:true});
const result=image(scene+'/Result','Ledger',0,0,566,292,120,{Visible:false});
title(result+'/Verdict',0,-70,448,66,1,'战斗胜利',42,gold);
title(result+'/Summary',0,-4,490,46,1,'',23);
button(result+'/Retry',0,67,192,56,5,'再战一次',true);

// The troop collection is separate from the two four-person battle teams.
const troops=battleSource
 .split('local soldiers = {')[1].split('\n}')[0].trim().split('\n')
 .map(line=>JSON.parse(line.trim().replace(/^\{/,'[').replace(/\},?$/,']')));
if(troops.length!==7||new Set(troops.map(s=>s[7])).size!==7||troops.some(s=>s[2]!=='R'))throw Error('Expected seven national R units');
require('./story.cjs')({add,node,hud,box,panel,title,button,full,clear,white,gold,patch});
button(scene+'/Skip',1014,670,146,54,10,'跳过',false,24);
patch(scene+'/Skip',{Visible:false});
// Only this unscaled, top-left anchored probe follows native size changes.
// Managed nodes keep absolute parent coordinates, including when hidden.
const origin={LayoutHRelation:0,LayoutVRelation:0};
const absolute={...origin,LayoutSizeRelation:0,WidthRelationLength:10000000,HeightRelationLength:10000000};
panel(hud+'/Viewport',0,0,0,0,0,{...origin,...full,Pivot:[0,0]});
add(hud+'/Coast',node('StarterGui/LoadingUIMain/bg'),{...box(640,360,1280,720,1),...absolute,Icon:'sandboxId://Coast.png',IsAutoSize:false,IsNotifyEventStop:false});
for(const key of ['Story','Duel','Duel/Shade']){
 patch(hud+'/'+key,{...absolute,HRelationLength:0,VRelationLength:0,Pivot:[0,0],Size:[1280,720]});
}
for(const key of ['Story/Landscape','Duel/Sea']){
 patch(hud+'/'+key,{...absolute,HRelationLength:640,VRelationLength:360,Size:[1280,720]});
}
for(const key of ['Guild','Exit','Entry','Story/Nav','Story/Action','Story/Veil','Duel/Field','Duel/ClockPlate','Duel/Clock','Duel/Speed','Duel/Skip','Duel/Result'])patch(hud+'/'+key,absolute);

};
