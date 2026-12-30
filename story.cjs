module.exports=({add,node,hud,box,panel,title,button,full,clear,white,gold,patch})=>{
 const topLeft={LayoutHRelation:0,LayoutVRelation:0,Pivot:[0,0]};
 const left={TextHAlignment:0};
 function art(p,name,x,y,w,h,z,opts={}){
  add(p,node('StarterGui/LoadingUIMain/bg'),{...box(x,y,w,h,z),Icon:'sandboxId://Story/'+name+'.png',IsAutoSize:false,IsNotifyEventStop:false,...opts});
 }
 function illustrated(path,name,w,h){art(path+'/Skin',name,0,0,w,h,1)}
 function skin(path,name,w,h,tx=0,ty=0,tw=w-32,th=h-8){
  patch(path+'/Caption',{HRelationLength:tx,VRelationLength:ty,Size:[tw,th],RenderIndex:4});
  illustrated(path,'Art'+name,w,h);
 }
 const home=panel(hud+'/Guild',22,20,334,230,6,topLeft);
 panel(home+'/Card',0,-56,334,82,2);
 const face=panel(home+'/Portrait',-114,-57,60,60,1);
 art(face+'/Emblem','Captain',0,0,60,60,0);
 title(home+'/Leader',34,-68,184,24,3,'旅行者',20,white,left);
 title(home+'/Rank',34,-44,184,24,3,'',19,gold,left);
 button(home+'/Story',-3,63,330,116,1,'故事模式',true,31);
 skin(home+'/Story','Ribbon',330,110,49,6,146);
 patch(home+'/Story/Caption',{TitleColor:white,OutlineEnable:true,OutlineSize:2});
 const root=panel(hud+'/Story',0,0,0,0,12,{...full,Visible:false});
 art(root+'/Landscape','Teyvat',0,0,0,0,1,full);
 art(root+'/Veil','Nightfall',640,360,1280,720,0);
 art(root+'/Shade','Veil',0,0,0,0,2,full);
 const nav=panel(root+'/Nav',0,0,196,96,3,{LayoutHRelation:0,LayoutVRelation:0});
 const outline={OutlineEnable:true,OutlineSize:2,OutlineColor:[3,12,35,255]};
 title(nav+'/Heading',0,-17,196,46,2,'',32,white,outline);
 title(nav+'/Rank',0,22,196,36,2,'',24,gold,outline);
 // Seven reusable presentation slots for any number of configured stages.
 for(let i=1;i<=7;i++){
   const pin=panel(root+'/Pin'+i,0,0,264,280,4,{LayoutHRelation:0,LayoutVRelation:0,Visible:false});
   button(pin+'/Pick',0,0,264,280,2,'',false,23);
   illustrated(pin+'/Pick','Royal',264,80);
   for (const key of ['Caption','Skin']) patch(pin+'/Pick/'+key,{LayoutHRelation:0,LayoutVRelation:0,RenderIndex:key==='Caption'?4:1});
   for(let j=1;j<=3;j++)art(pin+'/Star'+j,'Settlement/Empty',(j-2)*43,89,42,42,5);
   art(pin+'/Lock','Worlds/TravelSeal',0,-46,58,58,6);
   title(pin+'/State',0,126,212,34,6,'',25,white,outline);
 }
 const bar=panel(root+'/Action',-32,-30,538,112,5,{LayoutHRelation:2,LayoutVRelation:2,Pivot:[1,1]});
 title(bar+'/World',-95,-20,236,36,1,'',21,gold,left);
 title(bar+'/Stage',-95,19,236,42,1,'',27,white,left);
 button(bar+'/Enter',124,0,222,84,2,'开始挑战',true,27);
 skin(bar+'/Enter','Enter',237,82,0,0,133);
 art(bar+'/Frame','Action',0,0,538,112,0);
 art(home+'/Card/Frame','Profile',0,0,334,82,0);
 const entry=hud+'/Entry';
 patch(entry+'/Fight',{Size:[270,78],VRelationLength:-7});
 patch(entry+'/Show',{Size:[236,64]});
 skin(entry+'/Fight','Fight',274,88,31,5,146);
 patch(entry+'/Fight/Caption',{TitleColor:white,FontSize:28});
 skin(entry+'/Show','Show',236,74,26,1,135);
 patch(hud+'/Exit',{Size:[144,60]});
 illustrated(hud+'/Exit','Royal',164,58);
 patch(hud+'/Exit/Caption',{RenderIndex:3,FontSize:21,HRelationLength:0});
};
