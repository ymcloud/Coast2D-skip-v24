module.exports=({add,node,hud,box,panel,title,button,full,clear,white,gold,patch})=>{
 const topLeft={LayoutHRelation:0,LayoutVRelation:0,Pivot:[0,0]};
 const cold=[207,231,252,255],left={TextHAlignment:0};
 function art(p,name,x,y,w,h,z,opts={}){
  add(p,node('StarterGui/LoadingUIMain/bg'),{...box(x,y,w,h,z),Icon:'sandboxId://Story/'+name+'.png',IsAutoSize:false,IsNotifyEventStop:false,...opts});
 }
 function illustrated(path,name,w,h){art(path+'/Skin',name,0,0,w,h,1)}
 function skin(path,name,w,h,tx=0,ty=0,tw=w-32,th=h-8){
  patch(path+'/Caption',{HRelationLength:tx,VRelationLength:ty,Size:[tw,th],RenderIndex:4});
  illustrated(path,['Winds','Isles'].includes(name)?name:'Art'+name,w,h);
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
 art(root+'/Landscape','Teyvat',0,0,0,0,0,full);
 art(root+'/Veil','Veil',0,0,540,720,1,{...topLeft,LayoutSizeRelation:1,HeightRelationLength:0});
 const nav=panel(root+'/Nav',32,40,356,400,3,topLeft);
 title(nav+'/Heading',0,-167,356,62,2,'故事模式',43,white,left);
 title(nav+'/Rank',0,-112,356,42,2,'',25,gold,left);
 art(nav+'/Rule','Divider',-6,-76,344,12,1);
 title(nav+'/Hint',0,-39,356,40,2,'选择地图',23,cold,left);
 for(let i=1;i<=2;i++){
   const y=40+(i-1)*115,key=nav+'/Map'+i;
   button(key,0,y,356,110,3,'');
   title(key+'/World',49,-8,174,38,2,'',26,white,left);
   title(key+'/Gate',53,23,181,31,2,'',19,cold,left);
   art(key+'/Lock','Worlds/TravelSeal',128,-6,31,35,2);
   skin(key,i===1?'Winds':'Isles',356,110);
   const pin=panel(root+'/Pin'+i,0,0,218,216,4,{LayoutHRelation:0,LayoutVRelation:0});
   button(pin+'/Pick',0,0,218,216,2,'',false,23);
   skin(pin+'/Pick',i===1?'Port':'Temple',218,216,0,60,158,40);
 }
 const back=panel(root+'/Bottom',32,-36,220,68,3,{LayoutHRelation:0,LayoutVRelation:2,Pivot:[0,1]});
 button(back+'/Home',0,0,220,68,1,'返回主页',false,24);
 skin(back+'/Home','Back',229,75,24,1,116);
 const bar=panel(root+'/Action',-32,-30,538,112,5,{LayoutHRelation:2,LayoutVRelation:2,Pivot:[1,1]});
 title(bar+'/World',-95,-20,236,36,1,'',21,gold,left);
 title(bar+'/Stage',-95,19,236,42,1,'',27,white,left);
 button(bar+'/Enter',124,0,222,84,2,'进入副本',true,27);
 skin(bar+'/Enter','Enter',237,82,0,0,133);
 art(bar+'/Frame','Action',0,0,538,112,0);
 art(home+'/Card/Frame','Profile',0,0,334,82,0);
 art(root+'/Route','Route',0,0,512,128,2,topLeft);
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
