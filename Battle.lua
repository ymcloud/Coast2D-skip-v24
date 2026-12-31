-- 迷你原 4v4 本地自动对战。逻辑以 0.05 秒为一步，不使用墙钟计时。
local hud = gui:WaitForChild("CoastHUD")
local function child(obj, name) return (obj:WaitForChild(name)) end
local entry = child(hud,"Entry")
local duel = child(hud,"Duel")
local field = child(duel,"Field")
local result = child(duel,"Result")
local shade = child(duel,"Shade")
local clock = child(duel,"Clock")
local clockPlate = child(duel,"ClockPlate")
local speed = child(duel,"Speed")
local function label(btn) return child(btn,"Caption") end
local level=1
local K=1.0
-- 职业决定八项基准。攻速按每秒次数的百分之一填写，后四项按百分数填写。
local classStats={
    ["护卫"]={max=1600,atk=68, def=108,speed=62, crit=4, critDmg=150,charge=120,dodge=2},
    ["战士"]={max=1280,atk=94, def=70, speed=80,crit=10,critDmg=160,charge=100,dodge=4},
    ["射手"]={max=960, atk=90, def=43, speed=96,crit=18,critDmg=165,charge=105, dodge=10},
    ["法师"]={max=800, atk=133,def=32, speed=58, crit=12,critDmg=175,charge=89,dodge=4},
    ["辅助"]={max=980, atk=82, def=53, speed=69, crit=5, critDmg=150,charge=139,dodge=6}
}
local rarityPercent={C=80,R=100,SR=106,SSR=112}
-- 同职业内用取舍区分专精，未列出的属性沿用职业基准。
local specialties={
    ["标准"]={},
    ["行秋"]={max=-36,atk=-6,def=5,speed=3,charge=9},
    ["香菱"]={max=-96,atk=3,def=-7,speed=6,charge=-22,dodge=2},
    ["凝光"]={max=34,atk=-6,def=5,speed=-3,crit=3,charge=11},
    ["瑶瑶"]={max=95,atk=-8,def=3,speed=-6,charge=-20},
    ["钟离"]={max=90,atk=8,def=-4,speed=-5,charge=-17},
    ["胡桃"]={max=95,atk=-2,def=-12,speed=3,crit=6,charge=-5},
    ["魈"]={max=-85,atk=9,def=-9,speed=7,crit=7,charge=-17,dodge=3},
    ["刻晴"]={max=-105,atk=-3,def=-8,speed=14,crit=9,charge=13,dodge=4},
    ["破晓"]={max=-50,atk=11,def=-5,speed=-9,crit=6,critDmg=10,charge=12},
    ["风佑"]={max=110,atk=7,def=10,speed=4,charge=-11,dodge=-1},
    ["风弦"]={max=-25,atk=-3,def=-2,speed=4,crit=-3,charge=-11,dodge=3},
    ["火花"]={max=25,atk=-6,def=2,speed=4,crit=3,critDmg=-5,charge=-13,dodge=2},
    ["防御型"]={max=80,atk=-5,def=8,speed=-4,crit=-2,charge=-19,dodge=-1},
    ["重装枪兵"]={max=60,atk=-3,def=6,speed=-3,crit=-1,charge=-32,dodge=-1},
    ["速攻枪兵"]={max=-80,atk=-2,def=-6,speed=8,crit=3,charge=12,dodge=2},
    ["游猎"]={atk=-4,speed=5,crit=-2,critDmg=-5,charge=-27,dodge=2},
    ["重铳"]={max=-30,atk=6,def=-1,speed=-8,critDmg=10,charge=-25,dodge=-2},
    ["轻刃"]={max=-120,atk=-6,def=-10,speed=10,crit=6,critDmg=10,charge=-16,dodge=4},
    ["冰铳重装"]={max=-60,atk=10,def=-12,speed=-6,crit=2,charge=-9,dodge=-1}
}
-- 技能消耗也是蓝条上限。攻速单位为百分之一次/秒。
local heroes = {
    {"凯亚","战士","SR","凛冽轮舞","frost","防御型",85},
    {"安柏","射手","SR","箭雨","rain","标准",90},
    {"丽莎","法师","SR","蔷薇的雷光","rose","标准",100},
    {"芭芭拉","辅助","SR","闪耀奇迹♪","heal","标准",95},
    {"迪卢克","战士","SSR","黎明","dawn","破晓",80},
    {"琴","辅助","SSR","蒲公英之风","breeze","风佑",110},
    {"温迪","射手","SSR","风神之诗","vortex","风弦",120},
    {"可莉","法师","SSR","轰轰火花","sparks","火花",95},
    {"行秋","战士","SR","古华剑·裁雨留虹","swords","行秋",85},
    {"香菱","战士","SR","旋火轮","wheel","香菱",105},
    {"凝光","法师","SR","天权崩玉","jade","凝光",80},
    {"瑶瑶","辅助","SR","玉颗珊珊月中落","radish","瑶瑶",105},
    {"钟离","护卫","SSR","天星","meteor","钟离",115},
    {"胡桃","战士","SSR","安神秘法","spirit","胡桃",95},
    {"魈","战士","SSR","靖妖傩舞","mask","魈",105},
    {"刻晴","战士","SSR","天街巡游","thunder","刻晴",80}
}
local soldiers = {
    {"西风骑士","护卫","R","骑士守护","guard","标准",90,"蒙德","125% 攻击，嘲讽 2.5 秒，自身减伤 35%"},
    {"千岩军","战士","R","千岩列阵","formation","重装枪兵",75,"璃月","285% 攻击，自身防御提升 50%，持续 4 秒"},
    {"幕府足轻","战士","R","三连刺","triple","速攻枪兵",75,"稻妻","65%、72%、93% 三连刺"},
    {"巡林员","射手","R","林间狙击","snipe","游猎",80,"须弥","锁定残血，275% 攻击，无视闪避"},
    {"女警卫","射手","R","精准铳击","pierce","重铳",95,"枫丹","315% 攻击，忽略 25% 防御"},
    {"削羽人","战士","R","赤羽连斩","feather","轻刃",75,"纳塔","近身挥动锯齿剑，连续造成 105%、135% 攻击伤害。"},
    {"冰铳重卫士","护卫","R","霜甲压制","frostgun","冰铳重装",90,"至冬","获得生命上限 10% 的冰甲，持续 6 秒。"}
}
-- 元素跟随角色的战斗设定，特效资源名与元素独立。
do
    local byKind={swords="水",wheel="火",jade="岩",radish="草",meteor="岩",spirit="火",mask="风",thunder="雷",
        dawn="火",breeze="风",vortex="风",sparks="火",frost="冰",rain="火",rose="雷",heal="水",guard="风",formation="岩",
        triple="雷",snipe="草",pierce="水",feather="火",frostgun="冰"}
    for _,group in ipairs({heroes,soldiers}) do
        for _,s in ipairs(group) do s.element=assert(byKind[s[5]],"Missing element: "..s[1]) end
    end
end
-- 按前上、前下、后上、后下配置，0 为该位置的初始 SR，-1..-16 指定英雄，1..7 指定士兵，101..115 为丘丘人。
-- C 怪物独立于冒险团成员。编号从 101 开始，不进入抽取、图鉴和上阵列表。
-- 名称、职业、元素、生命/攻击/防御基准、攻速、暴击、暴伤、闪避、命中图、音色。
local hilichurls={}
do
    local rows={
        {"打手丘丘人","战士","物理",1210,87,60,79,6,145,4,1,"U1"},
        {"冲锋丘丘人","战士","火",1070,85,49,92,9,150,6,2,"U6"},
        {"岩盾丘丘人","护卫","岩",1480,62,107,62,3,140,1,8,"U2"},
        {"冰盾丘丘人","护卫","冰",1410,66,96,65,4,145,2,6,"U1"},
        {"射手丘丘人","射手","物理",910,82,40,90,10,150,7,1,"U4"},
        {"火箭丘丘人","射手","火",840,94,35,80,13,155,5,2,"Amber"},
        {"冰箭丘丘人","射手","冰",955,89,42,78,9,150,5,3,"U4"},
        {"雷箭丘丘人","射手","雷",850,79,35,98,14,155,8,4,"U4"},
        {"草丘丘萨满","法师","草",800,111,31,63,6,150,5,5,"Barbara"},
        {"冰丘丘萨满","法师","冰",850,121,36,54,8,155,3,6,"Barbara"},
        {"雷丘丘萨满","法师","雷",720,116,28,61,13,160,5,7,"Lisa"},
        {"岩丘丘萨满","法师","岩",860,132,38,49,5,150,2,8,"U2"},
        {"木盾丘丘暴徒","护卫","物理",1630,71,95,57,3,145,1,1,"U1"},
        {"火斧丘丘暴徒","战士","火",1390,113,63,54,8,160,2,2,"U6"},
        {"岩盾丘丘暴徒","护卫","岩",1580,75,120,50,3,150,0,8,"U2"}
    }
    for id,r in ipairs(rows) do
        hilichurls[100+id]={r[1],r[2],"C",nil,"basic","标准",0,element=r[3],monster=id,
            base={max=r[4],atk=r[5],def=r[6],speed=r[7],crit=r[8],critDmg=r[9],dodge=r[10],charge=0},
            impact="Mob"..r[11],sound=r[12]}
    end
end
local roster={}
local lineup={0,0,0,0}
local enemyLineup={1,2,5,7}
-- 宠物稀有度独立于角色数值。1 为我方，-1 为敌方。
local petRarities={R=ColorQuad.new(127,206,255,255),SR=ColorQuad.new(224,174,255,255)}
local petLineup={[1]={name="派蒙",rarity="SR",level=1,skill="resonance"},[-1]=nil}
local party={}
local function round(x) return math.floor(x+0.5) end
local function attributes(s,lv)
    local base=s.base or assert(classStats[s[2]],"Invalid class: "..s[1])
    local grade=assert(rarityPercent[s[3]],"Invalid rarity: "..s[1])
    local delta=assert(specialties[s[6]],"Invalid specialty: "..s[1])
    local function value(key) return base[key]+(delta[key] or 0) end
    -- 先确定整数的 1 级三维，再沿用同一成长曲线。稀有度不重复计入伤害。
    local growth=(1+(lv-1)*0.02)^1.5
    local function scaled(key) return round(round(value(key)*grade/100)*growth) end
    return {max=scaled("max"),atk=scaled("atk"),def=scaled("def"),
        speed=math.max(0.2,math.min(3,value("speed")/100)),
        crit=math.min(0.8,value("crit")/100),critDmg=math.min(3.5,value("critDmg")/100),
        charge=math.min(2.5,value("charge")/100),dodge=math.min(0.4,value("dodge")/100)}
end
local function damage(a,b,scale,crit,guarded,defense)
    local power=a.atk*K
    local keep=math.max(0.20,power/(power+(defense or b.def)))
    return math.max(1,round(a.atk*scale*keep*(crit and a.critDmg or 1)*(guarded and 0.65 or 1)))
end
local function percent(x) return tostring(round(x*100)).."%" end
-- 人物和道具共用握持关键帧。独立特效仅从这里取挂点，不取动画帧。
local anchors={
    {{69,-38},{67,-41},{64,-45},{61,-49},{58,-52},{56,-55},{53,-57},{50,-59},{48,-61},{47,-62},{46,-62},{46,-63},{46,-62},{47,-62},{48,-61},{49,-59},{51,-58},{53,-56},{55,-54},{57,-51},{59,-49},{61,-47},{62,-45},{64,-43},{65,-41},{66,-39},{67,-38},{68,-37},{69,-36},{70,-34},{70,-33},{71,-32},{72,-31},{72,-29},{74,-28},{74,-27},{75,-26},{75,-25},{76,-24},{76,-23},{76,-23},{76,-23},{76,-24},{75,-25},{75,-26},{74,-29},{72,-31},{71,-35}},
    {{56,8},{56,8},{56,7},{56,7},{56,6},{56,6},{56,5},{56,5},{56,4},{56,3},{56,3},{56,3},{56,2},{56,2},{56,2},{56,1},{56,1},{56,1},{56,1},{56,1},{56,1},{56,2},{56,2},{56,2},{56,2},{56,2},{56,3},{56,3},{56,3},{56,4},{56,4},{56,4},{56,5},{56,5},{56,6},{56,6},{56,7},{56,7},{56,8},{56,8},{56,8},{56,9},{56,9},{56,9},{56,9},{56,9},{56,9},{56,9}},
    {{39,-44},{39,-46},{39,-47},{39,-49},{38,-51},{38,-52},{38,-54},{38,-55},{38,-56},{38,-57},{38,-57},{38,-58},{39,-58},{39,-58},{40,-57},{40,-57},{41,-56},{41,-55},{41,-55},{41,-54},{41,-52},{41,-52},{41,-51},{41,-50},{40,-49},{40,-49},{39,-48},{39,-47},{38,-46},{38,-46},{38,-45},{37,-44},{37,-43},{37,-42},{37,-41},{37,-40},{37,-40},{37,-39},{38,-38},{38,-38},{38,-37},{38,-37},{38,-38},{39,-38},{39,-39},{39,-39},{39,-41},{39,-42}},
    {{46,-33},{46,-34},{47,-34},{47,-35},{47,-35},{48,-35},{48,-36},{48,-36},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{47,-37},{47,-37},{47,-36},{46,-36},{46,-36},{45,-36},{45,-36},{45,-36},{44,-35},{44,-35},{44,-35},{43,-35},{43,-35},{43,-35},{43,-35},{42,-34},{42,-34},{42,-34},{42,-34},{42,-33},{42,-33},{43,-33},{43,-33},{43,-32},{43,-32},{43,-32},{44,-31},{44,-31},{45,-32},{45,-32},{45,-33},{46,-33}}
}
local showcase=false
local function track(parent,name,count)
    local t={index=1,shown=true}
    for n=1,count do t[n]=child(parent,name..n) end
    return t
end
local function display(t,index)
    if not t or t.index==index then return end
    t[index].Visible=true
    t[t.index].Visible=false
    t.index=index
end
-- 从场地中线向外的距离、距顶部高度。第五个坐标只预留给宠物，不纳入四人战斗队列。
local formation={{164,328},{194,542},{358,328},{382,542},{548,435}}
for i=1,8 do
    local slot=(i-1)%4+1
    local side=i<=4 and 1 or -1
    local x,y=640-side*formation[slot][1],formation[slot][2]
    local suffix=tostring(i)
    local stat=child(field,"State"..suffix)
    party[i]={id=i,slot=slot,side=side,x=x,y=y,stat=stat,
        shadow=child(field,"Shade"..suffix),
        life=child(stat,"HP"),mana=child(stat,"MP")}
    if i<=4 then
        local a=party[i]
        a.body=child(field,"Body"..suffix)
        a.pose=track(a.body,"Idle",48)
        if i<4 then a.prop=track(a.body,"Prop",48) end
        a.aura=child(field,"Aura"..suffix)
        a.fx=track(a.aura,"FX",24)
    end
end
-- 保留原始配置，换队时同一角色可在不同位置拥有独立动画。
local originals={}
for i=1,4 do
    local a=party[i]
    originals[i]={body=a.body,pose=a.pose,prop=a.prop,aura=a.aura,fx=a.fx}
end
-- 武器尖端取自 TroopRig 的逐帧坐标，原点为 320 像素画布左上角。
local troopTips={
    [4]={{270,181},{270,180},{271,179},{271,178},{271,178},{272,177},{272,176},{272,176},{273,176},{273,175},{273,175},{273,176},{273,176},{273,176},{272,177},{272,177},{272,178},{272,179},{272,179},{271,180},{271,181},{271,181},{271,182},{270,182},{270,183},{270,183},{270,183},{270,183},{269,184},{269,184},{269,184},{269,184},{269,184},{269,184},{269,184},{268,184},{268,185},{268,185},{268,185},{268,185},{268,185},{268,184},{268,184},{268,184},{269,183},{269,183},{269,182},{269,181}},
    [5]={{256,164},{256,164},{256,163},{257,163},{257,162},{257,161},{257,159},{258,158},{258,157},{258,155},{258,154},{258,152},{258,151},{258,150},{258,149},{258,148},{258,147},{258,147},{258,147},{258,147},{258,147},{258,147},{258,148},{258,149},{258,150},{258,151},{258,152},{258,153},{257,154},{257,155},{257,156},{257,157},{257,158},{257,159},{256,160},{256,161},{256,162},{256,162},{255,163},{255,163},{255,164},{255,164},{255,165},{255,165},{255,165},{255,165},{256,165},{256,165}},
    [7]={{272,136},{273,137},{274,137},{275,138},{275,138},{276,139},{277,140},{277,140},{278,141},{278,142},{279,142},{279,143},{279,143},{280,144},{280,144},{280,144},{280,145},{279,145},{279,145},{279,145},{278,145},{278,145},{278,144},{277,144},{276,144},{276,143},{275,143},{274,142},{274,141},{273,141},{272,140},{272,139},{271,139},{270,138},{270,138},{270,137},{269,137},{269,136},{269,136},{269,135},{269,135},{269,135},{269,135},{270,135},{270,135},{271,135},{271,136},{272,136}},
}
local variants={}
local deferred={}
local function troopTrack(parent,id,key,layer,z,attack)
    local t={index=1,shown=not attack}
    local size=key=="FX" and 68 or 168
    local count=attack and 21 or (key=="FX" and 24 or 48)
    local dir=attack and "Basic/" or ""
    for n=1,count do
        local path="sandboxId://Battle/Troops/"..dir.."U"..id..layer.."_"..n..".png"
        local image=SandboxNode.new("UIImage",parent)
        image.Name=key..n
        image.Visible=t.shown and n==1
        image.IsAutoSize=false
        image.Size=attack and Vector2.new(252,201.6) or Vector2.new(size,size)
        image.Pivot=Vector2.new(0.5,0.5)
        image.Position=Vector2.new(84,84)
        image.RenderIndex=z
        image.IsTouchEventBlocked=false
        deferred[image]=path
        t[n]=image
    end
    return t
end
-- 普攻与飞行物独立播放。坐标记录第 7 帧发射点，相对各自画布中心。
local releaseTips={[4]={110,12},[5]={101,-6},[7]={139,22}}
local heroTips={[11]={110,-26},[12]={108,-32},[7]={122,-14},[8]={110,-33},[2]={116,5},[3]={92,-86},[4]={103,-57}}
local artNames={"Kaeya","Amber","Lisa","Barbara","Diluc","Jean","Venti","Klee","Xingqiu","Xiangling","Ningguang","Yaoyao","Zhongli","Hutao","Xiao","Keqing"}
local heroKinds={"Frost","Flame","Volt","Tide","Diluc","Jean","Venti","Klee","Xingqiu","Xiangling","Ningguang","Yaoyao","Zhongli","Hutao","Xiao","Keqing"}
local troopKinds={[4]="Leaf",[5]="Bullet",[7]="Frost"}
local function element(a,kind)
    if kind=="heal" then return "Mend" end
    if a.monster then return a.monster.impact end
    if a.recruit then return troopKinds[a.troopId] end
    return heroKinds[a.art]
end
local function combatTrack(parent,key,file,count,width,height,z,folder,origin)
    local t={index=1,shown=false}
    for i=1,count do
        local path="sandboxId://Battle/"..(folder or "Combat").."/"..file.."_"..i..".png"
        local image=SandboxNode.new("UIImage",parent)
        image.Name=key..i
        image.Visible=false
        image.IsAutoSize=false
        image.Size=Vector2.new(width,height)
        image.Pivot=Vector2.new(0.5,0.5)
        image.Position=Vector2.new(origin or 84,origin or 84)
        image.RenderIndex=z
        image.IsTouchEventBlocked=false
        deferred[image]=path
        t[i]=image
    end
    return t
end
local function holder(name,size,z)
    local q=SandboxNode.new("UIPanel",field)
    q.Name=name
    q.Size=Vector2.new(size,size)
    q.Pivot=Vector2.new(0.5,0.5)
    q.FillColor=ColorQuad.new(0,0,0,0)
    q.RenderIndex=z
    q.IsTouchEventBlocked=false
    q.Visible=false
    return q
end
local function heroAttack(body,id)
    local function make(key,part,z)
        return combatTrack(body,key,artNames[id]..part,21,252,201.6,z)
    end
    local basic={body=make("Basic","Body",1),fx=make("Trail","FX",3)}
    if id~=4 then basic.weapon=make("Gear","Weapon",2) end
    return basic
end
for i=1,4 do originals[i].basic=heroAttack(originals[i].body,i) end
-- 人物贴图可以共用，但不能共用当前帧、可见性和动画播放位置。
local function visual(i,code)
    if i<=4 and code==-i then return originals[i] end
    local key=i.."_"..(code>0 and "R" or "H")..math.abs(code)
    if variants[key] then return variants[key] end
    local v={}
    if hilichurls[code] then
        local id=hilichurls[code].monster
        local size=id>=13 and 211 or 181
        v.body=holder("Mob"..key,168,11)
        v.pose=combatTrack(v.body,"Pose","M"..id,4,size,size,1,"Hilichurls")
        for _,pic in ipairs(v.pose) do pic.Position=Vector2.new(84,84+65-size/3) end

    elseif code<=-5 then
        local name=artNames[-code]
        v.body=holder("Unit"..key,168,11)
        v.pose=combatTrack(v.body,"Idle",name,4,168,168,1,"Idle")
        v.basic={body=combatTrack(v.body,"Basic",name.."Body",4,252,201.6,1)}
        if code==-5 or code==-6 or (code<=-9 and code~=-11 and code~=-12) then
            v.basic.fx=combatTrack(v.body,"Slash",name.."Slash",1,134,134,3)
            v.basic.fx[1].Position=Vector2.new(163,84)
        end
    elseif code>0 then
        v.body=holder("Unit"..key,168,11)
        local function make(name,layer,z,basic) return troopTrack(v.body,code,name,layer,z,basic) end
        v.pose=make("Idle","Body",1)
        v.prop=make("Prop","Weapon",2)
        if code==7 then v.fx=make("FX","FX",3) end
        v.basic={body=make("Basic","Body",1,true),weapon=make("Gear","Weapon",2,true),fx=make("Trail","FX",3,true)}
    else
        local id=-code
        v.body=holder("Unit"..key,168,11)
        v.aura=holder("Aura"..key,68,25)
        v.pose=combatTrack(v.body,"Idle",artNames[id],48,168,168,1,"Idle")
        if id~=4 then v.prop=combatTrack(v.body,"Prop",artNames[id],48,168,168,2,"Prop") end
        v.fx=combatTrack(v.aura,"FX",artNames[id],24,68,68,1,"FX",34)
        v.basic=heroAttack(v.body,id)
    end
    variants[key]=v
    return v
end
local shots,bursts={},{}
local function getShot(key,a)
    local token=key.."_"..a.id
    if not shots[token] then
        local single=a.compact
        shots[token]=combatTrack(field,token.."Flight",key.."Shot",(a.monster or single) and 1 or 8,(key=="Klee" or key=="Yaoyao") and 54 or 104,(key=="Klee" or key=="Yaoyao") and 54 or 52,43,a.monster and "Hilichurls" or "Combat")
    end
    return shots[token]
end
local function newBurst(key)
    local pool=bursts[key] or {}
    bursts[key]=pool
    local copy=#pool+1
    local mob=key:sub(1,3)=="Mob"
    local short=false
    for i=5,#heroKinds do if key==heroKinds[i] then short=true break end end
    local track=combatTrack(field,key.."Splash"..copy.."_",key.."Hit",mob and 1 or short and 3 or 10,108,108,45,mob and "Hilichurls" or "Combat")
    if copy>1 then
        for _,image in ipairs(track) do image.Icon=deferred[image] deferred[image]=nil end
    end
    pool[copy]=track
    return track
end
-- 大招特效单独挂在战场层，直接复用该角色已经预载的帧。每条轨迹仅占一个节点。
local combat={pending={},events={},sprites={},skip=child(duel,"Skip"),skipping=false,castDuration=1.1}
-- 本地 2D 战斗音效。节点仅由客户端创建，不修改系统或 SoundService 的总音量。
do
    local sound={bank={},playing={},locked=false,lines={}}
    combat.sound=sound
    local function warnOnce(key)
        if sound.warned then return end
        sound.warned=true
        print("[CombatAudio] unavailable "..key)
    end
    local function stop(slot)
        if not slot then return end
        pcall(function() slot.node:StopSound() end)
        slot.held=false
    end
    function sound.reset()
        for _,slot in ipairs(sound.playing) do stop(slot) end
        for _,slot in ipairs(sound.lines) do stop(slot) end
        sound.lines={}
        stop(sound.voice)
        sound.playing,sound.voice={},nil
        sound.locked=false
    end
    local function freeze(slot,on)
        if not slot or slot.held==on then return end
        local ok=pcall(function()
            if on then slot.node:PauseSound() else slot.node:PlaySound() end
        end)
        if ok then slot.held=on end
    end
    function sound.update(dt)
        -- 语音按实际播放时间收尾，不跟随战斗计时或下一次时停。
        for i=#sound.lines,1,-1 do
            local s=sound.lines[i]
            s.left=s.left-dt
            if s.left<=0 then table.remove(sound.lines,i) end
        end
        if sound.locked then return end
        for i=#sound.playing,1,-1 do
            local slot=sound.playing[i]
            slot.left=slot.left-dt
            if slot.left<=0 then stop(slot) table.remove(sound.playing,i) end
        end
    end
    local function play(slot,volume)
        if not slot then return false end
        slot.held=false
        local ok=pcall(function()
            slot.node.Volume=volume
            slot.node:PlaySound()
        end)
        if not ok then warnOnce(slot.key) end
        return ok
    end
    function sound.cue(a,key,accent)
        if combat.skipping or sound.locked or not a.sounds then return end
        local v=a.sounds[key]
        if not v then return end
        local live=sound.playing
        for i=#live,1,-1 do
            local other=live[i]
            if other==v then
                -- 同一路范围命中同一时刻只响一次，连击下一段仍可正常出声。
                if v.duration-v.left<.06 then return end
                stop(v)
                table.remove(live,i)
            end
        end
        if #live>=6 then stop(table.remove(live,1)) end
        local volume=(key=="Attack" and .25 or accent and .32 or .21)
        if play(v,volume/(1+.18*#live)) then
            v.left=v.duration
            live[#live+1]=v
        end
    end
    function sound.cast(a,rate)
        stop(sound.voice)
        sound.voice=nil
        sound.locked=a~=nil
        for _,slot in ipairs(sound.playing) do freeze(slot,sound.locked) end
        if not a or not a.sounds then return end
        local v=a.sounds[rate==2 and "Fast" or "Burst"]
        local line=a.lines and a.lines[rate==2 and "VoiceFast" or "Voice"]
        if line then
            for i=#sound.lines,1,-1 do
                local prev=sound.lines[i]
                if prev==line then
                    stop(prev)
                    table.remove(sound.lines,i)
                else
                    prev.node.Volume=.27
                end
            end
            if play(line,.90) then
                line.left=line.duration
                sound.lines[#sound.lines+1]=line
            else line=nil end
        end
        if play(v,line and .28 or .72) then
            sound.voice=v
        end
    end
    local durations={Attack=.335,Hit=.27,Burst=.8,Fast=.4,Voice=2.3,VoiceFast=1.2}
    function sound.plan(job,content,ready)
        local keep,planned={},{}
        local function preload(bankKey,key,clips)
            if not keep[bankKey] then
                keep[bankKey]=sound.bank[bankKey] or {}
                for _,part in ipairs(clips) do
                    local path="sandboxId://Battle/Audio/"..key.."_"..part..".ogg"
                    local slot=keep[bankKey][part]
                    if not slot then
                        local ok,node=pcall(function()
                            local node=SandboxNode.new("Sound",game:GetService("WorkSpace"))
                            node.Name="Combat_"..key.."_"..part
                            node.IsLoop=false
                            node.PlayOnRemove=false
                            node.SoundPath=path
                            return node
                        end)
                        if ok and node then
                            slot={node=node,key=key.."_"..part,duration=durations[part]}
                            keep[bankKey][part]=slot
                        else warnOnce(key) end
                    end
                    if slot and not planned[path] then
                        planned[path]=true
                        job.audioCount=(job.audioCount or 0)+1
                        if ready(path,slot) then
                            job.audioHits=(job.audioHits or 0)+1
                        else
                            job.audio=job.audio or {}
                            job.audio[#job.audio+1]={path=path,slot=slot}
                        end
                    end
                end
            end
            return keep[bankKey]
        end
        for _,a in ipairs(party) do
            a.sounds,a.lines=nil,nil
            if not a.empty and not job.showOnly then
                local hero=a.art and artNames[a.art]
                local key=a.monster and a.monster.sound or (a.recruit and "U"..a.troopId or hero)
                if a.art and a.art>4 then key=({[5]="U6",[6]="Kaeya",[7]="U4",[8]="Amber",[9]="Kaeya",[10]="U6",[11]="U2",[12]="Barbara",[13]="U2",[14]="U6",[15]="U3",[16]="U3"})[a.art] end
                a.sounds=preload(a.monster and "Mob"..key or key,key,a.monster and {"Attack","Hit"} or {"Attack","Hit","Burst","Fast"})
                -- 台词只按真实角色绑定，绝不沿用共用音效的角色名。
                if hero then a.lines=preload("Line"..hero..a.side,hero,{"Voice","VoiceFast"}) end
            end
        end
        for k,clips in pairs(sound.bank) do
            if not keep[k] then
                for _,slot in pairs(clips) do
                    pcall(function() slot.node:Destroy() end)
                end
            end
        end
        sound.bank=keep
    end
    -- 与画面预载并行。旧版本的本地音频如果不回报状态，继续使用已绑定的声音节点。
    function sound.warm(job,content,matched)
        if not job.audio then return true end
        local pending,issued=0,0
        for _,item in ipairs(job.audio) do
            if not item.done then
                if not item.sent and issued<4 and pending<8 then
                    issued=issued+1
                    item.sent=job.elapsed
                    local ok=pcall(function()
                        local asset=SandboxNode.new("AssetObject")
                        asset.AssetId=item.path
                        asset.AssetResType=Enum.AssetResType.Audio
                        item.asset=asset
                        content:PreloadAsync(function(_,state)
                            if item.done or job.audioClosed then return end
                            if matched(state,"Success",1) then item.slot.loaded=true end
                            if item.slot.loaded or matched(state,"Failed",2) or matched(state,"TimeOut",4) then
                                item.done=true
                                item.asset=nil
                            end
                        end,asset)
                    end)
                    if not ok then item.done=true item.asset=nil end
                end
                if item.sent and not item.done and job.elapsed-item.sent>=.8 then
                    item.done=true
                    item.asset=nil
                end
                if not item.done then pending=pending+1 end
            end
        end
        return pending==0
    end
end
-- 只改本次定格的身体和武器图片。记录节点本身，换人或复用帧之前恢复。
function combat.clearStone(a)
    if not a.stonePics then return end
    for _,pic in ipairs(a.stonePics) do pic.Grayed=false end
    a.stonePics=nil
end
function combat.freezeStone(a)
    local pics={}
    local function freezeTrack(t)
        if not t or not t.shown then return end
        local pic=t[t.index]
        pic.Grayed=true
        pics[#pics+1]=pic
    end
    freezeTrack(a.pose)
    freezeTrack(a.prop)
    if a.basic then
        freezeTrack(a.basic.body)
        freezeTrack(a.basic.weapon)
    end
    a.stonePics=pics
end
local function clearCombat()
    if combat.clearSupport then combat.clearSupport() end
    if combat.clearNotices then combat.clearNotices() end
    if combat.resetTakes then combat.resetTakes() end
    for _,a in ipairs(party) do combat.clearStone(a) end
    combat.sound.reset()
    if combat.hideCut then combat.hideCut() end
    if combat.queue then combat.closeCast(true) combat.queue=nil end
    for _,q in pairs(combat.sprites) do q.pic.Visible=false end
    for _,t in pairs(shots) do
        if t.shown then t[t.index].Visible=false t.shown=false end
    end
    for _,pool in pairs(bursts) do
        for _,t in ipairs(pool) do
            if t.shown then t[t.index].Visible=false t.shown=false end
            t.start=nil
        end
    end
end
local function equip()
    clearCombat()
    for i,a in ipairs(party) do
        if a.body then a.body.Visible=false end
        if a.aura then a.aura.Visible=false end
        local code
        if combat.practice then
            code=combat.practice.units[a.side][a.slot]
        else
            code=(i<=4 and lineup or enemyLineup)[a.slot]
        end
        a.empty=code==false
        if a.empty then code=0 end
        if code==0 then code=-a.slot end
        local s=assert(hilichurls[code] or (code>0 and soldiers or heroes)[math.abs(code)],"Invalid lineup slot "..i)
        local v=visual(i,code)
        roster[i]=s
        a.name,a.role,a.skill,a.kind,a.cost=s[1],s[2],s[4],s[5],s[7]
        a.element=s.element
        a.monster=hilichurls[code]
        a.cut=nil
        child(a.stat,"EnergyTrack").Visible=not a.monster
        a.mana.Visible=false
        a.ssr=s[3]=="SSR"
        a.compact=code<=-5
        a.melee=(a.kind=="breeze" or s[2]=="护卫" or s[2]=="战士") and a.kind~="frostgun"
        a.recruit=code>0
        a.troopId=a.recruit and code or nil
        a.art=not a.recruit and -code or nil
        a.facing=a.side
        a.idleStart=nil
        a.body,a.basic,a.ult=v.body,v.basic,nil
        a.pose,a.prop,a.aura,a.fx=v.pose,v.prop,v.aura,v.fx
        a.body.Scale=Vector2.new(a.facing,1)
        if a.aura then a.aura.Scale=Vector2.new(a.facing,1) end
        if i<=4 then
            local card=child(field,"Card"..(i-1))
            child(card,"Text").Visible=not a.recruit
            child(card,"Text").TitleColor=a.ssr and ColorQuad.new(255,214,109,255) or ColorQuad.new(224,174,255,255)
            child(card,"Text").Title=(s[3] or "").."   "..a.name
            child(card,"Reserve").Visible=a.recruit
            child(card,"Reserve").Title=s[3].."   "..a.name
        end
        if a.empty then
            a.kind,a.name="empty","空位"
        end
    end
end
equip()
local active,rate,tick,remainder=false,1,0,0
local loadUI,loading
local function pos(obj,x,y)
    obj.Position=Vector2.new(math.floor(x+0.5),math.floor(y+0.5))
end
-- 24 帧动作独立于 20 Hz 战斗，使用不足一个逻辑步的时间补齐渲染帧。
local function poseFrame(id,seconds)
    return 1+(math.floor(seconds*24+0.000001)+(id-1)*10)%48
end
-- 对齐 21 帧的出手与伤害判定。只切换贴图，不改战斗步长或攻击间隔。
function combat.idleKey(k)
    -- 2 秒呼吸，闭眼两拍。整段使用固定脚底的独立手绘姿态。
    return k<=11 and 1 or k<=24 and 2 or k<=31 and 4 or k<=33 and 3 or k<=40 and 4 or 1
end
local function selectLayer(t,k,show)
    if not t then return end
    if t.shown==show and (not show or t.index==k) then return end
    if show then t[k].Visible=true end
    if t.shown then t[t.index].Visible=false end
    t.shown=show
    if show then t.index=k end
end
-- 飞行速度连续插值，箭头沿轨迹切线旋转。第 7 个逻辑步独立结算伤害。
local petViews={}
local function preparePetViews(showOnly)
    for side=1,-1,-2 do
        local anchor=child(field,side==1 and "PetLeft" or "PetRight")
        anchor.Visible=false
        local pet=(combat.practice and combat.practice.pets or petLineup)[side]
        local show=not showOnly and pet and pet.name=="派蒙"
        if show and not petViews[side] then
            petViews[side]={root=anchor,
                pose=combatTrack(anchor,"Idle","PaimonIdle",48,152,152,1,"Pets",76),
                fx=combatTrack(anchor,"Stars","PaimonFX",24,152,152,2,"Pets",76)}
        end
        if petViews[side] then petViews[side].enabled=show end
    end
end
local function renderPets(seconds)
    for _,v in pairs(petViews) do
        if v.enabled then
            local body=poseFrame(1,seconds)
            local stars=1+math.floor(seconds*12+0.000001)%24
            -- 两个朝向共用文件，各自等身体和星光就绪后才同时换帧。
            if combat.playable(v.pose[body]) and combat.playable(v.fx[stars]) then
                selectLayer(v.pose,body,true)
                selectLayer(v.fx,stars,true)
            elseif not v.pose.shown then
                for f=1,48 do
                    local g=math.ceil(f/2)
                    if combat.playable(v.pose[f]) and combat.playable(v.fx[g]) then
                        selectLayer(v.pose,f,true)
                        selectLayer(v.fx,g,true)
                        break
                    end
                end
            end
            v.root.Visible=v.pose.shown
        end
    end
end
local function emitHit(key,b,side)
    if combat.skipping or not key then return end
    local t
    for _,v in ipairs(bursts[key] or {}) do
        if not v.start or tick-v.start>=6 then t=v break end
    end
    if not t then t=newBurst(key) end
    t.start=tick
    t.target=b
    t.direction=side
    t.hitX,t.hitY=b.drawX or b.x,b.drawY or b.y
    if key=="Frost" then t.hitX,t.hitY=t.hitX-23*side,t.hitY+21 end
end
local function flight(a,now)
    local m=a.motion
    if (a.compact and m and m.kind~="basic") or a.hp<=0 or not m or a.melee or m.kind=="rain" or m.kind=="rose" or m.kind=="heal" then return end
    local elapsed=now-m.start
    local release=math.max(1,math.floor(m.half*3/7))
    if elapsed<release or elapsed>=m.half then return end
    local key=element(a,m.kind)
    if not key then return end
    local t=getShot(key,a)
    local b=m.victim
    local p
    if a.monster then p=a.role=="射手" and {125,-9} or {117,-35}
    elseif a.recruit then p=releaseTips[a.troopId] else p=heroTips[a.art] end
    if not m.originX then
        m.originX=(a.drawX or a.x)+a.side*(p and p[1]*168/320 or 38)
        m.originY=(a.drawY or a.y)+(p and p[2]*168/320 or -16)
    end
    local u=(elapsed-release)/(m.half-release)
    local dx,dy=(b.drawX or b.x)-m.originX,(b.drawY or b.y)-m.originY
    local height=(a.role=="射手" or a.kind=="frostgun") and 0 or math.min(46,math.sqrt(dx*dx+dy*dy)*0.13)
    if a==b then height=58 end
    local x=m.originX+dx*u
    local y=m.originY+dy*u-4*height*u*(1-u)
    local vy=dy-4*height*(1-2*u)
    local length=math.max(0.01,math.sqrt(dx*dx+vy*vy))
    local f=1+math.min(#t-1,math.floor(#t*u))
    local theta
    if math.abs(dx)<0.001 then theta=vy>=0 and 90 or -90
    else theta=math.atan(vy/dx)*180/math.pi+(dx<0 and 180 or 0) end
    t[f].RenderIndex=(u<.5 and a or b).body.RenderIndex+3
    t[f].Rotation=theta
    -- 192×96 图里的弹头位于 (144,48)，显示时距中心 26 像素。
    local scale=m.kind=="basic" and 1 or 1.6
    t[f].Scale=Vector2.new(scale,scale)
    local tip=a.monster and 41 or (key=="Klee" or key=="Yaoyao") and 8 or (key=="Venti" or key=="Ningguang") and 43 or 26
    pos(t[f],x-tip*scale*dx/length,y-tip*scale*vy/length)
    t.live=true
    selectLayer(t,f,true)
end
function combat.spellSprite(key,frame,x,y,size,z,angle,ratio)
    if not frame then return end
    local q=combat.sprites[key]
    if not q then
        local pic=SandboxNode.new("UIImage",field)
        pic.Name=key
        pic.Visible=false
        pic.IsAutoSize=false
        pic.Pivot=Vector2.new(.5,.5)
        pic.Size=Vector2.new(size,size*(ratio or 1))
        pic.IsTouchEventBlocked=false
        q={pic=pic}
        combat.sprites[key]=q
    end
    if q.frame~=frame then q.pic.Icon=frame.Icon q.frame=frame end
    q.pic.RenderIndex=z
    q.pic.Rotation=angle or 0
    pos(q.pic,x,y)
    q.pic.Visible=true
    q.used=true
    return q.pic
end
-- 所有目标提示和持续效果都以本场载入的贴图为源，坐标取自受术者。
combat.fieldDefs={
    Focus={320,82},
    WardShell={320,320},
    Orbit={448,160},
    Glacier={256,112},
    IceStrike={320,288},
    Bulwark={288,224},
    StoneWard={288,144},
    Fracture={288,288},
}
combat.fields={}
combat.paired={Focus=true,WardShell=true,Orbit=true,Bulwark=true,StoneWard=true}
function combat.bindFields(add)
    local need={Focus=true}
    for _,a in ipairs(party) do
        if a.kind=="frostgun" then need.WardShell=true
        elseif a.kind=="guard" then need.Bulwark=true
        elseif a.kind=="formation" then need.StoneWard=true
        elseif a.kind=="rose" then need.Fracture=true
        elseif a.kind=="frost" then need.Orbit,need.Glacier,need.IceStrike=true,true,true end
    end
    for key in pairs(need) do
        local dims=combat.fieldDefs[key]
        local frame=combat.fields[key]
        if not frame then
            local t=combatTrack(field,"Source"..key,key,combat.paired[key] and 2 or 1,1,1,0,"Auras")
            frame=t[1]
            combat.fields[key.."Front"]=t[2]
            combat.fields[key]=frame
        end
        local front=combat.fields[key.."Front"]
        add(frame,"技能 · 持续效果",dims[1],front and dims[2]/2 or dims[2])
        if front then add(front,"技能 · 前景",dims[1],dims[2]/2) end
    end
end
function combat.fx(key,frame,x,y,w,h,z,alpha,angle)
    if not frame then return end
    local pic=combat.spellSprite(key,frame,x,y,w,z,angle,h/w)
    pic.Size=Vector2.new(w,h)
    pic.Alpha=math.min(1,math.max(0,alpha or 1))
    return pic
end
-- 按脚底纵坐标稳定排序。每个角色保留八个相邻图层，同一高度按阵位编号打破平局。
function combat.depthOrder()
    for _,v in ipairs(party) do
        if v.hp>0 then
            local y=round(v.drawY)
            local z=13
            for _,o in ipairs(party) do
                if o.hp>0 then
                    local other=round(o.drawY)
                    if other<y or (other==y and o.id<v.id) then z=z+8 end
                end
            end
            if v.body.RenderIndex~=z then v.body.RenderIndex=z end
            if v.aura and v.aura.RenderIndex~=z+1 then v.aura.RenderIndex=z+1 end
        end
    end
end
-- 上下半片不重采样，使用同一条接缝。高度量化到四的倍数以避免坐标取整产生空隙。
function combat.wrap(id,key,v,dy,w,h,alpha,ground)
    local half=2*round(h/4)
    local x,y,z=round(v.drawX),round(v.drawY+dy),v.body.RenderIndex
    combat.fx(id,combat.fields[key],x,y-half/2,w,half,z-(ground and 3 or 2),alpha)
    combat.fx(id.."Front",combat.fields[key.."Front"],x,y+half/2,w,half,z+(ground and 1 or 2),alpha)
end
function combat.inArea(kind,main,v)
    if v.hp<=0 or v.side~=main.side then return false end
    if kind=="rain" or kind=="frostgun" or kind=="dawn" then return main.slot%2==v.slot%2 end
    if kind=="frost" or kind=="sparks" then return (v.slot>2)==(main.slot>2) end
    if kind=="wheel" or kind=="spirit" then return (v.slot>2)==(main.slot>2) end
    if kind=="meteor" or kind=="thunder" or kind=="heal" or kind=="vortex" then return true end
    return main==v
end
function combat.crosshair(id,b,major,p)
    local w=(major and 164 or 135)*(1+.045*math.sin(p*6))
    local protected=b.shield>0 or b.guard>0 and b.guard>=tick or b.armorUntil>0 and b.armorUntil>=tick
    local floor=protected and 82 or 60
    combat.wrap(id,"Focus",b,floor,w,w*.25,major and 1 or .92,true)
end
-- 时停时只推进当前大招的目标提示，不重新采样其他演员或已存在的持续效果。
function combat.clearCue()
    for i=1,8 do
        local front=combat.sprites["CastTarget"..i.."Front"]
        if front then front.pic.Visible=false end
        local q=combat.sprites["CastTarget"..i]
        if q then q.pic.Visible=false end
    end
end
function combat.cue(a,f,k)
    local m=a.motion
    local b=m.victim
    local p=(f-1)/23
    if m.kind=="mask" or m.kind=="swords" then
        combat.crosshair("CastTarget"..a.id,a,true,p)
    elseif m.kind=="heal" or m.kind=="breeze" then
        if m.kind=="breeze" then combat.crosshair("CastTarget"..b.id,b,true,p) end
        for _,v in ipairs(party) do
            if v.side==a.side and v.hp>0 and v~=a then
                combat.fx("CastTarget"..v.id,a.ult.fx[k],v.drawX,v.drawY+25,170,170,v.body.RenderIndex-1,.8*math.sin(p*math.pi))
            end
        end
    else
        for _,v in ipairs(party) do
            if combat.inArea(m.kind,b,v) then
                combat.crosshair("CastTarget"..v.id,v,v==b,p)
            end
        end
    end
end
function combat.statusFX(b,now)
    if b.hp<=0 then return end
    local art,x,y,id=combat.fields,b.drawX,b.drawY,b.id
    local beat=.5+.5*math.sin(now*.34)
    if b.shield>0 then
        local hit=math.max(0,1-(now-(b.shieldFlash or -20))/6)
        local size=166+4*beat+9*hit
        combat.wrap("Barrier"..id,"WardShell",b,0,size,size,.65+.2*beat+.4*hit)
    end
    if b.guard>0 and b.guard>=tick then
        combat.wrap("Guard"..id,"Bulwark",b,14-5*beat,162,124,.75+.22*beat)
    end
    if b.armorUntil>0 and b.armorUntil>=tick then
        combat.wrap("Armor"..id,"StoneWard",b,42,150,66+6*beat,.76+.19*beat)
    end
    if b.shredUntil>tick then
        combat.fx("Shred"..id,art.Fracture,x,y+36,126,72,b.body.RenderIndex-1,.46+.22*beat)
    end
    local m=b.motion
    if active and not b.ssr and m and m.kind~="basic" and m.kind~="heal" and now<m.start+m.half then
        -- 锁定与实际命中共用同一对象。死亡换目标后下一帧自动重定位。
        if not combat.queue then
            for _,v in ipairs(party) do
                if combat.inArea(m.kind,m.victim,v) then
                    combat.crosshair("Aim"..id.."_"..v.id,v,v==m.victim,(now-m.start)/m.half)
                end
            end
        end
    end
end
-- 短命中效果挂到实际受击者。不同来源、不同受击者各用一个槽。
function combat.contact(a,b,kind)
    if combat.skipping or not a.ult then return end
    a.contacts=a.contacts or {}
    a.contacts[b.id]={start=tick,kind=kind,b=b}
end
function combat.contactsFX(a,now)
    if not a.contacts then return end
    for id,e in pairs(a.contacts) do
        local b=e.b
        local dt=now-e.start
        local key="Impact"..a.id.."_"..id
        local duration=(e.kind=="triple" or e.kind=="feather") and 4 or 9
        local t=dt/duration
        if t>=1 then a.contacts[id]=nil
        elseif t>=0 then
            local alpha=math.min(1,(1-t)*2.2)
            if e.kind=="vortex" or e.kind=="breeze" then
                combat.crosshair(key,b,false,t)
            elseif e.kind=="guard" then
                combat.wrap(key,"Focus",b,58,160+30*t,45+6*t,alpha,true)
            elseif e.kind=="frost" then
                local w=126+36*math.sin(t*math.pi)
                combat.fx(key,combat.fields.IceStrike,b.drawX,b.drawY+36-12*t,w,w*.66,b.body.RenderIndex-1,alpha*(b.shredUntil>tick and .70 or .94))
                if dt<4 and a.ult.ice then
                    local dx,dy=b.drawX-a.drawX,b.drawY-a.drawY
                    local angle=math.atan(dy/(dx==0 and .00001 or dx))*180/math.pi+(dx<0 and 180 or 0)
                    local p=.45+.55*dt/4
                    combat.fx("Trail"..a.id.."_"..id,a.ult.ice[1],a.drawX+dx*p,a.drawY+dy*p,148,52,b.body.RenderIndex-1,1-dt/5,angle)
                end
            elseif e.kind=="rose" then
                combat.fx(key,combat.fields.Fracture,b.drawX,b.drawY+1,159,161,b.body.RenderIndex-1,alpha)
            else
                local k=a.compact and math.min(4,1+math.floor(t*4)) or math.min(9,3+math.floor(t*7))
                local q=combat.fx(key,a.ult.fx[k],b.drawX,b.drawY+25,178,140,b.body.RenderIndex+3,alpha*.78)
                if q then q.Scale=Vector2.new(a.side,1) end
            end
        end
    end
end
function combat.liyueField(a,now,u,f)
    local x,y,z=a.drawX,a.drawY,a.body.RenderIndex
    if a.kind=="wheel" and a.fieldAt and now-a.fieldAt<86 then
        local t=(now-a.fieldAt)*math.pi/10
        combat.fx("Wheel"..a.id,u.fx[2+math.floor(now/4)%2],x+42*math.cos(t),y+28+22*math.sin(t),
            216,105,z+(math.sin(t)>0 and 2 or -1),.88)
    elseif a.kind=="swords" and now<a.swordsUntil then
        combat.fx("Swords"..a.id,u.fx[2],x-40*a.side,y-8+6*math.sin(now*.2),142,160,z-1,.91)
    end
end

function combat.spellEffects(a,now)
    local u=a.ult
    if not u then return end
    if a.compact then
        local dt=now-(a.fieldAt or -1000)
        local f=1+math.floor(dt/4)%4
        if a.hp>0 and a.art>=9 then combat.liyueField(a,now,u,f)
        elseif a.kind=="vortex" and dt<64 and a.eye then
            for _,v in ipairs(party) do
                if combat.inArea("vortex",a.eye,v) then
                    combat.fx("Cyclone"..a.id.."_"..v.id,u.fx[f],v.drawX,v.drawY+12,188,166,
                        v.body.RenderIndex-1,math.min(.82,(64-dt)/8),dt*7)
                end
            end
        end
        return
    end
    if a.frostAt and a.hp>0 and now-a.frostAt<160 then
        local dt=now-a.frostAt
        combat.wrap("Orbit"..a.id,"Orbit",a,23,238+7*math.sin(dt*.43),84,.8+.12*math.cos(dt*.43))
        for j=1,3 do
            local t=(dt/30+j/3)*math.pi*2
            local depth=math.sin(t)
            local dx,dy=-a.side*depth*94,math.cos(t)*37
            local angle=math.atan(dy/(dx==0 and .00001 or dx))*180/math.pi+(dx<0 and 180 or 0)
            combat.fx("Blades"..a.id.."_"..j,combat.fields.Glacier,
                a.drawX+a.side*math.cos(t)*94,a.drawY+depth*37+23,114+12*depth,51+6*depth,a.body.RenderIndex+(depth<0 and -1 or 3),1,angle)
        end
    end
    if a.roseAt and now-a.roseAt<120 then
        local dt=now-a.roseAt
        local x,y=640+270*a.side,337+4*math.sin(dt*.16)
        local pulse=dt%20
        local k=1+math.max(0,4-math.floor(math.min(pulse,20-pulse)/1.5))
        combat.spellSprite("Rose"..a.id,u.area[k],x,y,145,38)
        if a.zap and pulse<7 then
            local b=a.zap
            local dx,dy=b.drawX-x,b.drawY-y
            local angle=math.atan(dy/(dx==0 and .00001 or dx))*180/math.pi+(dx<0 and 180 or 0)
            local q=combat.spellSprite("Arc"..a.id,u.bolt[1],x+dx*.5,y+dy*.5,128,b.body.RenderIndex-1,angle)
            q.Size=Vector2.new(math.sqrt(dx*dx+dy*dy)*1.08,92)
            q.Alpha=1-pulse*.135
            q.Scale=Vector2.new(1,math.floor(pulse*2)%2==0 and 1 or -1)
        end
    end
    if a.rainAt then
        local dt=now-a.rainAt
        if dt>=-3 and dt<37 then
            local f=u.area[1+math.floor(((dt+3)%8)*9/8)]
            for _,v in ipairs(party) do
                if v.side~=a.side and v.hp>0 and v.slot%2==a.rainLane then
                    combat.fx("Rain"..a.id.."_"..v.id,f,v.drawX,v.drawY-19,205,235,v.body.RenderIndex-1,1)
                end
            end
        end
    end
    if a.songAt and now-a.songAt<15 then
        local k=math.min(9,1+math.floor((now-a.songAt)*.6))
        for _,v in ipairs(party) do
            if v.side==a.side and v.hp>0 then
                combat.spellSprite("Song"..a.id.."_"..v.id,u.fx[k],v.drawX,v.drawY+32,190,v.body.RenderIndex-1)
            end
        end
    end
end
-- 飘字绑定战斗槽的实际受益者，不继承角色镜像。用战斗时间，时停期间不消逝。
do
    local colors={
        buff=ColorQuad.new(255,224,105,255),bad=ColorQuad.new(255,129,131,255),
        heal=ColorQuad.new(116,255,176,255),shield=ColorQuad.new(122,231,255,255)
    }
    local activeText,pool={},{}
    local function release(i)
        local item=table.remove(activeText,i)
        item.label.Visible=false
        pool[#pool+1]=item.label
    end
    local function acquire()
        if #pool>0 then return table.remove(pool) end
        local q=SandboxNode.new("UITextLabel",field)
        q.Name="StatusFloat"..(#activeText+1)
        q.Visible=false
        q.IsTouchEventBlocked=false
        q.AutoTranslator=false
        q.Pivot=Vector2.new(.5,.5)
        q.Size=Vector2.new(156,38)
        q.FontSize=26
        q.TextHAlignment=Enum.TextHAlignment.Center
        q.TextVAlignment=Enum.TextVAlignment.Center
        q.IsAutoSize=Enum.AutoSizeType.SHRINK
        q.OutlineEnable=true
        q.OutlineSize=3
        q.OutlineColor=ColorQuad.new(13,18,42,255)
        q.FillColor=ColorQuad.new(0,0,0,0)
        q.RenderIndex=98
        return q
    end
    function combat.clearNotices()
        for i=#activeText,1,-1 do release(i) end
    end
    function combat.notice(a,title,color,key)
        if combat.skipping or showcase or a.hp<=0 or a.empty then return end
        key=key or title
        local count,oldest=0,nil
        for i,item in ipairs(activeText) do
            if item.actor==a then
                if item.key==key then
                    item.label.Title=title
                    item.start=tick
                    return
                end
                count=count+1
                if not oldest or item.start<activeText[oldest].start then oldest=i end
            end
        end
        if count>=3 then release(oldest) end
        local label=acquire()
        label.Title=title
        label.TitleColor=colors[color]
        activeText[#activeText+1]={actor=a,label=label,key=key,start=tick}
    end
    function combat.drawNotices(now)
        if #activeText==0 then return end
        for i=#activeText,1,-1 do
            local p=activeText[i]
            if p.actor.hp<=0 or now-p.start>=21 or now<p.start then release(i) end
        end
        for i,p in ipairs(activeText) do
            local a,q=p.actor,p.label
            local t=(now-p.start)/21
            local x=a.drawX
            local y=(a.barY or a.drawY-96)-31-34*t
            -- 不盖住相邻的血条，同一角色的多种状态向上叠放。
            for _,b in ipairs(party) do
                if b.hp>0 and b.barY and math.abs(b.barX-x)<123 and math.abs(b.barY-y)<31 then
                    y=b.barY-31
                end
            end
            for j=1,i-1 do
                local other=activeText[j]
                if math.abs(x-other.x)<120 and math.abs(y-other.y)<32 then y=other.y-32 end
            end
            p.x,p.y=x,y
            pos(q,x,y)
            local fade=math.max(0,(t-.38)/.62)
            q.Alpha=1-fade*fade*(3-2*fade)
            q.Visible=true
        end
    end
end
local function renderCombat()
    if not showcase then combat.depthOrder() renderPets(tick/20+remainder) end
    local now=tick+remainder*20
    if not showcase then combat.drawNotices(now) end
    for _,t in pairs(shots) do t.live=false end
    for _,q in pairs(combat.sprites) do q.used=false end
    for _,a in ipairs(party) do
        flight(a,now)
        if not showcase then
            combat.statusFX(a,now)
            combat.contactsFX(a,now)
            if a.hp>0 and a.stoneBy and tick<a.stoneUntil then
                local u=a.stoneBy.ult
                if u then combat.fx("Stone"..a.id,u.fx[3],a.drawX,a.drawY+46,152,96,a.body.RenderIndex+1,.76) end
            end
            combat.spellEffects(a,now)
        end
    end
    if not showcase and not combat.queue then combat.renderTakes(now) end
    for _,q in pairs(combat.sprites) do if not q.used then q.pic.Visible=false end end
    for _,t in pairs(shots) do
        if not t.live then selectLayer(t,1,false) end
    end
    for _,pool in pairs(bursts) do
        for _,t in ipairs(pool) do
            if t.start then
                local f=1+math.floor((now-t.start)*10/6+0.000001)
                if f>10 or f<1 then
                    selectLayer(t,1,false)
                    t.start=nil
                else
                    local phase=f
                    if #t==1 then f=1 elseif #t==3 then f=1+math.floor((phase-1)*.3) end
                    t[f].RenderIndex=t.target.body.RenderIndex+4
                    t[f].Alpha=.78
                    local size=1
                    if #t==1 then
                        size=.48+.50*math.sin(math.min(1,phase/5)*math.pi/2)+.025*phase
                        t[f].Alpha=math.min(1,(11-phase)/6)
                    end
                    t[f].Scale=Vector2.new(t.direction*size,size)
                    pos(t[f],t.hitX,t.hitY)
                    selectLayer(t,f,true)
                end
            end
        end
    end
end
-- 近战先接近，站稳后挥击。只调整显示，回能、行动消耗和命中步不变。
function combat.stride(a,m,n)
    local b=m.victim
    local enter=m.dash or math.max(1,math.floor(m.half*.45))
    local t=math.min(1,math.max(0,(2*m.half-n)/math.max(1,m.half-2)))
    if not m.contactCast then t=math.min(t,math.max(0,n/enter)) end
    t=t*t*(3-2*t)
    local x=m.clash and (640-a.side*64) or (b.x-a.side*132)
    local y=m.clash and (a.y+b.y)*.5 or b.y
    return a.x+(x-a.x)*t,a.y+(y-a.y)*t
end
local function attackLayers(a,k,settled)
    local m=not settled and a.motion
    local attacking=m and m.kind=="basic" or false
    local f=1
    if attacking then
        local elapsed=tick-m.start+remainder*20
        -- 第 7 帧与 flight 的发射时刻共用同一逻辑步，第 11 帧对齐命中。
        local release=math.max(1,math.floor(m.half*3/7))
        if m.dash and elapsed<m.dash then
            attacking=false
        elseif m.dash and elapsed<m.half then
            f=1+math.min(9,math.floor((elapsed-m.dash)*10/(m.half-m.dash)+.000001))
        elseif elapsed<release then
            f=1+math.min(5,math.floor(elapsed*6/release+0.000001))
        elseif elapsed<m.half then
            f=7+math.min(3,math.floor((elapsed-release)*4/(m.half-release)+0.000001))
        else
            f=1+math.min(20,math.floor(elapsed*10/m.half+0.5))
        end
    end
    if a.compact then
        local strike=a.melee and 10 or 7
        local n=f<4 and 1 or f<strike and 2 or f<15 and 3 or 4
        selectLayer(a.pose,combat.idleKey(k),not attacking)
        selectLayer(a.basic.body,n,attacking)
        selectLayer(a.basic.fx,1,attacking and f>=strike and f<16)
        if a.basic.fx and attacking then a.basic.fx[1].Alpha=math.max(0,1-math.abs(f-12)/5) end
        return
    end
    if a.monster then
        -- 弩箭和法球在抬手帧离手，近战的挥击在命中帧到达。
        local pose=1
        if attacking then
            local strike=a.melee and 10 or 7
            if f<4 then pose=2
            elseif f<strike then pose=3
            elseif f<15 then pose=4
            elseif f<19 then pose=2 end
        elseif k>=21 and k<=30 then pose=2 end
        selectLayer(a.pose,pose,true)
        return
    end
    if attacking then
        selectLayer(a.basic.body,f,true)
        selectLayer(a.basic.weapon,f,true)
        selectLayer(a.pose,k,false)
        selectLayer(a.prop,k,false)
    else
        selectLayer(a.pose,k,true)
        selectLayer(a.prop,k,true)
        selectLayer(a.basic.body,f,false)
        selectLayer(a.basic.weapon,f,false)
    end
    selectLayer(a.basic.fx,f,attacking)
    if a.aura then
        a.aura.Visible=not attacking and a.hp>0
    elseif a.fx then
        local j=1+math.floor((tick/20+remainder)*12+0.000001)%24
        selectLayer(a.fx,j,not attacking)
        if a.fx.shown then
            local p=troopTips[a.troopId][k]
            pos(a.fx[j],p[1]*168/320,p[2]*168/320)
        end
    end
end
local function layers(a,x,y,settled)
    if not a.pose then return end
    local stone=not showcase and not settled and a.stoneBy and tick<a.stoneUntil
    if a.stonePics then
        if stone then return end
        combat.clearStone(a)
    end
    local k=poseFrame(a.slot,tick/20+remainder)
    if a.idleStart then k=poseFrame(1,(tick-a.idleStart)/20+remainder) end
    attackLayers(a,k,settled)
    if stone then combat.freezeStone(a) end
    if a.compact or a.recruit or (not settled and a.motion and a.motion.kind=="basic" and not a.pose.shown) then return end
    local rateFX=({15,20,20,15})[a.art]
    display(a.fx,1+(math.floor(tick*rateFX/20)+a.slot*3)%24)
    local p=anchors[a.art][k]
    local scale=showcase and 1.6 or 1
    pos(a.aura,x+a.facing*p[1]*scale,y+p[2]*scale)
end
-- 大招独立演出时钟。人物、武器和术式各占一层，复用原容器的朝向。
combat.castLayout={
    swords={0,0,183},wheel={40,16,209},jade={78,-8,204},radish={75,0,179},
    meteor={125,-31,250},spirit={83,-18,208},mask={0,0,194},thunder={98,-7,226},
    dawn={106,-10,232},breeze={0,8,201},vortex={105,-45,187},sparks={88,-70,148},
    frost={16,49,238}, rain={86,-42,170}, rose={83,-36,166}, heal={5,39,195},
    guard={77,10,156}, formation={95,19,180}, triple={105,2,198},
    snipe={84,-6,156}, pierce={98,-6,155}, feather={89,0,196}, frostgun={148,9,196},
}
combat.castCache={}
function combat.bindUltimate(a)
    local u=combat.castCache[a.body]
    if not u then
        local name=a.art and artNames[a.art] or "U"..a.troopId
        local w,h=a.recruit and 235.2 or 252,a.recruit and 235.2 or 201.6
        local layout=combat.castLayout[a.kind]
        u={body=combatTrack(a.body,"Cast",name.."Body",a.compact and 8 or 24,w,h,4,"Ultimate"),
           fx=combatTrack(a.body,"Spell",name.."FX",a.compact and 4 or 9,layout[3],a.kind=="frost" and 78 or layout[3],a.kind=="frost" and 3 or 6,"Ultimate")}
        if not a.compact and a.art~=4 then u.weapon=combatTrack(a.body,"CastGear",name.."Weapon",24,w,h,5,"Ultimate") end
        for _,pic in ipairs(u.fx) do pos(pic,84+layout[1],84+layout[2]) end
        if a.kind=="rain" then
            u.area=combatTrack(a.body,"RainFall","DownpourFX",9,160,160,1,"Ultimate")
        elseif a.kind=="rose" then
            u.area=combatTrack(a.body,"Lantern","LanternFX",9,80,80,1,"Ultimate")
            u.bolt=combatTrack(a.body,"Bolt","Bolt",1,128,48,1,"Ultimate")
        elseif a.kind=="frost" then
            u.front=combatTrack(a.body,"CastFront",name.."Front",9,layout[3],78,6,"Ultimate")
            for i,pic in ipairs(u.fx) do
                pos(pic,84+layout[1],84+layout[2]-39)
                pos(u.front[i],84+layout[1],84+layout[2]+39)
            end
            u.ice=combatTrack(a.body,"Icicle","Icicle",1,64,28,1,"Ultimate")
        end
        combat.castCache[a.body]=u
    end
    a.ult=u
end
-- SSR 施法阶段用时停时钟，后续按战斗事件播放，全程不占用战斗随机数。
do
    local sea=child(duel,"Sea")
    local white=ColorQuad.new(255,255,255,255)
    local function rgb(r,g,b) return ColorQuad.new(round(r),round(g),round(b),255) end
    local function clamp(t) return math.max(0,math.min(1,t)) end
    local function ramp(t,l,r)
        local u=clamp((t-l)/(r-l))
        return u*u*(3-2*u)
    end
    local function mix(x,y,t) return x+(y-x)*t end
    -- 主光色与环境色。
    local presets={
        dawn   ={{255,114,36},{96,57,69}},
        breeze ={{136,255,213},{83,132,152}},
        vortex ={{44,255,204},{45,92,128}},
        sparks ={{255,156,49},{125,66,72}},
        meteor ={{255,189,55},{82,59,56}},
        spirit ={{255,86,62},{97,46,76}},
        mask   ={{32,255,218},{41,70,100}},
        thunder={{212,121,255},{72,48,129}}
    }
    local pools,live,tints={},{},{}
    local touched,previous={},{}
    local camera={zoom=1,x=0,y=0}
    combat.lens=camera
    combat.lights=live
    -- 只登记出场技能的本体、命中星和斩线。调色和滤镜均复用现有帧。
    function combat.bindLights(add)
        local seen={}
        local function bind(key,count,size)
            if not pools[key] then
                pools[key]=combatTrack(field,"Light_"..key.."_",key,count,size,size,8,"Radiance")
            end
            for i,pic in ipairs(pools[key]) do add(pic,"大招 · 动作特效",size,size,i) end
        end
        for _,a in ipairs(party) do
            if a.ssr and not a.empty and not seen[a.kind] then
                assert(presets[a.kind])
                seen[a.kind]=true
                bind(a.kind,8,320)
            end
        end
        if next(seen) then bind("Star",1,96) end
        if seen.dawn or seen.breeze or seen.meteor or seen.thunder then bind("Ray",1,256) end
    end
    local function draw(pic,x,y,w,h,z,alpha,angle,tint,dir,sy)
        if alpha<.012 or w<1 or h<1 then return end
        pic.RenderIndex=z
        pic.FillColor=tint or white
        pic.Size=Vector2.new(round(w),round(h))
        pic.Rotation=angle or 0
        pic.Scale=Vector2.new(dir or 1,sy or 1)
        pos(pic,x,y)
        pic.Alpha=clamp(alpha)
        if not pic.Visible then pic.Visible=true end
        touched[pic]=true
        live[#live+1]=pic
    end
    local function begin()
        for i=#live,1,-1 do live[i]=nil end
    end
    local function commit()
        for pic in pairs(previous) do
            if not touched[pic] then pic.Visible=false end
            previous[pic]=nil
        end
        previous,touched=touched,previous
    end
    local function view(z,x,y)
        local w,h=duel.Size.x,duel.Size.y
        local s=math.min(w/1430,h/720)
        camera.zoom,camera.x,camera.y=z,x,y
        field.Scale=Vector2.new(s*z,s*z)
        pos(field,w/2+s*x,h/2+s*y)
        local bg=1+(z-1)*.68
        sea.Scale=Vector2.new(bg,bg)
        pos(sea,w/2+s*x*.28,h/2+s*y*.28)
    end
    function combat.endLights()
        if not camera.active then return end
        begin()
        commit()
        for pic,original in pairs(tints) do pic.FillColor=original tints[pic]=nil end
        for _,v in ipairs(party) do if v.drawX then pos(v.shadow,v.drawX,v.drawY+65) end end
        sea.FillColor=camera.base
        camera.active=false
        view(1,0,0)
    end
    local function tintLayer(track,c)
        local q=track and track[track.index]
        if q and q.Visible then
            if not tints[q] then tints[q]=q.FillColor or white end
            q.FillColor=c
        end
    end
    -- 同一动作帧可被多个命中点复用。
    local projections={}
    local function copy(key,src)
        local p=projections[key]
        if not p then
            p=SandboxNode.new("UIImage",field)
            p.Name="Light_"..key
            p.IsAutoSize=false
            p.Visible=false
            p.Pivot=Vector2.new(.5,.5)
            p.IsTouchEventBlocked=false
            projections[key]=p
        end
        if p.Icon~=src.Icon then p.Icon=src.Icon end
        return p
    end
    -- 全场只给当前主特效分配一个原生高斯滤镜。旧端不支持时直接关闭。
    local soft={rank=0}
    local function soften()
        if soft.rank<.08 or soft.disabled then return end
        local p=copy("Soft",soft.src)
        if not soft.enabled then
            local ok,enabled=pcall(function()
                p.BlurSigma=4
                p.BlurFilter=true
                return p.BlurFilter==true
            end)
            soft.enabled=ok and enabled
            soft.disabled=not soft.enabled
            print("[BattleFX] UIImage blur "..tostring(soft.enabled))
            if soft.disabled then return end
        end
        draw(p,soft.x,soft.y,soft.w*1.08,soft.h*1.08,soft.z-1,soft.alpha*.48,soft.rot,white,soft.dir)
    end
    -- 颜色乘算只能衰减通道。压暗远处，靠近技能时恢复原亮度并保留元素色。
    local function illuminate(light,power)
        for _,v in ipairs(party) do
            if v.hp>0 then
                local dx,dy=v.drawX-light.x,v.drawY+65-light.floor
                local h=math.max(0,light.floor-light.y)
                local falloff=1/(1+(dx*dx+dy*dy*1.45)/67600+((h-90)/380)^2)
                local lit=clamp(light.e*falloff)
                local base=255*(1-power*.37*(1-lit))
                local function channel(i)
                    return base*(1-.52*lit*(1-light.c[i]/255))
                end
                local tint=rgb(channel(1),channel(2),channel(3))
                local body,gear=v.pose,v.prop
                if v.ult and v.ult.body.shown then body,gear=v.ult.body,v.ult.weapon
                elseif v.basic and v.basic.body.shown then body,gear=v.basic.body,v.basic.weapon end
                if not v.stonePics then tintLayer(body,tint) tintLayer(gear,tint) end
                local push=lit*18/(math.sqrt(dx*dx+dy*dy)+h*.65+24)
                pos(v.shadow,v.drawX+dx*push,v.drawY+65+dy*push*.46)
            end
        end
    end
    -- 施法只在时停中读演出时钟。恢复后按实际行动进度、命中和持续事件采样。
    local function launchView(a)
        local m=a.motion
        if not m or m.kind~=a.kind then return end
        if a.take and a.take.motion==m then return a.take end
        local b=m.victim
        a.take={motion=m,target=b,x=a.drawX,y=a.drawY,bx=b.drawX,by=b.drawY,hits={},rounds={}}
        return a.take
    end
    function combat.takeHit(a,b,kind,scale)
        local q=a.take
        if combat.skipping or not q or (kind~=a.kind and kind~="heal" and
            not (kind==nil and (tick<a.infusion or tick<a.maskUntil))) then return end
        local hits=q.hits
        hits[#hits+1]={at=tick,b=b,scale=scale,index=#q.rounds,k=kind or "basic",x=b.drawX,y=b.drawY}
    end
    function combat.takePulse(a,e,b)
        local q=a.take
        if q and not combat.skipping then
            q.rounds[e.index]={at=tick,b=b,x=b.drawX,y=b.drawY}
        end
    end
    local lensOwner
    local function shot(a,q,n,casting)
        local z,x,y,dy=1,640,360,0
        local function hold(i,j,k,l) return ramp(n,i,j)*(1-ramp(n,k,l)) end
        local kind=a.kind
        if kind=="dawn" then
            z=1+.105*hold(2,20,48,69)
            x=mix(q.x,q.bx+a.side*99,ramp(n,20,49))
            y=q.y
        elseif kind=="sparks" then
            z=1+.045*hold(4,30,46,65)
        elseif kind=="meteor" then
            z=1+.082*hold(9,42,46,72)
            x,y=640+a.side*262,389
            dy=9*hold(43,45,45,51)
        elseif kind=="spirit" then
            z=1+.092*hold(2,23,50,72)
            x,y=mix(q.x,q.bx,ramp(n,18,45)),mix(q.y,q.by,.55)
        elseif kind=="mask" then
            z=1+.16*hold(3,29,32,61)
            x,y=q.x,q.y
        elseif kind=="thunder" then
            z=1+.102*hold(60,71,73,92)
            x,y=q.bx,q.by
        end
        -- 同一时刻连放的前一个镜头提前回正，避免交接时跳切。
        if casting and #combat.queue>1 then z=mix(z,1,ramp(n,22,33)) end
        view(z,(640-x)*(z-1),(360-y)*(z-1)+dy)
    end
    local keyLight={}
    local function emit(a,q,n,now,casting)
        local kind,d=a.kind,a.side
        local c=presets[kind][1]
        local color=rgb(c[1],c[2],c[3])
        local b=q.target
        local ax,ay,bx,by=q.x,q.y,b.drawX,b.drawY
        if b.hp<=0 then bx,by=q.bx,q.by end
        local suffix="_"..a.id
        local function blit(id,src,x,y,w,h,z,alpha,dir,rot,tint)
            if alpha>.012 and src and src.Icon and src.Icon~="" then
                draw(copy(id..suffix,src),x,y,w,h,z,alpha,rot,tint,dir)
            end
        end
        local function cel(id,f,x,y,w,h,z,amp,dir,rot)
            if f<0 or f>=8 or amp<=.012 then return end
            local j=math.floor(f)+1
            local blend=ramp(f-j+1,.52,1)
            local function sample(k,weight)
                if k>8 or weight<.012 then return end
                local token=id..(k%2)
                blit(token,pools[kind][k],x,y,w,h,z,weight,dir,rot)
                local rank=weight*(casting and 4 or 1)*math.min(1,w*h/55000)
                if rank>soft.rank then
                    soft.rank,soft.src,soft.alpha=rank,pools[kind][k],weight
                    soft.x,soft.y,soft.w,soft.h,soft.z,soft.dir,soft.rot=x,y,w,h,z,dir,rot
                end
            end
            sample(j,amp*(1-blend))
            sample(j+1,amp*blend)
        end
        local function envelope(i,j,k) return ramp(n,i,j)*(1-ramp(n,j,k)) end
        local function source(x,y,f,e,weight)
            local rank=e*(weight or 1)*(casting and 4 or 1)
            if rank>keyLight.rank then
                keyLight.rank,keyLight.x,keyLight.y,keyLight.floor,keyLight.e,keyLight.c=rank,x,y,f,e,c
            end
        end
        local function art(id,x,y,w,h,z,alpha,angle)
            blit(id,a.ult.fx[1+math.floor(n/4)%4],x,y,w,h,z,alpha,d,angle)
        end
        local t=n-44
        local charge=envelope(0,16,33)
        if casting then
            source(ax+d*35,ay-15,ay+65,charge*.95)
            art("Charge",ax,ay-5,211,192,a.body.RenderIndex-1,charge*.78)
        end
        if kind=="dawn" then
            local s=ramp(n,16,55)
            local far=bx
            for _,v in ipairs(party) do
                if combat.inArea(kind,b,v) and d*(v.drawX-far)>0 then far=v.drawX end
            end
            if not q.far or n<40 then q.far=far end
            local x=mix(ax+d*24,q.far+d*202,s)
            local floor=mix(ay,by,s)
            local y=floor-53*math.sin(s*math.pi)
            local amp=ramp(n,11,21)*(1-ramp(n,46,57))
            local w=220+146*ramp(n,15,35)
            source(x,y,floor+65,amp*1.35)
            blit("Wake",pools.Ray[1],x-d*142,y+33,511,192,72,amp*.8,d,-2*d,color)
            cel("Bird",7*clamp((n-13)/40),x,y,w,w*.81,74,amp,d)
            if tick<a.infusion and a.hp>0 then
                art("Brand",a.drawX+d*55,a.drawY+5,118,110,a.body.RenderIndex+1,.72)
                source(a.drawX+d*45,a.drawY+15,a.drawY+65,.32)
            end
        elseif kind=="breeze" then
            local s=ramp(n,23,44)
            local x,y=mix(ax,bx,s),mix(ay,by,s)-50*math.sin(s*math.pi)
            local e=envelope(20,41,49)
            source(x,y,y+65,e)
            blit("Wind",pools.Ray[1],x-50*d,y,342,143,74,e,d,6*d,color)
            blit("WindTip",pools.Star[1],x,y,83,67,75,e,d,7)
            cel("Field",(n-13)/6,640-277*d,427,560,390,9,.86,d)
            if t>=0 and t<126 then
                for _,v in ipairs(party) do
                    if v.side==d and v.hp>0 then
                        cel("Bud"..v.id,1.5+math.sin(t*.15),v.drawX,v.drawY+37,180,103,v.body.RenderIndex-2,.58*(1-ramp(t,120,126)),d)
                    end
                end
            end
        elseif kind=="vortex" then
            local s=ramp(n,16,42)
            local x,y=mix(ax+d*67,640+266*d,s),mix(ay-31,420,s)
            local f=n<44 and 3*ramp(n,12,44) or n<135 and 3.4+1.3*math.sin(t*math.pi/18) or mix(4,7.9,ramp(n,135,151))
            local amp=ramp(n,12,24)*(1-ramp(n,135,151))
            source(x,y,y+70,amp*.81)
            cel("Eye",f,x,y,220+s*349,196+s*276,8,amp,d,-1.83*n*d)
        elseif kind=="sparks" then
            if n>=18 and n<146 and a.hp>0 then art("Clover",a.drawX-d*59,a.drawY-58,108,108,a.body.RenderIndex+1,.95) end
            for j=1,5 do
                local hit=q.rounds[j]
                local dt=hit and (now-hit.at)*1.5 or t-(j-1)*24
                if dt>=-16 and dt<15 and (hit or (dt<0 and a.hp>0)) then
                    local focus=hit and hit.b or combat.aim(a,false,"snipe")
                    if focus then
                        local u=clamp((dt+16)/16)
                        local x=mix(a.drawX+d*55,hit and hit.x or focus.drawX,u)
                        local y=mix(a.drawY-69,(hit and hit.y or focus.drawY)-8,u)-720*u*(1-u)
                        local size=dt<0 and 132 or 194
                        source(x,y,y+65,dt<0 and .64 or 1.32*(1-ramp(dt,3,14)))
                        cel("Bomb"..j,dt<0 and u*2.85 or 3+dt/3,x,y,size,size,74,ramp(dt,-16,-12),d)
                    end
                end
            end
        elseif kind=="meteor" then
            local s=clamp((n-9)/35)
            local x,y=mix(640-20*d,640+281*d,s*s),mix(-91,331,s*s)
            source(x,429,479,s^3*(1-ramp(n,46,70))*1.22)
            if n>=9 then cel("Rock",n<44 and 3.9*s or 4+t/4.3,x,y,382,359,74,1,d) end
            if t>=0 then blit("Quake",pools.Ray[1],x,479,803,325,8,.81*(1-ramp(t,0,9)),d,0,color) end
        elseif kind=="spirit" then
            local s,ret=ramp(n,14,45),ramp(n,45,64)
            local x=mix(mix(ax+d*25,bx,s),ax,ret)
            local y=mix(mix(ay,428,s)-47*math.sin(s*math.pi),ay,ret)
            local amp=ramp(n,11,21)*(1-ramp(n,58,66))
            source(x,y,y+65,amp)
            cel("Ghost",n<45 and 4*clamp((n-13)/32) or 4+(n-45)/5.3,x,y,273,244,74,amp,ret>.14 and -d or d)
        elseif kind=="mask" then
            cel("Veil",(n-4)/5.9,ax,ay-24,213,222,a.body.RenderIndex+2,n<28 and .91 or .64,d)
            if tick<a.maskUntil and a.hp>0 then
                source(a.drawX,a.drawY,a.drawY+65,.54)
                art("Aura",a.drawX,a.drawY-3,202,218,a.body.RenderIndex-1,.87)
                cel("Mask",3,a.drawX+d*12,a.drawY-31,70,69,a.body.RenderIndex+1,.88,d)
            end
        elseif kind=="thunder" then
            cel("Rune",5,ax+75*d,ay-54,153,146,74,envelope(12,29,43),d,n*2.3)
            for j,round in ipairs(q.rounds) do
                local dt=(now-round.at)*1.5
                if dt<5 then
                    local angle=({-33,35,1,-44,42})[j]
                    blit("Arc"..j,pools.Ray[1],640+d*284,426,734,181,72,1-ramp(dt,1,5),d,-d*angle,color)
                end
            end
            local dt=t-18
            local last=q.rounds[5]
            if dt>=-3 and dt<=10 and (dt<0 or last) then
                local x,y=last and last.x or bx,last and last.y or by
                source(x,y,y+65,1.48*envelope(59,62,73),2)
                cel("Final",dt<0 and 5 or 6+dt/6,x,y,327,293,77,.99,d)
            end
        end
        for idx,h in ipairs(q.hits) do
            local dt=(now-h.at)*1.5
            if dt>=0 and dt<18 then
                local v=h.b
                local x,y=h.x,h.y
                if v.hp>0 then x,y=v.drawX,v.drawY end
                local id=tostring(v.id).."_"..(idx%3)
                local z=v.body.RenderIndex
                if h.k=="heal" then
                    local alpha=1-ramp(dt,9,18)
                    if kind=="breeze" then
                        cel("Heal"..id,dt*.43,x,y+10,212,175,z-2,alpha,d)
                    else
                        blit("Return",pools.Star[1],x,y-30-dt*3,72,74,z+2,alpha,1,dt*4,rgb(144,255,168))
                    end
                else
                    local w=h.scale>.8 and 178 or h.scale>.3 and 140 or 93
                    local alpha=(1-clamp(dt/11))^2
                    blit("Flash"..id,pools.Star[1],x,y,w,w*.92,z+4,alpha,1,23+dt*5)
                    if kind=="thunder" and h.scale<.5 then
                        cel("Strike"..id,h.index-1,x,y,192+dt*11,169,73,.92*(1-ramp(dt,1,5)),d)
                    elseif kind=="breeze" then
                        blit("WindHit",pools.Ray[1],x,y,271,154,z+3,1-ramp(dt,0,9),d,-49*d,color)
                    elseif kind=="sparks" and h.scale<.5 or kind=="vortex" or kind=="spirit" or kind=="mask" or h.k=="basic" then
                        blit("Contact"..id,a.ult.fx[math.min(4,1+math.floor(dt/3))],x,y,w*1.16,w*1.17,z+3,
                            (1-ramp(dt,4,12))*.92,d)
                    end
                end
            end
        end
    end
    function combat.resetTakes()
        for _,a in ipairs(party) do a.take=nil end
        lensOwner=nil
        combat.endLights()
    end
    local lengths={dawn=165,breeze=183,vortex=153,sparks=159,meteor=82,spirit=74,mask=255,thunder=93}
    function combat.renderTakes(now,actor)
        local any=false
        local power,tone=0,nil
        keyLight.rank,keyLight.e,soft.rank=0,0,0
        keyLight.x,keyLight.y,keyLight.floor,keyLight.c=640,360,425,{255,255,255}
        local function prepare()
            if any then return end
            any=true
            if not camera.active then camera.active=true camera.base=sea.FillColor or white end
            begin()
        end
        local ownerDrawn=false
        for _,a in ipairs(party) do
            local q=a.take
            if q then
                local casting=a==actor
                local n
                if casting then n=33*clamp(combat.elapsed/combat.castDuration)
                elseif q.at then n=44+(now-q.at)*1.5
                elseif a.motion==q.motion and a.hp>0 then
                    n=33+11*clamp((now-q.motion.start)/q.motion.half)
                    q.target=q.motion.victim
                else a.take=nil end
                if n and n>=lengths[a.kind] then a.take=nil
                elseif n and (casting or not actor or q.at) then
                    prepare()
                    emit(a,q,n,now,casting)
                    if lensOwner==a then shot(a,q,n,casting) ownerDrawn=true end
                    local p=ramp(n,0,10)*(1-ramp(n,a.kind=="thunder" and 65 or 45,a.kind=="thunder" and 85 or 67))
                    if a.kind=="vortex" then p=p+.35*ramp(n,45,67)*(1-ramp(n,131,151)) end
                    if p>power then power,tone=p,presets[a.kind][2] end
                end
            end
        end
        if not any then combat.endLights() return end
        if not ownerDrawn then view(1,0,0) end
        local u=tone or {255,255,255}
        local exposure=power*.74*(1-.52*clamp(keyLight.e))
        sea.FillColor=rgb(mix(255,u[1],exposure),mix(255,u[2],exposure),mix(255,u[3],exposure))
        for pic,original in pairs(tints) do pic.FillColor=original tints[pic]=nil end
        illuminate(keyLight,power)
        soften()
        commit()
    end
    function combat.lightFrame(a)
        launchView(a)
        lensOwner=a
        combat.renderTakes(tick,a)
    end
    function combat.takeImpact(a,m,b)
        if combat.skipping or not a.ssr or m.kind~=a.kind then return end
        local q=a.take
        if q and q.motion==m then q.at,q.target,q.bx,q.by=tick,b,b.drawX,b.drawY end
    end
end
-- 镜头只跟战场，角标反向补偿平移和缩放，文字始终正向。
do
    local elements={["火"]="Pyro",["水"]="Hydro",["风"]="Anemo",["雷"]="Electro",
        ["草"]="Dendro",["冰"]="Cryo",["岩"]="Geo"}
    local portraits,slashes,waves={},{},{}
    local name=SandboxNode.new("UITextLabel",field)
    name.Name="BurstTitle"
    name.Pivot=Vector2.new(.5,.5)
    name.FillColor=ColorQuad.new(0,0,0,0)
    name.TitleColor=ColorQuad.new(255,248,218,255)
    name.OutlineEnable=true
    name.OutlineColor=ColorQuad.new(8,14,35,255)
    name.OutlineSize=3
    name.TextHAlignment=Enum.TextHAlignment.Center
    name.TextVAlignment=Enum.TextVAlignment.Center
    name.IsAutoSize=Enum.AutoSizeType.SHRINK
    name.Size=Vector2.new(316,80)
    name.FontSize=56
    name.AutoTranslator=false
    name.Visible=false
    name.RenderIndex=154
    name.IsTouchEventBlocked=false
    local current,tailActor,tailTime
    local bannerDuration=combat.castDuration+.30
    function combat.bindCut(a,sequence)
        local key=a.art and artNames[a.art] or "U"..a.troopId
        local e=assert(elements[a.element])
        if not portraits[key] then
            portraits[key]=combatTrack(field,"Portrait"..key,key,3,208,176,153,"CutIn",140)
            waves[key]=combatTrack(field,"Wave"..key,key.."FX",a.compact and 4 or 9,250,a.kind=="frost" and 51 or 98,152,"Ultimate",140)
        end
        if not slashes[e] then
            slashes[e]=combatTrack(field,"Slash"..e,e,1,636,126,151,"CutIn",140)
        end
        a.cut={face=portraits[key],slash=slashes[e],wave=waves[key],title=name}
        sequence(a.cut.face,a.name.." · 头像",320,272)
        sequence(a.cut.slash,a.element.."元素 · 演出",960,200)
        -- 复用施法的九帧特效纹理，另设节点以独立控制背景扫光。
        sequence(a.cut.wave,a.skill,256,a.ult.front and 128 or 256)
    end
    function combat.hideCut()
        tailActor,tailTime=nil,nil
        if not current then return end
        selectLayer(current.face,1,false)
        selectLayer(current.slash,1,false)
        selectLayer(current.wave,1,false)
        name.Visible=false
        current=nil
    end
    function combat.drawCut(a,f,k,age)
        local c=a.cut
        if not c then combat.hideCut() return end
        local dir=a.side
        if current~=c then
            combat.hideCut()
            current=c
            name.Title=a.skill
        end
        local t=(age or combat.elapsed)/bannerDuration
        local intro=math.max(0,1-t/.14)^3
        local out=math.max(0,(t-.84)/.16)^2
        local flash=math.max(0,1-math.abs(t-.30)/.16)
        local alpha=math.min(1,.4+9*t,math.max(0,(1-t)*8))
        local edge=dir==1 and 0 or 1280
        local lens=combat.lens
        local function anchor(pic,x,y)
            pos(pic,640+(x-640-lens.x)/lens.zoom,360+(y-360-lens.y)/lens.zoom)
        end
        local function draw(track,i,x,y,sx,sy,opacity)
            if combat.playable(track[i]) then selectLayer(track,i,true) end
            local pic=track[track.index]
            anchor(pic,edge+dir*x,y)
            pic.Scale=Vector2.new(dir*sx/lens.zoom,sy/lens.zoom)
            pic.Alpha=opacity*alpha
        end
        local w=1-.38*intro+.028*flash-.23*out
        draw(c.slash,1,29+318*w-12*intro,131,w,1-.28*intro-.26*out,1)
        draw(c.wave,math.min(k,#c.wave),175+t*395-32*intro,143-2*math.sin(t*math.pi),1.33+.55*flash,1,.68)
        local scale=.93+.065*t+.06*flash-.13*intro-.08*out
        draw(c.face,f<=5 and 1 or f<=18 and 2 or 3,(dir==1 and 185 or 221)-17*intro+9*t-14*out,191-88*scale,scale,scale,1)
        anchor(name,edge+dir*((dir==1 and 436 or 460)-54*intro-25*out),143)
        local zoom=(1+.075*flash-.12*intro)/lens.zoom
        name.Scale=Vector2.new(zoom,zoom)
        name.Alpha=alpha
        name.Visible=true
    end
    -- 收招后仅横幅继续退场。新演出复用同一个位置，不排队、不延长时停。
    function combat.finishCut(a)
        if current and current==a.cut then tailActor,tailTime=a,combat.castDuration end
    end
    function combat.advanceCut(delta)
        if not tailActor then return end
        tailTime=tailTime+delta
        if tailTime>=bannerDuration-1e-8 then combat.hideCut()
        else combat.drawCut(tailActor,24,9,tailTime) end
    end
end
function combat.showFrame()
    local a=combat.queue[1]
    local f=math.min(24,1+math.floor(combat.elapsed*24/combat.castDuration+.000001))
    local m=a.motion
    if m.contactCast then
        local t=math.min(1,combat.elapsed/.15)
        t=t*t*(3-2*t)
        local x,y=combat.stride(a,m,0)
        a.drawX=m.fromX+(x-m.fromX)*t
        a.drawY=m.fromY+(y-m.fromY)*t
        pos(a.body,a.drawX,a.drawY)
        pos(a.shadow,a.drawX,a.drawY+65)
        combat.placeMeters()
        combat.depthOrder()
        combat.drawNotices(tick)
        f=1+math.floor(math.max(0,combat.elapsed-.15)*24/(combat.castDuration-.15)+.000001)
        f=math.min(f,24)
    end
    local k=1+math.floor((f-1)*9/24)
    local u=a.ult
    local pose=f
    if a.compact then
        pose=1+math.floor((f-1)/3)
        k=math.min(4,1+math.floor(math.max(0,f-8)/4))
    end
    local ready=combat.playable(u.body[pose]) and (not u.weapon or combat.playable(u.weapon[f]))
    if ready then
        selectLayer(u.body,pose,true)
        selectLayer(u.weapon,f,true)
        selectLayer(a.pose,1,false)
        selectLayer(a.prop,1,false)
        if a.aura then a.aura.Visible=false else selectLayer(a.fx,1,false) end
    elseif a.waitFrame~=f then
        a.waitFrame=f
        print("[BattleLoad] held "..a.name.." frame "..f)
    end
    local fxReady=(combat.playable(u.fx[k]) and (not u.front or combat.playable(u.front[k])))
    if fxReady and not a.ssr then
        u.fx[k].Alpha=math.min(1,math.max(0,(f-(a.compact and 7 or 1))/5),(24-f)/5)
        if a.compact and a.kind~="swords" then
            local b=a.motion.victim
            local p=math.min(1,math.max(0,(f-10)/10))
            local dest=b
            local dx=(dest.drawX-a.drawX)*a.side
            local dy=dest.drawY-a.drawY
            pos(u.fx[k],84+76*(1-p)+dx*p,84-38*(1-p)+dy*p)
        end
        selectLayer(u.fx,k,true)
        if u.front then
            u.front[k].Alpha=u.fx[k].Alpha
            selectLayer(u.front,k,true)
        end
    end
    if a.ssr then combat.lightFrame(a) end
    combat.drawCut(a,f,k)
    if not a.ssr then combat.cue(a,f,fxReady and k or u.fx.index) end
end
function combat.closeCast(cancel)
    if cancel or #combat.queue>1 then combat.endLights() end
    combat.clearCue()
    local a=combat.queue[1]
    local u=a.ult
    local carry=remainder
    remainder=0
    a.idleStart,a.waitFrame=tick,nil
    layers(a,a.drawX,a.drawY)
    selectLayer(u.body,1,false)
    selectLayer(u.weapon,1,false)
    selectLayer(u.fx,1,false)
    selectLayer(u.front,1,false)
    remainder=carry
    combat.elapsed=0
    table.remove(combat.queue,1)
    if #combat.queue==0 then combat.queue=nil end
    if cancel or combat.queue then combat.hideCut() else combat.finishCut(a) end
    -- 声音在开招时确定速度；中途切速只作用于下一段，以免剪断本次演出。
    if not cancel then remainder=remainder*rate/combat.castRate end
    combat.castRate=combat.queue and not cancel and rate or nil
    if not cancel then combat.sound.cast(combat.queue and combat.queue[1],rate) end
end
function combat.openCasts()
    local q
    for _,a in ipairs(party) do
        local m=a.motion
        if a.hp>0 and a.ult and m and m.start==tick and m.kind~="basic" then
            q=q or {}
            q[#q+1]=a
        end
    end
    if not q then return end
    -- 独立随机流只打乱演出队列，保留同一逻辑步的目标、伤害及治疗结算。
    for i=#q,2,-1 do
        if not combat.showSeed then
            combat.showSeed=(os and os.time and os.time() or math.floor(math.random()*2147483645))+1
        end
        combat.showSeed=(combat.showSeed*16807.0)%2147483647
        local j=1+math.floor(combat.showSeed*i/2147483647)
        q[i],q[j]=q[j],q[i]
    end
    -- 同步推进演出随机流，避免无 os.time 环境的首个同帧大招改变后续闪避和暴击。
    if combat.skipping then
        for _,v in ipairs(q) do v.idleStart=tick end
        return
    end
    combat.hideCut()
    combat.queue,combat.elapsed,combat.castRate=q,0,rate
    combat.sound.cast(q[1],rate)
    local carry=remainder
    remainder=0
    for _,a in ipairs(party) do
        if a.hp>0 then layers(a,a.drawX,a.drawY) end
    end
    renderCombat()
    remainder=carry
end
local function gain(a,amount)
    if a.monster then return end
    a.energy=math.min(a.cost,a.energy+amount*a.charge)
    if a.energy>a.cost-0.000001 then a.energy=a.cost end
    if not combat.skipping then combat.syncEnergy(a) end
end
function combat.syncEnergy(a)
    if a.monster then a.width=0 a.mana.Visible=false return end
    local width=math.floor(112*a.energy/a.cost)
    if width~=a.width then
        a.width=width
        a.mana.Visible=width>0
        if width>0 then
            a.mana.Size=Vector2.new(width,6)
            pos(a.mana,2,18)
        end
    end
end
local function bars(a)
    local live=a.hp>0
    if not live then a.motion=nil combat.clearStone(a) end
    if combat.skipping then return end
    a.stat.Visible=live
    a.body.Visible=live
    if a.aura then a.aura.Visible=live and not a.motion end
    a.shadow.Visible=live
    if live then
        a.life.Size=Vector2.new(math.max(1,math.floor(112*(a.hp/a.max))),9)
        pos(a.life,2,6)
    end
end
-- 同一逻辑步共用开步状态。所有命中、治疗和状态先登记，最后一起结算。
function combat.record(b)
    local r=combat.pending[b]
    if not r then
        r={damage=0,heal=0}
        combat.pending[b]=r
    end
    return r
end
function combat.heal(b,amount)
    local r=combat.record(b)
    r.heal=r.heal+amount
end
function combat.resolve()
    for _,b in ipairs(party) do
        local r=combat.pending[b]
        if r then
            combat.pending[b]=nil
            local absorbed=math.min(b.shield,r.damage)
            b.shield=b.shield-absorbed
            if absorbed>0 then
                b.shieldFlash=tick
                if b.shield==0 then b.shieldUntil=0 end
            end
            local dealt=r.damage-absorbed
            local lost=math.min(b.hp,dealt)
            local restored=math.min(r.heal,b.max-b.hp+lost)
            b.hp=math.min(b.max,math.max(0,b.hp-dealt+r.heal))
            if r.drain and b.hp>0 then b.hp=math.max(1,b.hp-r.drain) end
            if lost>0 and b.hp>0 then b.shake=tick+4 end
            if lost>0 and b.hp>0 and not b.monster then
                local recent=b.recent
                while recent[1] and recent[1].time<=tick-20 do
                    b.received=b.received-recent[1].value
                    table.remove(recent,1)
                end
                local extra=math.min(10-b.received,30.0*lost/b.max)
                if extra>0 then
                    b.received=b.received+extra
                    recent[#recent+1]={time=tick,value=extra}
                    gain(b,extra)
                end
            end
            if b.hp>0 then
                if restored>0 then combat.notice(b,"+"..restored,"heal","heal") end
                if r.shield then
                    combat.notice(b,"护盾","shield")
                    b.shield=math.max(b.shield,r.shield)
                    b.shieldUntil=tick+120
                    b.shieldFlash=tick
                end
                if r.stone then
                    b.stoneUntil,b.stoneBy=tick+23,r.stone
                    combat.notice(b,"石化","bad")
                end
                if r.guard then
                    b.guard=tick+50
                    combat.notice(b,"嘲讽·减伤","buff")
                end
                if r.armor then
                    b.armorUntil=tick+80
                    combat.notice(b,"防御提升","buff")
                end
                if r.shred then
                    b.shredUntil=tick+80
                    combat.notice(b,"防御降低","bad")
                end
            else
                b.shield,b.shieldUntil,b.shieldFlash=0,0,nil
                b.guard,b.armorUntil,b.shredUntil=0,0,0
                if b.rainAt and tick<b.rainAt then b.rainAt=nil end
            end
            bars(b)
        end
    end
end
local function target(a,healing,kind)
    local pick,best=nil,999
    for _,b in ipairs(party) do
        if b.hp>0 and (a.side==b.side)==healing then
            local same=a.slot and b.slot%2==a.slot%2
            local score
            if healing then score=b.hp/b.max
            elseif b.guard>=tick and b.guard>0 then score=-1
            elseif kind=="snipe" or kind=="sparks" then score=b.hp/b.max
            else score=(b.slot>2 and 2 or 0)+(same and 0 or 1) end
            if score<best then pick,best=b,score end
        end
    end
    return pick
end
-- 只有宠物等级参与技能成长。被动在每局属性重置之后应用一次，主动按战斗步数冷却。
combat.aim=target
local petSkills={
    spring={name="泉涌",kind="active",cd=8,apply=function(side,lv)
        local b=target({side=side},true)
        if not b or b.hp>=b.max then return false end
        local fraction=0.08+0.08*(lv-1)/(lv+49)
        combat.heal(b,round(b.max*fraction))
        return true
    end},
    resonance={name="最佳伙伴",kind="passive",apply=function(side,lv)
        local bonus=0.05+0.05*(lv-1)/(lv+49)
        for _,a in ipairs(party) do
            if a.side==side and not a.monster then
                if a.charge<2.5 then combat.notice(a,"充能提升","buff") end
                a.charge=math.min(2.5,a.charge+bonus)
            end
        end
    end}
}
local activePets={}
-- 独立的开场时钟。双方同时施放，战斗 tick、能量、行动条和冷却一律从归位后起算。
do
    local duration,impactAt=2,.95
    local slotUI={}
    local function ease(t,a,b)
        local k=math.max(0,math.min(1,(t-a)/(b-a)))
        return k*k*(3-2*k)
    end
    local function image(owner,key,path,z)
        local q=SandboxNode.new("UIImage",field)
        q.Name="Support"..owner.id..key
        q.IsAutoSize=false
        q.Visible=false
        q.IsTouchEventBlocked=false
        q.Pivot=Vector2.new(.5,.5)
        q.RenderIndex=z
        q.Icon="sandboxId://Story/"..path..".png"
        owner[#owner+1]=q
        return q
    end
    local function prepare(side)
        if slotUI[side] then return slotUI[side] end
        local ui={id=side==1 and "Left" or "Right",streams={}}
        slotUI[side]=ui
        ui.banner=image(ui,"Banner","Banner",112)
        local q=SandboxNode.new("UITextLabel",field)
        q.Name="Support"..ui.id.."Title"
        q.Visible=false
        q.IsTouchEventBlocked=false
        q.AutoTranslator=false
        q.Pivot=Vector2.new(.5,.5)
        q.FillColor=ColorQuad.new(0,0,0,0)
        q.TitleColor=ColorQuad.new(255,236,170,255)
        q.OutlineEnable=true
        q.OutlineColor=ColorQuad.new(10,18,40,255)
        q.OutlineSize=3
        q.TextHAlignment=Enum.TextHAlignment.Center
        q.TextVAlignment=Enum.TextVAlignment.Center
        q.IsAutoSize=Enum.AutoSizeType.SHRINK
        q.FontSize=36
        q.Size=Vector2.new(312,54)
        q.RenderIndex=114
        ui.title=q
        ui[#ui+1]=q
        return ui
    end
    local function put(q,x,y,w,h,alpha,angle)
        if alpha<.01 then q.Visible=false return end
        pos(q,x,y)
        q.Size=Vector2.new(w,h)
        q.Alpha=math.min(1,alpha)
        q.Rotation=angle or 0
        q.Visible=true
    end
    local function stream(ui,a,t,x0,y0)
        local nodes=ui.streams[a.id]
        if not nodes then
            nodes={}
            for i=1,3 do
                nodes[i]=image(ui,"Spark"..a.id.."_"..i,i==1 and "Worlds/Wishlight" or "Worlds/GoldFlare",103-i)
            end
            ui.streams[a.id]=nodes
        end
        local d=a.side
        local begin=.42+.035*(a.slot-1)
        local x1,y1=a.x-d*26,a.y-15
        for j,q in ipairs(nodes) do
            local at=t-(j-1)*.046
            local p=ease(at,begin,impactAt)
            local arc=4*p*(1-p)
            local x=x0+(x1-x0)*p+d*(a.slot%2==0 and 62 or -32)*arc
            local y=y0+(y1-y0)*p-58*arc
            local hit=ease(at,impactAt,1.39)
            local size=j==1 and 44+26*arc+36*math.sin(hit*math.pi) or 36-j*5
            local alpha=ease(at,begin,begin+.1)*(1-hit)
            put(q,x+d*(j-2)*hit*60,y-68*hit,size,size,alpha,(j==1 and 100*p or 0)+hit*55)
        end
    end
    local function draw(entry,t)
        local side,ui=entry.side,entry.ui
        local lift=ease(t,0,.44)*(1-ease(t,1.48,duration))
        local x=640-side*(formation[5][1]-39*lift)
        local y=formation[5][2]+(118-formation[5][2])*lift-13*math.sin(t*6.28)*lift
        local v=petViews[side]
        if v and v.enabled then
            local size=1+lift*(.36+.16*math.sin(math.pi*ease(t,.33,.97)))
            v.root.RenderIndex=115
            v.root.Scale=Vector2.new(side*size,size)
            pos(v.root,x,y)
        end
        local alpha=ease(t,.08,.34)*(1-ease(t,1.35,1.68))
        local cx=640-side*(283+65*(1-alpha))
        put(ui.banner,cx,93,491,86,alpha)
        pos(ui.title,cx,98)
        ui.title.Alpha=alpha
        ui.title.Visible=alpha>.01
        for _,a in ipairs(party) do
            if a.hp>0 and a.side==side and (entry.skill.kind=="active" and a==entry.target or
               entry.skill.kind=="passive" and not a.monster) then
                stream(ui,a,t,x+side*47,y+4)
            end
        end
    end
    function combat.clearSupport()
        local opening=combat.opening
        if not opening then return end
        for _,entry in ipairs(opening) do
            for _,q in ipairs(entry.ui) do q.Visible=false end
            local side=entry.side
            local v=petViews[side]
            if v and v.enabled then
                v.root.RenderIndex=9
                v.root.Scale=Vector2.new(side,1)
                pos(v.root,640-side*formation[5][1],formation[5][2])
            end
        end
        combat.opening=nil
    end
    local function apply(opening)
        if opening.applied then return end
        opening.applied=true
        for _,entry in ipairs(opening) do
            entry.skill.apply(entry.side,entry.lv)
        end
        combat.resolve()
    end
    local function ready()
        clock.Visible,clockPlate.Visible=true,true
        print("[Battle] start 4v4 Lv."..level)
    end
    function combat.beginSupport()
        activePets={}
        local opening={time=0}
        for side=1,-1,-2 do
            local pet=(combat.practice and combat.practice.pets or petLineup)[side]
            if pet then
                assert(petRarities[pet.rarity],"Invalid pet rarity")
                local skill=assert(petSkills[pet.skill],"Invalid pet skill")
                local lv=pet.level
                assert(type(lv)=="number" and lv>=1 and lv%1==0,"Invalid pet level")
                local ui=prepare(side)
                ui.title.Title=pet.name.." · "..skill.name
                local entry={side=side,skill=skill,lv=lv,ui=ui}
                opening[#opening+1]=entry
                if skill.kind=="active" then
                    assert(skill.cd>0,"Invalid pet cooldown")
                    entry.target=target({side=side},true)
                    local period=math.max(1,math.ceil(skill.cd*20))
                    activePets[#activePets+1]={side=side,level=lv,apply=skill.apply,period=period,due=period}
                end
            end
        end
        if #opening==0 then ready() return end
        combat.opening=opening
        clock.Visible,clockPlate.Visible=false,false
        for _,entry in ipairs(opening) do draw(entry,0) end
        print("[PetSupport] begin "..#opening)
    end
    function combat.advanceSupport(delta)
        local opening=combat.opening
        local t=opening.time+delta
        opening.time=t
        if t>=impactAt-1e-8 then apply(opening) end
        if t>=duration-1e-8 then
            combat.clearSupport()
            combat.clearNotices()
            if not combat.skipping then renderPets(0) end
            ready()
            return math.max(0,t-duration)
        end
        renderPets(t)
        for _,entry in ipairs(opening) do draw(entry,t) end
        if opening.applied then combat.drawNotices(math.max(0,(t-impactAt)*20)) end
    end
end
local function stepPets()
    for _,p in ipairs(activePets) do
        if tick>=p.due and p.apply(p.side,p.level) then p.due=tick+p.period end
    end
end
local function friendlySkill(kind)
    return kind=="heal"
end
local function hit(a,b,scale,kind)
    if not b or b.hp<=0 then return end
    if kind~="snipe" and math.random()<b.dodge then return false end
    combat.sound.cue(a,"Hit",kind~=nil)
    emitHit(element(a,"basic"),b,a.side)
    if a.ssr then combat.takeHit(a,b,kind,scale)
    elseif kind and kind~="rain" then combat.contact(a,b,kind) end
    local chance=math.min(.8,a.crit+(kind=="rain" and .10 or 0))
    local defense=b.def
    if b.armorUntil>=tick and b.armorUntil>0 then defense=defense*1.50 end
    if b.shredUntil>tick then defense=defense*.85 end
    if kind=="pierce" then defense=defense*.75 end
    local r=combat.record(b)
    r.damage=r.damage+damage(a,b,scale*(tick<(b.swordsUntil or 0) and .85 or 1),math.random()<chance,b.guard>=tick and b.guard>0,defense)
    if kind=="rose" then r.shred=true end
    if kind=="meteor" then r.stone=a end
    -- 只记录实际命中的元素，下一逻辑步开始为全场风眼染色。
    if a.element=="水" or a.element=="火" or a.element=="冰" or a.element=="雷" then
        for _,e in ipairs(combat.events) do
            if e.kind=="vortex" and not e.absorbed and e.actor.side==a.side and combat.inArea("vortex",e.victim,b) then
                e.absorbed,e.absorbAt=a.element,tick
            end
        end
    end
    return true
end
-- 已命中的范围技能保留落点。冰棱和近战连段随施法者阵亡而结束。
function combat.pulse(e)
    local a,b,k=e.actor,e.victim,e.kind
    if a.hp<=0 and k~="rain" and k~="rose" and k~="breeze" and k~="vortex" then return false end
    if k=="radish" then
        local ally=target(a,true)
        if ally then
            combat.heal(ally,round(a.max*.07))
            combat.contact(a,ally,k)
        end
        hit(a,target(a,false),.32,k)
    elseif k=="wheel" or k=="jade" or k=="thunder" then
        if b.hp<=0 then b=target(a,false) e.victim=b end
        if not b then return false end
        if k=="thunder" then combat.takePulse(a,e,b) end
        if k=="jade" then
            hit(a,b,.48,k)
        else
            for _,v in ipairs(party) do
                if combat.inArea(k,b,v) then
                    local scale=k=="wheel" and (v==b and .60 or .24) or .12
                    hit(a,v,scale,k)
                end
            end
            if k=="thunder" and e.index==5 then hit(a,b,.85,k) end
        end

    elseif k=="breeze" then
        for _,v in ipairs(party) do
            if v.side==a.side and v.hp>0 then
                local amount=e.index==1 and .95 or .25
                combat.heal(v,round(a.atk*amount))
                combat.takeHit(a,v,"heal",amount)
            end
        end
    elseif k=="vortex" then
        local main
        for _,v in ipairs(party) do
            if combat.inArea(k,b,v) and (not main or v==b) then main=v end
        end
        if not main then return false end
        for _,v in ipairs(party) do
            if combat.inArea(k,b,v) then
                local boost=e.absorbed and tick>e.absorbAt and .05 or 0
                hit(a,v,(v==main and .30 or .12)+boost,k)
            end
        end
    elseif k=="sparks" then
        local focus=target(a,false,"snipe")
        if not focus then return false end
        combat.takePulse(a,e,focus)
        for _,v in ipairs(party) do
            if combat.inArea(k,focus,v) then hit(a,v,v==focus and .55 or .15,k) end
        end
    elseif k=="frost" then
        if e.index>1 then b=target(a,false) end
        if not b then return false end
        hit(a,b,.52,k)
        for _,v in ipairs(party) do
            if v~=b and combat.inArea(k,b,v) then hit(a,v,.19,k) end
        end
    elseif k=="rain" then
        for _,v in ipairs(party) do
            if combat.inArea(k,b,v) then
                hit(a,v,v==b and .43 or .21,k)
            end
        end
    elseif k=="rose" then
        -- 首击从当前目标开始，覆盖所有存活敌人后才开始新一轮。
        local choice
        for j=0,3 do
            local slot=(e.cursor+j-1)%4+1
            local v=party[(a.side==1 and 4 or 0)+slot]
            if v.hp>0 then choice=v break end
        end
        if not choice then return false end
        e.cursor=choice.slot%4+1
        a.zap=choice
        hit(a,choice,.57,k)
    else
        if b.hp<=0 then return false end
        hit(a,b,e.rates[e.index],k)
    end
    e.index=e.index+1
    e.due=tick+e.period
    return e.index<=e.count
end
function combat.start(a,b,k,count,period,rates)
    if k=="frost" or k=="rose" or k=="vortex" or k=="breeze" or k=="sparks" then
        for i=#combat.events,1,-1 do
            local v=combat.events[i]
            if v.actor==a and v.kind==k then table.remove(combat.events,i) end
        end
    end
    local e={actor=a,victim=b,kind=k,index=1,count=count,period=period,rates=rates,cursor=b.slot}
    if combat.pulse(e) then combat.events[#combat.events+1]=e end
end
function combat.advance()
    for i=#combat.events,1,-1 do
        local e=combat.events[i]
        if tick>=e.due and not combat.pulse(e) then table.remove(combat.events,i) end
    end
end
local function impact(a,m)
    local b,kind=m.victim,m.kind
    if kind~="rain" and (b.hp<=0 or (a.side==b.side)~=friendlySkill(kind)) then
        b=target(a,friendlySkill(kind),kind)
        if b then m.victim=b end
    end
    if not b then return end
    combat.takeImpact(a,m,b)
    if kind=="basic" then
        local masked=tick<(a.maskUntil or 0)
        hit(a,b,masked and 1.65 or tick<(a.infusion or 0) and 1.30 or 1)
        if masked then
            for _,v in ipairs(party) do
                if v~=b and combat.inArea("wheel",b,v) then hit(a,v,.35,"mask") end
            end
            local r=combat.record(a)
            r.drain=round(a.max*.02)
        end
        -- 协同剑雨只响应普通攻击，不能递归触发。共享行秋自己的触发间隔。
        for _,v in ipairs(party) do
            if v.side==a.side and v.hp>0 and v.kind=="swords" and tick<v.swordsUntil and
                v.rainCharges>0 and tick>=v.nextSword and tick>=v.stoneUntil then
                v.nextSword,v.rainCharges=tick+16,v.rainCharges-1
                hit(v,b,.68,"swords")
            end
        end
        gain(a,5)
    elseif kind=="swords" then
        a.swordsUntil,a.rainCharges,a.nextSword=tick+120,6,tick
        combat.notice(a,"雨帘剑·减伤","shield")
    elseif kind=="wheel" then
        a.fieldAt=tick
        combat.start(a,b,kind,5,20)
    elseif kind=="jade" then combat.start(a,b,kind,6,3)
    elseif kind=="radish" then combat.start(a,b,kind,5,20)
    elseif kind=="meteor" then
        for _,v in ipairs(party) do
            if combat.inArea(kind,b,v) then hit(a,v,.96,kind) end
        end
    elseif kind=="spirit" then
        local amp=a.hp*2<=a.max and 1.4 or 1
        for _,v in ipairs(party) do
            if combat.inArea(kind,b,v) and hit(a,v,(v==b and 2.10 or .85)*amp,kind) then
                combat.heal(a,round(a.max*.07*amp))
                combat.takeHit(a,a,"heal",.07*amp)
            end
        end
    elseif kind=="mask" then
        a.maskUntil=tick+140
        combat.notice(a,"普攻强化","buff")
    elseif kind=="thunder" then combat.start(a,b,kind,5,3)

    elseif kind=="dawn" then
        a.infusion=tick+80
        combat.notice(a,"火附魔","buff")
        for _,v in ipairs(party) do
            if combat.inArea(kind,b,v) then hit(a,v,v==b and 1.90 or 1.00,kind) end
        end
    elseif kind=="breeze" then
        a.fieldAt=tick
        hit(a,b,1.25,kind)
        combat.start(a,b,kind,5,20)
    elseif kind=="vortex" then
        a.fieldAt,a.eye=tick,b
        combat.start(a,b,kind,6,12)
    elseif kind=="sparks" then
        a.fieldAt=tick
        combat.start(a,b,kind,5,16)
    elseif kind=="guard" then
        combat.record(a).guard=true
        hit(a,b,1.25,kind)
    elseif kind=="formation" then
        combat.record(a).armor=true
        hit(a,b,2.85,kind)
    elseif kind=="frostgun" then
        for _,v in ipairs(party) do
            if combat.inArea(kind,b,v) then hit(a,v,v==b and 1.50 or .70,kind) end
        end
    elseif kind=="heal" then
        combat.sound.cue(a,"Hit",true)
        a.songAt=tick
        for _,v in ipairs(party) do
            if v.side==a.side and v.hp>0 then
                emitHit("Mend",v,a.side)
                combat.heal(v,round(a.max*18.0/100))
            end
        end
    elseif kind=="snipe" then hit(a,b,2.75,kind)
    elseif kind=="pierce" then hit(a,b,3.15,kind)
    elseif kind=="frost" then a.frostAt=tick combat.start(a,b,kind,8,20)
    elseif kind=="rain" then combat.start(a,b,kind,5,8)
    elseif kind=="rose" then a.roseAt=tick combat.start(a,b,kind,6,20)
    elseif kind=="triple" then combat.start(a,b,kind,3,4,{.65,.72,.93})
    elseif kind=="feather" then combat.start(a,b,kind,2,4,{1.05,1.35})
    end
end
local function launch(a)
    local kind=not a.monster and a.energy>=a.cost and a.kind or "basic"
    local b=target(a,friendlySkill(kind),kind)
    if not b then return end
    if kind~="basic" then a.energy=0 gain(a,0) end
    -- 起手登记自身冰甲，本步同时结算。喷射命中只看敌方选定路线。
    if kind=="frostgun" then combat.record(a).shield=round(a.max*.10) end
    local clash=b.melee and tick>=b.stoneUntil and
        (b.progress+4*b.tempo>=2000 or (b.motion and tick-b.motion.start<8 and
        (b.motion.kind=="basic" or b.motion.contactCast)))
    local half=math.min(7,math.floor(1000/a.tempo))
    if kind=="rain" then a.rainAt,a.rainLane=tick+half,b.slot%2 end
    local dash=a.melee and kind=="basic" and math.max(1,math.floor(half*.45)) or nil
    local contactCast=kind=="guard" or kind=="formation" or kind=="triple" or kind=="feather"
    -- 同步对冲时两人共用中线落点，不让先登记的一方越过对手。
    if (dash or contactCast) and b.motion and b.motion.victim==a and
        (b.motion.dash or b.motion.contactCast) and b.motion.start==tick then
        clash,b.motion.clash=true,true
    end
    a.motion={start=tick,victim=b,kind=kind,clash=clash,half=half,dash=dash,
        contactCast=contactCast,fromX=a.drawX,fromY=a.drawY}
    bars(a)
end
local function animate(a)
    if a.hp<=0 then return end
    local x,y=a.x,a.y
    local m=a.motion
    if m then
        local n=tick-m.start
        local b=m.victim
        if m.kind~="rain" and b.hp<=0 and n<=m.half then
            b=target(a,friendlySkill(m.kind),m.kind) or b
            m.victim=b
        end
        if m.dash or m.contactCast then x,y=combat.stride(a,m,n) end
        local cue=m.dash and (m.half-2) or math.max(1,math.floor(m.half*3/7))
        if m.kind=="basic" and n==cue then
            combat.sound.cue(a,"Attack")
        end
        if n==m.half then impact(a,m) end
        if n>=2*m.half then
            if a.basic then a.idleStart=tick end
            a.motion=m.resume
            if m.resume then m.resume.start=m.resume.start+n end
        end
    end
    if a.shake>tick then x=x-a.side*3*math.sin((a.shake-tick)*.785398) end
    a.drawX,a.drawY=x,y
    if combat.skipping then return end
    if a.melee then pos(a.shadow,x,y+65) end
    pos(a.body,x,y)
end
-- 血蓝条与演员平级，不继承左右翻转。两名近战冲到同一位置时错开一行。
local function placeMeters()
    for i,a in ipairs(party) do
        if a.hp>0 then
            local x,y=round(a.drawX),round(a.drawY)-96
            for pass=1,i-1 do
                local moved=false
                for j=1,i-1 do
                    local b=party[j]
                    if b.hp>0 and math.abs(b.barX-x)<118 and math.abs(b.barY-y)<24 then
                        y=b.barY-25
                        moved=true
                    end
                end
                if not moved then break end
            end
            if a.barX~=x or a.barY~=y then
                a.barX,a.barY=x,y
                pos(a.stat,x,y)
            end
        end
    end
end
combat.placeMeters=placeMeters
-- 普通播放和跳过都用同一份终局快照。保留最后一步的坐标和有效状态，撤掉在途攻击。
function combat.settleField()
    clearCombat()
    combat.skipping=false
    remainder=0
    local sec=60-math.floor(tick/20)
    clock.Title=sec==60 and "01:00" or ("00:"..(sec<10 and "0" or "")..sec)
    for _,a in ipairs(party) do
        a.contacts=nil
        bars(a)
        if a.hp>0 then
            combat.syncEnergy(a)
            pos(a.body,a.drawX,a.drawY)
            pos(a.shadow,a.drawX,a.drawY+65)
            -- 保留最后一步的出手记录，结算定格只显示存活姿势。
            layers(a,a.drawX,a.drawY,true)
        end
    end
    placeMeters()
    combat.depthOrder()
    renderPets(tick/20)
    for _,a in ipairs(party) do combat.statusFX(a,tick) end
end
local story
local function score()
    if not combat.skipping then placeMeters() end
    local l,r,h1,h2,m1,m2=0,0,0,0,0,0
    for _,a in ipairs(party) do
        if a.side==1 then
            h1,m1=h1+a.hp,m1+a.max
            if a.hp>0 then l=l+1 end
        else
            h2,m2=h2+a.hp,m2+a.max
            if a.hp>0 then r=r+1 end
        end
    end
    if l==0 or r==0 or tick>=1200 then
        active=false
        combat.settleField()
        local diff=h1/m1-h2/m2
        local verdict=diff==0 and "平局" or (diff>0 and "战斗胜利" or "战斗失利")
        child(result,"Verdict").Title=verdict
        child(result,"Summary").Title="用时 "..math.ceil(tick/20).." 秒     我方存活 "..l.." 人     敌方存活 "..r.." 人"
        if diff>0 and story.saved then
            local won=story.maps[story.saved.map].stages[story.saved.stage]
            if won.alternate then won.wins=(won.wins or 0)+1 end
            story.showVictory(story.reward(won,l))
        end
        shade.Visible=true
        result.Visible=true
        clock.Visible,clockPlate.Visible,speed.Visible,combat.skip.Visible=false,false,false,false
        story.syncBack()
        print("[Battle] result "..verdict.." "..tick.." "..l..":"..r)
    end
end
local function step()
    tick=tick+1
    if not combat.skipping and tick%20==0 then
        local sec=60-math.floor(tick/20)
        clock.Title="00:"..(sec<10 and "0" or "")..sec
    end
    -- 所有人同时读条，按整数百分攻速累加，2000 = 每秒 20 步 × 100。
    for _,a in ipairs(party) do
        if a.shieldUntil<tick and a.shield>0 then a.shield,a.shieldUntil=0,0 end
        if a.hp>0 then
            gain(a,.25)
            if tick>=a.stoneUntil then a.progress=a.progress+a.tempo end
        end
    end
    if #activePets>0 then stepPets() end
    for _,a in ipairs(party) do
        if a.hp>0 and tick>=a.stoneUntil and a.progress>=2000 and (a.monster or a.energy<a.cost) then
            launch(a)
            a.progress=a.progress-2000
        end
    end
    for _,a in ipairs(party) do
        if tick>=a.stoneUntil then animate(a)
        elseif a.motion then a.motion.start=a.motion.start+1 end
    end
    combat.advance()
    combat.resolve()
    -- 同一逻辑步汇总自然、普攻和受击回能，满能立即起手并占用一次行动。
    -- 施法前尚未命中的普攻暂停，演出和技能动作结束后从原进度继续。
    local cast=false
    for _,a in ipairs(party) do
        if a.hp>0 and tick>=a.stoneUntil and not a.monster and a.energy>=a.cost then
            local old=a.motion
            launch(a)
            if a.motion and a.motion~=old then
                if old and old.kind=="basic" and tick-old.start<old.half then a.motion.resume=old end
                a.progress=a.progress-2000
                cast=true
            end
        end
    end
    if cast then combat.resolve() end
    -- 同步结算后重定向还未落地的技能，已释放的箭雨保留原路。
    for _,a in ipairs(party) do
        local m=a.motion
        if a.hp>0 and m and m.kind~="rain" and tick<m.start+m.half and m.victim.hp<=0 then
            m.victim=target(a,friendlySkill(m.kind),m.kind) or m.victim
        end
    end
    score()
end
-- 不重开、不换种子。清掉正在播放的演出，保留已出手的动作、持续事件、宠物冷却。
function combat.skipToEnd()
    if not active or loading or showcase or combat.skipping or not duel.Visible then return end
    combat.skipping=true
    if combat.opening then combat.advanceSupport(2) end
    combat.skip.Visible=false
    if combat.queue then
        for _,v in ipairs(combat.queue) do v.idleStart=tick end
    end
    clearCombat()
    remainder=0
    while active do
        step()
        if active then combat.openCasts() end
    end
end
feedback.bind(combat.skip,combat.skipToEnd)
local function setupStage(on)
    clearCombat()
    combat.pending,combat.events={},{}
    showcase=on
    clock.Visible,clockPlate.Visible,speed.Visible,combat.skip.Visible=not on,not on,true,not on
    story.syncBack()
    child(field,"ShowTitle").Visible=on
    child(field,"ShowBanner").Visible=on
    for i,a in ipairs(party) do
        if i<=4 then
            child(field,"Card"..(i-1)).Visible=on and not a.empty
        end
        local z=on and i<=4 and 1.6 or 1
        a.body.Scale=Vector2.new(a.facing*z,z)
        if a.aura then a.aura.Scale=Vector2.new(a.facing*z,z) end
        a.shadow.Scale=Vector2.new(z,z)
        pos(a.shadow,a.x,a.y+65)
    end
end
-- 玩家是冒险团团长。团等级只用于地图准入，与成员的成长等级、测试等级分开。
local guild={leader=player,level=1,members={heroes=heroes,soldiers=soldiers,pet=petLineup[1],combatLevel=1}}
-- 获取记录独立于出战名单，敌方使用某个角色不会解锁该角色。
guild.members.owned={Kaeya=true,Amber=true,Lisa=true,Barbara=true}
local profile=child(hud,"Guild")
story={view=child(hud,"Story"),map=1,stage=1,maps={
    {name="蒙德",minLevel=1,art="sandboxId://Story/Teyvat.png",stages={
        {name="风起海港",saveId="tw_port",icon="Port",enemies={101,102,105,106},alternate={103,104,107,109}},
        {name="山巅遗迹",saveId="tw_peak",icon="Temple",enemies={113,114,108,110},alternate={115,114,111,112}}
    }},
    {name="云海群岛",minLevel=5,art="sandboxId://Coast.png",stages={
        {name="远帆海岸",saveId="isle_coast",icon="Port",enemies={1,6,5,7}}
    }}
}}
-- world 是世界选单锚点，与关卡存档 ID、国家章节号分别维护。
story.groups={[1]={1,3,4,5,6,7,8},[2]={2}}
story.maps[1].world,story.maps[1].chapter=1,1
story.maps[1].badge="sandboxId://Story/Badges/Mondstadt.png"
story.maps[2].world,story.maps[2].chapter=2,2
do
    local function region(id,name,key,a,b,front,back)
        story.maps[id]={world=1,chapter=id-1,name=name,minLevel=1,badge="sandboxId://Story/Badges/"..key..".png",
            art="sandboxId://Story/Regions/"..key..".png",stages={
                {name=a,saveId="tw_"..key.."_1",enemies=front},
                {name=b,saveId="tw_"..key.."_2",enemies=back}
            }}
    end
    region(3,"璃月","Liyue","荻花浅滩","孤云石林",{103,101,105,112},{115,103,112,106})
    region(4,"稻妻","Inazuma","绀田村外","鸣神山麓",{101,102,108,111},{113,114,111,108})
    region(5,"须弥","Sumeru","道成林间","须弥树海",{113,101,109,105},{113,103,109,111})
    region(6,"枫丹","Fontaine","白露港湾","廷区水道",{104,103,105,107},{115,104,110,108})
    region(7,"纳塔","Natlan","硫晶支脉","圣火竞技场",{102,103,106,105},{114,115,106,112})
    region(8,"至冬","Snezhnaya","雪原哨站","冰封要塞",{104,101,107,110},{104,115,110,107})
end

-- 已领取档位 1 代表零星通关。顺序解锁只看通关，百分比只看最高星数。
-- 存档变更时重算，拖动徽章和绘制世界卡片时不遍历全部副本。
function story.refreshProgress()
    story.totals={}
    for world,ids in pairs(story.groups) do
        local total={earned=0,max=0}
        local blocked
        for ordinal,id in ipairs(ids) do
            local m=story.maps[id]
            local earned,cap,complete=0,#m.stages*3,#m.stages>0
            local first
            for i,stage in ipairs(m.stages) do
                local tier=stage.paid or 0
                if tier==0 and not first then first=i end
                stage.cleared=tier>0
                if not stage.cleared then complete=false end
                earned=earned+math.max(0,tier-1)
            end
            m.frontier=first or #m.stages
            m.ordinal,m.blocked,m.complete=ordinal,blocked,complete
            m.earned,m.maxStars=earned,cap
            m.percent=cap>0 and math.floor(100*earned/cap) or 0
            total.earned,total.max=total.earned+earned,total.max+cap
            if not complete and not blocked then blocked=id end
        end
        story.totals[world]=total
    end
end
function story.available(m)
    return m and m.ordinal~=nil and not m.blocked and guild.level>=m.minLevel
end
function story.canEnter(m,i)
    return story.available(m) and m.stages[i]~=nil and i<=m.frontier
end
-- 每关只保存一个已领取档位。0=从未领取，1..4=零星至三星。
-- 钱包由所有关卡已领取的累计额重建，避免分开写余额和星级导致重复入账。
do
    local tiers={
        [0]={coins=0,crystals=0},
        {coins=100,crystals=0}, {coins=150,crystals=5},
        {coins=200,crystals=10}, {coins=300,crystals=20}
    }
    local function saveKey(stage)
        return "coast26_"..tostring(guild.leader.UserId or 0).."_"..stage.saveId
    end
    local function readTier(stage)
        local ok,n=pcall(function() return core:GetGameData(saveKey(stage)) end)
        if not ok then return nil end
        if n==nil or n==-1 then return 0 end
        if type(n)=="number" and tiers[n] then return n end
    end
    local function wallet()
        local coins,crystals=0,0
        for _,map in ipairs(story.maps) do
            for _,stage in ipairs(map.stages) do
                local earned=tiers[stage.paid or 0]
                coins=coins+earned.coins
                crystals=crystals+earned.crystals
            end
        end
        guild.wallet={coins=coins,crystals=crystals}
        story.refreshProgress()
    end
    function story.loadRewards()
        for _,map in ipairs(story.maps) do
            for _,stage in ipairs(map.stages) do
                local tier=readTier(stage)
                stage.paid=math.max(stage.paid or 0,tier or 0)
            end
        end
        wallet()
    end
    function story.reward(stage,alive)
        local rank=math.max(0,math.min(3,alive-1))
        local saved=readTier(stage)
        local before=math.max(stage.paid or 0,saved or 0)
        local after=math.max(before,rank+1)
        local failed=false
        if after>before then
            local ok=saved~=nil and pcall(function()
                assert(core:SetGameData(saveKey(stage),after)~=false)
            end)
            if not ok or readTier(stage)~=after then
                failed=true
                after=before
                print("[Story] reward save failed "..stage.saveId)
            end
        end
        stage.paid=after
        wallet()
        return {stars=rank,previous=before-1,best=after-1,failed=failed,
            coins=tiers[after].coins-tiers[before].coins,
            crystals=tiers[after].crystals-tiers[before].crystals}
    end
    story.loadRewards()
end
local function exploration(world)
    local t=story.totals[world.map]
    return t and t.max>0 and math.floor(100*t.earned/t.max) or 0
end
local function start()
    setupStage(false)
    tick,remainder,rate=0,0,1
    result.Visible=false
    shade.Visible=false
    entry.Visible=false
    duel.Visible=true
    label(speed).Title="1 倍速"
    clock.Title="01:00"
    for _,a in ipairs(party) do
        for key,value in pairs(attributes(roster[a.id],level)) do a[key]=value end
        a.tempo,a.progress=round(a.speed*100),0
        a.recent,a.received,a.width={},0,-1
        if a.monster then a.width=0 end
        if a.empty then a.max=0 end
        a.hp,a.energy,a.guard,a.shake=a.max,0,0,0
        a.shield,a.shieldUntil=0,0
        gain(a,0)
        a.armorUntil,a.shredUntil=0,0
        a.shieldFlash,a.contacts=nil,nil
        a.frostAt,a.rainAt,a.roseAt,a.zap,a.songAt=nil,nil,nil,nil,nil
        a.infusion,a.fieldAt,a.eye=0,nil,nil
        a.stoneUntil,a.stoneBy,a.swordsUntil,a.rainCharges,a.nextSword,a.maskUntil=0,nil,0,0,0,0
        a.idleStart=nil
        a.motion=nil
        a.stat.RenderIndex=90
        pos(a.body,a.x,a.y)
        a.drawX,a.drawY=a.x,a.y
        if not a.empty then layers(a,a.x,a.y) end
        bars(a)
    end
    combat.depthOrder()
    renderPets(0)
    active=true
    score()
    if active then combat.beginSupport() end
end
local function showIdle()
    setupStage(true)
    active,rate,tick,remainder=true,1,0,0
    result.Visible=false
    shade.Visible=false
    entry.Visible=false
    duel.Visible=true
    label(speed).Title="1 倍速"
    for i,a in ipairs(party) do
        a.hp=i<=4 and not a.empty and 1 or 0
        a.motion,a.idleStart=nil,nil
        a.body.Visible=a.hp>0
        a.shadow.Visible=a.hp>0
        a.stat.Visible=false
        if a.hp>0 then
            a.body.RenderIndex=10
            if a.aura then a.aura.RenderIndex=25 end
            a.drawX,a.drawY=640+(i-2.5)*304,381
            pos(a.body,a.drawX,a.drawY)
            pos(a.shadow,a.drawX,488)
            if a.aura then a.aura.Visible=true end
            layers(a,a.drawX,a.drawY)
        end
    end
    print("[Battle] showcase")
end
local function home()
    clearCombat()
    story.clearVictory()
    active=false
    duel.Visible=false
    if combat.practice then combat.practice=nil equip() end
    if story.saved then
        level,enemyLineup=story.saved.level,story.saved.enemies
        story.saved=nil
        equip()
        story.menu(story.map,story.stage)
    else
        entry.Visible=true
        profile.Visible=true
    end
    story.reflow()
    story.syncBack()
    print("[Battle] home")
end
-- 进场前按本场阵容组建清单。主页不请求后备角色或未来技能的贴图。
local function buildPlan(showOnly)
    local list,seen={},{}
    local function add(node,phase,w,h,castStep)
        local path=deferred[node] or node.Icon
        if not path or path=="" then error("Missing icon on "..node.Name) end
        if seen[path] then
            local copies=seen[path].copies
            copies[#copies+1]=node
            return
        end
        local item={image=node,path=path,phase=phase,w=w,h=h,copies={},castStep=castStep}
        seen[path]=item
        list[#list+1]=item
    end
    local function sequence(t,phase,w,h,cast)
        if t then for i=1,#t do add(t[i],phase,w,h,cast and i) end end
    end
    add(child(duel,"Sea"),"战场",1832,859)
    local count=showOnly and 4 or 8
    for i=1,count do
        local a=party[i]
        if not a.empty then
            if a.monster then sequence(a.pose,a.name.." · 待机与普攻",384,384)
            else sequence(a.pose,a.name.." · 待机",320,320) end
            sequence(a.prop,a.name.." · 武器",320,320)
            sequence(a.fx,a.name.." · 待机特效",128,128)
        end
    end
    preparePetViews(showOnly)
    if showOnly then return list end
    combat.bindFields(add)
    combat.bindLights(add)
    for _,v in pairs(petViews) do
        if v.enabled then
            sequence(v.pose,"派蒙 · 待机",256,256)
            sequence(v.fx,"派蒙 · 星光",128,128)
        end
    end
    for _,a in ipairs(party) do
        if not a.empty and not a.monster then
            combat.bindUltimate(a)
            local u=a.ult
            local w,h=a.recruit and 280 or 320,a.recruit and 280 or 256
            sequence(u.body,a.name.." · 大招动作",w,h,true)
            sequence(u.weapon,a.name.." · 大招武器",w,h,true)
            sequence(u.fx,a.skill,256,u.front and 128 or 256,true)
            sequence(u.front,a.skill,256,128,true)
            sequence(u.area,a.skill,256,256)
            sequence(u.ice,a.skill,192,64)
            sequence(u.bolt,a.skill,384,128)
            combat.bindCut(a,sequence)
            sequence(a.basic.body,a.name.." · 普攻",480,384)
            sequence(a.basic.weapon,a.name.." · 攻击武器",480,384)
            sequence(a.basic.fx,a.name.." · 出手特效",a.compact and 192 or 480,a.compact and 192 or 384)
        end
    end
    local function effect(key,a)
        if not key then return end
        if not a.melee and key~="Mend" then sequence(getShot(key,a),"投射物",192,(key=="Klee" or key=="Yaoyao") and 192 or 96) end
        sequence(bursts[key] and bursts[key][1] or newBurst(key),"命中特效",192,192)
    end
    for _,a in ipairs(party) do
        if not a.empty then
            effect(element(a,"basic"),a)
            if friendlySkill(a.kind) then effect(element(a,a.kind),a) end
        end
    end
    return list
end

-- 复用 Duel 下的全屏 Sea。进度条独立于固定尺寸的战斗面板。
local function makeLoadUI()
    local function color(r,g,b,a) return ColorQuad.new(r,g,b,a or 255) end
    local white=color(245,249,255)
    local gold=color(255,214,115)
    local navy=color(15,34,56)
    local clear=color(0,0,0,0)
    local function box(parent,kind,key,x,y,w,h,z,tint)
        local q=SandboxNode.new(kind,parent)
        q.Name=key
        q.Size=Vector2.new(w,h)
        q.Pivot=Vector2.new(0.5,0.5)
        pos(q,x,y)
        q.RenderIndex=z
        q.FillColor=tint
        q.IsTouchEventBlocked=false
        return q
    end
    local function texture(parent,key,name,w,h,z)
        local q=box(parent,"UIImage",key,0,0,w,h,z,color(255,255,255))
        q.IsAutoSize=false
        q.ClickPass=true
        q.Icon="sandboxId://Story/"..name..".png"
        return q
    end
    local function textAt(parent,key,x,y,w,size,tint,value)
        local q=box(parent,"UITextLabel",key,x,y,w,size+14,4,clear)
        q.IsAutoSize=Enum.AutoSizeType.SHRINK
        q.Size=Vector2.new(w,size+14)
        q.Title=value
        q.FontSize=size
        q.TitleColor=tint
        q.TextHAlignment=Enum.TextHAlignment.Center
        q.TextVAlignment=Enum.TextVAlignment.Center
        q.AutoTranslator=false
        return q
    end
    local root=box(duel,"UIPanel","BattleLoad",0,0,1280,720,260,clear)
    root.Visible=false
    root.IsTouchEventBlocked=true
    root.ClickPass=false
    local warmup=box(root,"UIPanel","Staging",0,0,2,2,1,clear)
    local mist=texture(root,"Mist","Veil",1,1,0)
    mist.Rotation=-90
    mist.Alpha=.87
    local rail=texture(root,"Rail","Voyage",1,44,3)
    local fill=texture(root,"Fill","Flow",1,15,4)
    fill.Pivot=Vector2.new(0,.5)
    local tip=texture(root,"Tip","Polaris",41,41,5)
    local function caption(key,size,tint)
        local q=textAt(root,key,0,0,800,size,tint,"")
        q.OutlineEnable=true
        q.OutlineColor=color(6,22,44)
        q.OutlineSize=3
        q.ShadowEnable=true
        q.ShadowColor=color(4,15,32,220)
        q.ShadowOffset=Vector2.new(0,2)
        return q
    end
    local hint=caption("Hint",34,color(255,251,235))
    local status=caption("Progress",29,color(255,234,173))
    local function button(key,title,accent)
        local p=texture(root,key,accent and "ArtEnter" or "Royal",164,54,6)
        local btn=box(p,"UIButton","Action",82,27,156,46,1,clear)
        feedback.targets[btn]={p}
        btn.EnableDefaultSound=false
        btn.Icon=""
        btn.ClickPass=false
        btn.Title=""
        btn.IsTouchEventBlocked=true
        textAt(btn,"Caption",78,23,144,19,accent and navy or white,title)
        return p,btn
    end
    local back,cancel=button("Return","返回主页",false)
    local retry,again=button("Retry","重新加载",true)
    local ui={root=root,staging=warmup,fill=fill,back=back,cancel=cancel,retry=retry,again=again}
    local tips={
        "能量充满时，角色立即施放大招。",
        "充能越高，每次获得的能量越多。",
        "战斗中可以随时切换到两倍速。"
    }
    local nextTip=1
    function ui.prepare(showOnly,retryLoad)
        if showOnly then
            ui.message="点击「待机特效」可以开关角色特效。"
        elseif not retryLoad then
            ui.message=tips[nextTip]
            nextTip=nextTip%#tips+1
        end
        ui.done=nil
    end
    function ui.draw(done,total,failed)
        local size=duel.Size
        local w=size and size.x>0 and math.floor(size.x) or 1280
        local h=size and size.y>0 and math.floor(size.y) or 720
        local fit=math.min(w/680,h/540,math.max(1,math.min(w/1280,h/720)))
        local pw,ph=w,h
        w,h=math.ceil(w/fit),math.ceil(h/fit)
        if ui.pw==pw and ui.ph==ph and ui.done==done and ui.total==total and ui.failed==failed then return end
        ui.done,ui.total,ui.failed=done,total,failed
        if ui.pw~=pw or ui.ph~=ph then
            ui.pw,ui.ph=pw,ph
            ui.w,ui.h=w,h
            root.Size=Vector2.new(w,h)
            root.Scale=Vector2.new(fit,fit)
            pos(root,pw/2,ph/2)
            local cx=math.floor(w/2)
            ui.width=math.max(2,2*math.floor(w*0.365))
            ui.left=cx-ui.width/2
            ui.y=h-math.max(78,math.floor(h*0.11))
            local depth=math.min(h, h-ui.y+155)
            mist.Size=Vector2.new(depth,w)
            pos(mist,cx,h-depth/2)
            hint.Size=Vector2.new(math.min(800,w-32),50)
            status.Size=Vector2.new(math.min(800,w-32),46)
            rail.Size=Vector2.new(ui.width/.79,64)
            pos(warmup,cx,ui.y)
            pos(rail,cx,ui.y)
            pos(fill,ui.left,ui.y)
            pos(status,cx,ui.y+46)
            pos(back,cx-88,ui.y-60)
            pos(retry,cx,ui.y-60)
        end
        pos(hint,math.floor(w/2),ui.y-(failed and 121 or 52))
        hint.Title=failed and "部分资源加载失败，请重试。" or ui.message
        local percent=math.floor(100*done/math.max(1,total))
        local state=failed and "加载中断" or (done==total and "加载完成" or "正在加载")
        status.Title=state.."   "..percent.."%"
        local pixels=math.floor(ui.width*done/math.max(1,total))
        fill.Visible=pixels>0
        local length=math.max(1,pixels)
        fill.Size=Vector2.new(length,15)
        tip.Visible=pixels>0
        pos(tip,ui.left+pixels,ui.y)
    end
    return ui
end
local content
pcall(function() content=game:GetService("ContentService") end)
local function checkStatus(path)
    if not content then return nil end
    local ok,s=pcall(function() return content:GetAssetFetchStatus(path) end)
    if ok then return s end
end
local function matched(value,name,code)
    if value==nil then return false end
    return value==code or (Enum.AssetFetchStatus and value==Enum.AssetFetchStatus[name])
end
local function sized(node,item)
    if not node then return false end
    local ok,valid=pcall(function()
        local size=node.ResourceSize
        return size and size.x==item.w and size.y==item.h
    end)
    return ok and valid
end
-- 演出时不重新请求纹理。只要有一层仍在读取，就继续显示上次完整的姿势。
function combat.playable(pic)
    local path=pic.Icon
    if not path or path=="" or deferred[pic] then return false end
    local state=checkStatus(path)
    if matched(state,"Failed",2) or matched(state,"TimeOut",4) then return false end
    local live=loadUI and loadUI.castSeen[pic]
    if live and live.pet and live.sized and not sized(pic,live) then return false end
    if matched(state,"Loading",3) then return live and live.sized and sized(pic,live) end
    if live and live.sized and not matched(state,"Success",1) then return sized(pic,live) end
    return true
end
local function ready(item)
    local state=checkStatus(item.path)
    if matched(state,"Success",1) or item.success then return true end
    if item.failed or matched(state,"Failed",2) or matched(state,"TimeOut",4) then return false end
    if matched(state,"Loading",3) and not item.probe then return false end
    -- 本地 sandboxId 有时不会上报云资源状态。只认与该帧完全相符的原图尺寸。
    local probe=item.probe or loadUI.probes[item.path]
    return (probe and probe.Icon==item.path and sized(probe,item)) or (not deferred[item.image] and sized(item.image,item))
end
local function bindImage(item)
    for _,copy in ipairs(item.copies) do
        if deferred[copy] then copy.Icon=item.path deferred[copy]=nil end
    end
    if deferred[item.image] then
        item.image.Icon=item.path
        deferred[item.image]=nil
    end
end
local function issue(job,item)
    -- 一个探针始终只绑定一条路径，避免复用节点时读到上一张图的尺寸。
    local probe=loadUI.probes[item.path]
    if not probe then
        probe=SandboxNode.new("UIImage",loadUI.staging)
        loadUI.probeCount=loadUI.probeCount+1
        probe.Name="Frame"..loadUI.probeCount
        probe.IsAutoSize=false
        probe.Size=Vector2.new(2,2)
        pos(probe,1,1)
        probe.IsTouchEventBlocked=false
        loadUI.probes[item.path]=probe
    end
    item.probe=probe
    item.elapsed=0
    item.check=0
    item.success=false
    item.failed=false
    item.attempt=(item.attempt or 0)+1
    local token=item.attempt
    if content then
        local ok=pcall(function()
            local asset=SandboxNode.new("AssetObject")
            asset.AssetId=item.path
            asset.AssetResType=Enum.AssetResType.Texture
            item.asset=asset
            content:PreloadAsync(function(_,status)
                if loading~=job or item.done or token~=item.attempt then return end
                if matched(status,"Success",1) then item.success=true
                elseif matched(status,"Failed",2) or matched(status,"TimeOut",4) then item.failed=true end
            end,asset)
        end)
        if not ok then item.asset=nil end
    end
    -- 同一批最多 16 张，隐藏在进度条下的极小图片强制触发本地纹理加载。
    probe.Visible=true
    probe.Icon=item.path
    bindImage(item)
end
local function progress(job)
    loadUI.draw(job.done,#job.list,job.failed)
end
local function failLoad(job,item)
    job.failed=true
    print("[Battle] load_failed "..job.done.." "..#job.list)
    progress(job)
    loadUI.back.Visible=false
    loadUI.retry.Visible=true
    print("[BattleLoad] failed "..item.path.." "..job.done.."/"..#job.list)
end
local function endLoad()
    if loading then loading.audioClosed=true end
    combat.finishBatch(loading,false)
    loading=nil
    for _,probe in pairs(loadUI.probes) do probe.Visible=false end
    loadUI.root.Visible=false
    child(duel,"Sea").RenderIndex=0
    field.Visible=true
end
local function requestLoad(showOnly,retryLoad)
    if loading then return end
    story.clearVictory()
    active=false
    clearCombat()
    if not loadUI then
        loadUI=makeLoadUI()
        loadUI.probes={}
        loadUI.undrawn={}
        loadUI.castSeen={}
        loadUI.probeCount=0
        feedback.bind(loadUI.cancel,function()
            if not loading then return end
            endLoad()
            home()
        end)
        feedback.bind(loadUI.again,function()
            if not loading or not loading.failed then return end
            local mode=loading.showOnly
            endLoad()
            requestLoad(mode,true)
        end)
    end
    entry.Visible=false
    duel.Visible=true
    result.Visible=false
    shade.Visible=false
    for _,a in ipairs(party) do
        a.body.Visible=false
        if a.aura then a.aura.Visible=false end
    end
    field.Visible=false
    clock.Visible,clockPlate.Visible,speed.Visible,combat.skip.Visible=false,false,false,false
    loadUI.back.Visible=false
    loadUI.retry.Visible=false
    profile.Visible=false
    story.view.Visible=false
    local back=story.saved and "返回地图" or "返回主页"
    label(loadUI.cancel).Title=back
    story.reflow()
    loadUI.prepare(showOnly,retryLoad)
    loadUI.root.Visible=true
    local list=buildPlan(showOnly)
    loading={list=list,pending={},warm={},castCount=0,castSteps={},other={},nextCast=1,nextOther=1,cursor=1,done=0,showOnly=showOnly,hits=0,elapsed=0}
    combat.sound.plan(loading,content,function(path,slot)
        local status=checkStatus(path)
        if matched(status,"Success",1) then slot.loaded=true return true end
        if matched(status,"Failed",2) or matched(status,"TimeOut",4) then slot.loaded=false end
        return slot.loaded==true
    end)
    progress(loading)
    print("[Battle] loading "..#list)
end
-- 同一路径只请求一次。新出场的镜像角色有独立的 UIImage，首次也需预绘。
function combat.queueDraw(job,item,cached)
    if not cached then loadUI.undrawn[item.path]=true end
    if item.path=="sandboxId://Battle/Arena.png" then return end
    local petFrame=item.path:find("sandboxId://Battle/Pets/Paimon",1,true)==1
    local perNode=item.castStep or petFrame
    local function add(image)
        if loadUI.undrawn[item.path] or (perNode and not loadUI.castSeen[image]) then
            local q={image=image,path=item.path,step=item.castStep,w=item.w,h=item.h,pet=petFrame}
            job.warm[#job.warm+1]=q
            if q.step then
                job.castCount=job.castCount+1
                local batch=job.castSteps[q.step] or {}
                job.castSteps[q.step]=batch
                batch[#batch+1]=q
            else
                job.other[#job.other+1]=q
            end
        end
    end
    add(item.image)
    if perNode then for _,copy in ipairs(item.copies) do add(copy) end end
end

function combat.finishBatch(job,completed)
    if not job or not job.batch then return end
    for _,item in ipairs(job.batch) do
        local image=item.image
        image.Visible=item.wasVisible
        if item.restoreAlpha then image.Alpha=item.restoreAlpha end
        if completed then
            loadUI.undrawn[item.path]=nil
            if item.step or item.pet then loadUI.castSeen[image]={w=item.w,h=item.h,sized=sized(image,item),pet=item.pet} end
        end
    end
    job.batch=nil
end
local function drawBeforeReveal(job)
    if #job.warm==0 then return true end
    if not job.frame then
        child(duel,"Sea").RenderIndex=250
        field.Visible=true
        job.frame=0
        for i=1,(job.showOnly and 4 or 8) do
            local a=party[i]
            a.body.Visible=not a.empty
            pos(a.body,a.x,a.y)
            if a.aura then
                a.aura.Visible=not a.empty
                pos(a.aura,a.x,a.y)
            end
        end
        for _,v in pairs(petViews) do if v.enabled then v.root.Visible=true end end
    end
    combat.finishBatch(job,true)
    if job.frame==#job.warm then return true end
    -- 同一角色一次只显示一帧身体及其配套武器，避免 24 张重叠在一帧。
    local batch={}
    job.batch=batch
    while job.nextCast<=24 do
        local group=job.castSteps[job.nextCast]
        job.nextCast=job.nextCast+1
        if group then
            for _,item in ipairs(group) do batch[#batch+1]=item end
            break
        end
    end
    while #batch<48 and job.nextOther<=#job.other do
        batch[#batch+1]=job.other[job.nextOther]
        job.nextOther=job.nextOther+1
    end
    for _,item in ipairs(batch) do
        local image=item.image
        item.wasVisible=image.Visible
        if image.Alpha and image.Alpha<1 then item.restoreAlpha=image.Alpha image.Alpha=1 end
        image.Visible=true
    end
    job.frame=job.frame+#batch
    loadUI.root:WaitForChild("Progress").Title="正在准备入场   "..job.frame.." / "..#job.warm
    return false
end
local function loadStep(dt)
    local job=loading
    if job.failed then progress(job) return end
    job.elapsed=job.elapsed+math.min(dt,0.1)
    local audioReady=combat.sound.warm(job,content,matched)
    if job.done==#job.list then
        if not audioReady or not drawBeforeReveal(job) then return end
        if job.audioCount then print("[CombatAudio] planned "..job.audioCount.." cached "..(job.audioHits or 0)) end
        local showOnly=job.showOnly
        print("[BattleLoad] ready "..job.done.." cached "..job.hits.." preDraw "..#job.warm.." castNodes "..job.castCount)
        endLoad()
        if showOnly then showIdle() else start() end
        return
    end
    for i=#job.pending,1,-1 do
        local item=job.pending[i]
        item.elapsed=item.elapsed+math.min(dt,1)
        item.check=item.check-dt
        if item.check<=0 or item.success or item.failed then
            item.check=0.08
            if ready(item) then
                item.done=true
                item.asset=nil
                job.done=job.done+1
                item.probe.Visible=false
                table.remove(job.pending,i)
            elseif item.elapsed>=12 or (item.failed and item.elapsed>=0.5) then
                if item.attempt>=3 then failLoad(job,item) return end
                item.probe.Icon=""
                item.image.Icon=""
                deferred[item.image]=item.path
                issue(job,item)
            end
        end
    end
    local budget=256
    while #job.pending<16 and job.cursor<=#job.list and budget>0 do
        budget=budget-1
        local item=job.list[job.cursor]
        job.cursor=job.cursor+1
        local cached=ready(item)
        combat.queueDraw(job,item,cached)
        if cached then
            bindImage(item)
            job.done=job.done+1
            job.hits=job.hits+1
        else
            issue(job,item)
            job.pending[#job.pending+1]=item
        end
    end
    progress(job)
end
do
    local nav=child(story.view,"Nav")
    local action=child(story.view,"Action")
    local dark=ColorQuad.new(15,37,62,255)
    local function skin(btn,name)
        child(btn,"Skin").Icon="sandboxId://Story/Art"..name..".png"
    end
    local gold=ColorQuad.new(255,219,133,255)
    local white=ColorQuad.new(250,250,240,255)
    local ice=ColorQuad.new(196,222,242,255)
    local function profileText()
        local rank="冒险团  Lv."..guild.level
        child(profile,"Rank").Title=rank

    end
    profileText()
    pcall(function()
        local name=guild.leader.Nickname
        if name and name~="" then child(profile,"Leader").Title=name end
    end)
    -- 未登录的本地预览保留默认团长头像。只创建一次头像，主页以外随父节点隐藏。
    local ok,err=pcall(function()
        local id=tonumber(guild.leader.UserId)
        if not id or id<=0 then print("[Story] local portrait") return end
        local head=core:GetHeadNode(tostring(guild.leader.UserId))
        if not head then print("[Story] default portrait") return end
        head.Parent=child(profile,"Portrait")
        head.Size=Vector2.new(60,60)
        head.Pivot=Vector2.new(0.5,0.5)
        pos(head,30,30)
        head.RenderIndex=2
        head.IsTouchEventBlocked=false
        head.Visible=true
        print("[Story] native portrait")
    end)
    if not ok then print("[Story] portrait "..tostring(err)) end

    -- Only Viewport uses native full-size binding. Keeping panel pivots at the
    -- origin prevents a simultaneous size + center binding from moving the page.
    local probe=child(hud,"Viewport")
    local coast=child(hud,"Coast")
    local exit=child(hud,"Exit")
    local landscape=child(story.view,"Landscape")
    local veil=child(story.view,"Veil")
    local sea=child(duel,"Sea")
    local screen={}
    local function place(obj,x,y,s)
        obj.Scale=Vector2.new(s,s)
        pos(obj,x,y)
    end
    local function fill(obj,w,h)
        obj.Size=Vector2.new(w,h)
        pos(obj,0,0)
    end
    -- Aspect-fill crops only the scenery. Gameplay and hit targets always fit.
    local function cover(obj,w,h,iw,ih)
        local k=math.max(w/iw,h/ih)
        obj.Size=Vector2.new(math.ceil(iw*k)+2,math.ceil(ih*k)+2)
        pos(obj,w/2,h/2)
    end
    local function dimensions()
        local size=probe.Size
        if size and size.x>0 and size.y>0 then
            return math.floor(size.x+0.5),math.floor(size.y+0.5)
        end
        return screen.w or 1280,screen.h or 720
    end
    -- 以实际视口为基准，所有全屏页面共享按键尺寸、边距和触摸范围。
    function story.placeBack(pic,btn,w,h)
        local k=math.min(w/(w/h<1.08 and 760 or 1080),h/720)
        local size=math.floor(66*k+.5)
        local hit=math.floor(82*k+.5)
        local x,y=round(54*k),round(46*k)
        pic.Size,btn.Size=Vector2.new(size,size),Vector2.new(hit,hit)
        pos(pic,x,y)
        pos(btn,x,y)
    end
    function story.reflow()
        local w,h=dimensions()
        local mode=story.view.Visible and 1 or (duel.Visible and 2 or 0)
        local visible=profile.Visible and entry.Visible and mode==0
        if exit.Visible~=visible then exit.Visible=visible end
        if story.gallery then
            local link=story.gallery.link
            if link.Visible~=visible then link.Visible=visible end
            if story.team.link.Visible~=visible then story.team.link.Visible=visible end
        end
        if screen.w==w and screen.h==h and screen.mode==mode then return end
        screen.w,screen.h,screen.mode=w,h,mode
        feedback.size=math.max(44,104*math.min(w/1080,h/720))
        fill(story.view,w,h)
        fill(duel,w,h)
        fill(shade,w,h)
        cover(coast,w,h,1817,866)
        cover(sea,w,h,1832,859)
        coast.Visible=mode==0 and not (story.deck and story.deck.boot)
        local controls=math.min(w/760,h/720)
        local homeScale=math.min(w/690,h/720)
        local margin=24*controls
        place(exit,w-24*controls,20*controls,controls)
        place(profile,margin,20*homeScale,homeScale)
        if story.gallery then
            place(story.gallery.link,margin+164*homeScale,316*homeScale,homeScale)
            place(story.team.link,margin+164*homeScale,430*homeScale,homeScale)
        end
        place(entry,w/2,h-148*homeScale,homeScale)
        local battle=math.min(w/1430,h/720)
        place(field,w/2,h/2,battle)
        local ui=math.min(w/1050,h/720)
        place(clockPlate,w/2,46*ui,ui)
        place(clock,w/2,46*ui,ui)
        place(speed,w-100*ui,h-50*ui,ui)
        place(combat.skip,w-266*ui,h-50*ui,ui)
        if story.fitResult then story.fitResult(w,h) else place(result,w/2,h/2,math.min(w/650,h/600)) end
        story.w=nil
    end
    story.lastStage={}
    local function opacity(a)
        landscape.Alpha=a
        for _,q in ipairs(story.row.visuals) do q.Alpha=a end
        child(nav,"Heading").Alpha=a
        child(nav,"Rank").Alpha=a
        local btn=child(action,"Enter")
        for _,q in ipairs({child(action,"Frame"),child(action,"World"),child(action,"Stage"),child(btn,"Skin"),label(btn)}) do q.Alpha=a end
    end
    -- 固定五个可见槽位，左右各预留一个过渡槽。滚动时只换槽位数据。
    local function renderRail(value,register)
        local r=story.rail
        local group=story.groups[story.world]
        local n=#group
        local nearest=round(value)
        local selected=(nearest-1)%n+1
        local half=(r.count-1)/2
        for i,b in ipairs(story.badges) do
            local q,t=b.icon,b.text
            local ordinal=nearest+i-4
            local dx=ordinal-value
            local dist=math.abs(dx)
            local alpha=math.max(0,math.min(1,1-2*(dist-half)))
            local show=n>1 and alpha>0 and (n~=2 or ordinal==nearest or ordinal==nearest+1)
            q.Visible,t.Visible,b.progress.Visible=show,show,show
            b.lock.Visible=false
            if show then
                local id=group[(ordinal-1)%n+1]
                local m=story.maps[id]
                if b.id~=id then
                    b.id=id
                    q.Icon=m.badge or "sandboxId://Story/Badges/Mondstadt.png"
                end
                local index=(ordinal-1)%n+1
                local locked=not story.available(m)
                q.Grayed=locked
                b.lock.Visible=locked
                t.Title=string.format("%02d",index).." "..m.name
                b.progress.Title=(m.percent or 0).."%"
                local focus=math.max(0,1-dist)
                local size=r.stride*(.77+.19*focus)
                local x=r.cx+dx*r.stride
                q.Size=Vector2.new(size,size)
                q.FillColor=ColorQuad.new(round(172+83*focus),round(187+68*focus),round(208+47*focus),255)
                q.Alpha,t.Alpha,b.progress.Alpha,b.lock.Alpha=alpha,alpha,alpha,alpha
                pos(q,x,r.cy)
                if locked then
                    b.lock.Size=Vector2.new(size*.51,size*.51)
                    pos(b.lock,x,r.cy)
                end
                t.Size=Vector2.new(r.stride-2,35*r.s)
                t.FontSize=math.max(10,round((24+4*focus)*r.s))
                t.TitleColor=ordinal==nearest and gold or white
                pos(t,x,r.cy+83*r.s)
                local p=b.progress
                p.Size=Vector2.new(r.stride,30*r.s)
                p.FontSize=math.max(10,round((22+3*focus)*r.s))
                p.TitleColor=locked and ice or gold
                pos(p,x,r.cy+114*r.s)
                if register then
                    story.targets[#story.targets+1]={btn=q,region=id,x=x,y=r.cy+31*r.s,rx=r.stride*.5,ry=98*r.s}
                end
            end
        end
        if r.jump then
            child(nav,"Heading").Title=selected.." / "..n
            pos(r.thumb,r.left+r.width*(selected-1)/(n-1),r.y)
        end
    end
    -- 关卡列表按配置顺序排版。拖动时只更新可见槽位，不改地图和选中关卡。
    local function stageTitle(map,i)
        return map.chapter.."-"..i.."  "..map.stages[i].name
    end
    local function paintStages(value)
        local row=story.row
        local map=story.maps[story.map]
        local n=#map.stages
        row.value=math.max(1,math.min(n,value))
        local center=row.value
        if n==2 then center=1.5+(row.value-1.5)*.32 end
        local start=math.max(1,math.min(n-6,round(center)-3))
        local allow=story.available(map)
        for j=#story.targets,row.fixed+1,-1 do story.targets[j]=nil end
        for slot,c in ipairs(row.slots) do
            local i=start+slot-1
            local x=screen.w*.5+(i-center)*row.step
            local stage=map.stages[i]
            local show=allow and stage~=nil and x>-row.step*.5 and x<screen.w+row.step*.5
            c.root.Visible=show
            if show then
                local chosen=i==story.stage
                local locked=not story.canEnter(map,i)
                local bright=chosen and not locked
                local illustration=stage.icon
                local pic,text=c.pic,c.text
                if c.stage~=stage or c.chosen~=chosen or c.locked~=locked or c.tier~=stage.paid or c.index~=i then
                    c.stage,c.index,c.chosen,c.locked,c.tier=stage,i,chosen,locked,stage.paid
                    text.Title=stageTitle(map,i)
                    text.TitleColor=bright and dark or white
                    text.OutlineEnable=not bright
                    pic.Grayed=locked
                    if illustration then
                        pic.Icon="sandboxId://Story/Art"..illustration..(bright and "On" or "")..".png"
                        pic.Size=Vector2.new(218,216)
                        pos(pic,132,103)
                        text.Size=Vector2.new(161,40)
                        pos(text,132,163)
                    else
                        pic.Icon="sandboxId://Story/"..(bright and "RoyalGold" or "Royal")..".png"
                        pic.Size=Vector2.new(264,80)
                        pos(pic,132,138)
                        text.Size=Vector2.new(190,42)
                        pos(text,132,138)
                    end
                    c.lock.Visible=locked
                    pos(c.lock,132,illustration and 89 or 69)
                    c.state.Title=locked and "未解锁" or (stage.cleared and "已通关" or "待挑战")
                    c.state.TitleColor=locked and ice or (stage.cleared and gold or white)
                    for k,star in ipairs(c.stars) do
                        star.Icon="sandboxId://Story/Settlement/"..(k<(stage.paid or 0) and "Lit" or "Empty")..".png"
                    end
                end
                local k=row.scale*(chosen and 1 or .93)
                place(c.root,x,row.y,k)
                story.targets[#story.targets+1]={btn=c.pick,stage=i,x=x,y=row.y,rx=132*k,ry=140*k}
            end
        end
        if row.jump then
            pos(row.thumb,row.left+row.width*(row.value-1)/(n-1),row.trackY)
        end
    end
    local function layoutStages(w,top,footer,s)
        local row=story.row
        local map=story.maps[story.map]
        local n=#map.stages
        row.fixed=#story.targets
        row.jump=n>7 and story.available(map)
        row.track.Visible,row.thumb.Visible=row.jump,row.jump
        if row.jump then
            row.trackY=footer-22*s
            row.width=math.min(w*.79,840*s)
            row.left=(w-row.width)*.5
            row.track.Size=Vector2.new(row.width,32*s)
            row.thumb.Size=Vector2.new(40*s,40*s)
            pos(row.track,w/2,row.trackY)
            footer=footer-54*s
        end
        row.top,row.bottom=top,footer
        row.y=(top+footer)/2
        row.scale=math.min(w/660,(footer-top)/306,1.14*s)
        row.step=math.max(w/5,math.min(w*.39,354*row.scale))
        if n==2 then row.step=math.min(w*.38,510*row.scale) end
        row.motion=nil
        paintStages(story.stage)
    end
    function story.layout()
        story.reflow()
        local w,h=screen.w,screen.h
        if story.w==w and story.h==h then return end
        story.w,story.h=w,h
        local map=story.maps[story.map]
        local s=math.min(w/(w/h<1.08 and 760 or 1080),h/720)
        local bar=math.min(w/600,h/720)
        place(nav,w-115*s,59*s,s)
        cover(veil,w,h,1672,941)
        child(story.view,"Shade").Alpha=.18
        if story.drag then
            if story.drag.hit then feedback.press(story.drag.hit.btn,false) end
            story.drag=nil
            opacity(1)
        end
        story.surface.Size=Vector2.new(w,h)
        pos(story.surface,w/2,h/2)
        story.targets={}
        local r,n=story.rail,#story.groups[story.world]
        -- 徽章与进度条始终避开左边整个返回热区、右边序号及手势说明。
        r.s,r.cy=s,78*s
        r.count=math.min(w/s>=1150 and 5 or 3,n)
        if n==4 then r.count=3 end
        local room=w-366*s
        r.stride=math.min(140*s,room/(r.count+.5))
        r.cx=math.max(134*s+(r.count+.5)*r.stride/2,math.min(w/2,w-232*s-(r.count+.5)*r.stride/2))
        r.jump=n>9
        r.width=math.min(room,820*s)
        r.left,r.y=(w-r.width)/2,245*s
        r.track.Visible,r.thumb.Visible=r.jump,r.jump
        if r.jump then
            r.track.Size=Vector2.new(r.width,32*s)
            r.thumb.Size=Vector2.new(40*s,40*s)
            pos(r.track,w/2,r.y)
        end
        renderRail(story.ordinal,true)
        cover(landscape,w,h,story.map==1 and 1921 or (story.map==2 and 1817 or 1860),story.map==1 and 819 or (story.map==2 and 866 or 846))
        place(action,w-24*bar,h-22*bar,bar)
        -- 挑战按钮在右下角锚定的面板内，中心相对面板右下角为 (-145,-56)。
        story.targets[#story.targets+1]={btn=child(action,"Enter"),x=action.Position.x-145*bar,
            y=action.Position.y-56*bar,rx=111*bar,ry=42*bar}
        layoutStages(w,(r.jump and 280 or n>1 and 215 or 112)*s,h-146*bar,s)
    end
    story.reflow()
    function story.select(index,number)
        local map=story.maps[index]
        if not map or not map.stages[number] then return end
        story.map,story.stage,story.world=index,number,map.world
        story.lastStage[index]=number
        local group=story.groups[map.world]
        story.ordinal=map.ordinal
        local multi=#group>1
        child(nav,"Heading").Title=multi and (story.ordinal.." / "..#group) or map.name
        child(nav,"Rank").Title=multi and (#group>9 and "拖动定位" or "左右滑动") or "选择关卡"
        landscape.Icon=map.art
        local unlocked=story.canEnter(map,number)
        child(action,"World").Title=map.name.."   "..map.percent.."%   "..map.earned.."/"..map.maxStars.."星"
        local reason=map.blocked and ("先通关"..story.maps[map.blocked].name) or ("冒险团 Lv."..map.minLevel.." 开放")
        if story.available(map) and not unlocked then reason="先通关 "..map.chapter.."-"..map.frontier end
        child(action,"Stage").Title=unlocked and stageTitle(map,number) or reason
        skin(child(action,"Enter"),unlocked and "Enter" or "Disabled")
        local caption=label(child(action,"Enter"))
        caption.Title=unlocked and "开始挑战" or "未解锁"
        caption.TitleColor=unlocked and dark or ice
        story.w=nil
        story.layout()
    end
    function story.menu(index,number)
        story.fade,story.drag=nil,nil
        profile.Visible,entry.Visible,story.view.Visible=false,false,true
        story.select(index,number)
        opacity(1)
    end
    function story.advance(dt)
        if story.drag then story.drag.elapsed=story.drag.elapsed+dt end
        local m=story.row.motion
        if m then
            m.t=math.min(1,m.t+dt/.18)
            paintStages(story.stage+(m.from-story.stage)*(1-m.t)^3)
            if m.t>=1 then story.row.motion=nil end
        end
        local f=story.fade
        if not f then return end
        f.t=f.t+dt
        if not f.swapped and f.t>=.12 then
            f.swapped=true
            story.select(f.id,story.lastStage[f.id] or story.maps[f.id].frontier)
        end
        local a=f.swapped and math.min(1,(f.t-.12)/.22) or 1-f.t/.12
        opacity(a*a*(3-2*a)*(f.swapped and 1 or f.from))
        if f.swapped and a>=1 then story.fade=nil end
    end
    -- 启动时创建隐藏的世界选择页。七个槽位循环使用，列表与关卡编号独立。
    local worlds={
        {name="提瓦特",level=story.maps[1].minLevel,map=1},
        {name="星穹列车",level=5},
        {name=story.maps[2].name,level=story.maps[2].minLevel,map=2},
        {name="苍雪之境",level=15}
    }
    local deck={pos=0,dest=0,time=0,slots={},sky={},mix={},from={}}
    local function wrap(j) return j%#worlds+1 end
    local function texture(key) return "sandboxId://Story/Worlds/"..key..".png" end
    local function buildDeck()
        local clear=ColorQuad.new(0,0,0,0)
        local function make(parent,kind,key,z)
            local q=SandboxNode.new(kind,parent)
            q.Name=key
            q.Pivot=Vector2.new(.5,.5)
            q.FillColor=kind=="UIImage" and ColorQuad.new(255,255,255,255) or clear
            q.RenderIndex=z
            q.IsTouchEventBlocked=false
            return q
        end
        local root=make(hud,"UIPanel","Worlds",16)
        deck.root=root
        root.Visible=false
        local function picture(parent,key,art,z)
            local q=make(parent,"UIImage",key,z)
            q.IsAutoSize=false
            q.ClickPass=true
            if art then q.Icon=texture(art) end
            return q
        end
        local function caption(parent,key,z,size,tint)
            local q=make(parent,"UITextLabel",key,z)
            q.IsAutoSize=Enum.AutoSizeType.SHRINK
            q.TextHAlignment=Enum.TextHAlignment.Center
            q.TextVAlignment=Enum.TextVAlignment.Center
            q.AutoTranslator=false
            q.TitleColor=tint
            q.FontSize=size
            q.OutlineEnable=true
            q.OutlineSize=2
            q.OutlineColor=ColorQuad.new(5,17,37,255)
            q.ShadowEnable=true
            q.ShadowColor=ColorQuad.new(4,15,32,210)
            q.ShadowOffset=Vector2.new(0,2)
            return q
        end
        local function zone(parent,key,z)
            local q=make(parent,"UIButton",key,z)
            q.Icon=""
            q.Title=""
            q.ClickPass=false
            q.IsTouchEventBlocked=true
            q.EnableDefaultSound=false
            return q
        end
        -- One fixed target for the entire carousel. Moving cards never take pointer ownership.
        local function cardAt(p)
            local nearest,best=nil,math.huge
            for _,s in ipairs(deck.slots) do
                if s.root.Visible and s.k and math.abs(p.x-s.x)<=190*s.k and math.abs(p.y-s.y)<=263*s.k then
                    local distance=math.abs(s.j-deck.pos)
                    if distance<best then nearest,best=s,distance end
                end
            end
            return nearest
        end
        local function bind(q)
            q.TouchBegin:Connect(function(_,button,p)
                if not root.Visible or button~=0 or not p then return end
                local slot=cardAt(p)
                deck.drag={x=p.x,y=p.y,start=deck.pos,j=slot and slot.j,
                    settled=deck.pos==deck.dest,at=deck.time,last=p.x,v=0}
            end)
            local function move(_,button,p)
                local d=deck.drag
                if not d or not p or button~=0 then return end
                local dx=d.x-p.x
                local dy=d.y-p.y
                if not d.axis then
                    if math.max(math.abs(dx),math.abs(dy))<deck.slop then return end
                    d.axis=math.abs(dx)>=math.abs(dy) and "x" or "y"
                end
                if d.axis~="x" then return end
                if p.x~=d.last then
                    local dt=math.max(.016,deck.time-d.at)
                    d.v=.35*d.v+.65*(d.last-p.x)/dt/deck.step
                    d.last,d.at=p.x,deck.time
                end
                deck.pos=d.start+dx/deck.step
                deck.dirty=true
            end
            q.TouchMove:Connect(move)
            q.TouchEnd:Connect(function(node,button,p)
                local d=deck.drag
                if not d or button~=0 then return end
                move(node,button,p)
                deck.drag=nil
                if d.axis=="x" then
                    local travel=deck.pos-d.start
                    local speed=deck.time-d.at<.11 and d.v or 0
                    local flick=math.abs(travel)>=.065 and math.abs(speed)>1.05 and travel*speed>0
                    local snap=math.floor(deck.pos+.5)
                    if (math.abs(travel)>=.23 or flick) and snap==math.floor(d.start+.5) then
                        snap=snap+(travel>0 and 1 or -1)
                    end
                    deck.dest=snap
                elseif not d.axis and d.j and p then
                    local target=cardAt(p)
                    if not target or target.j~=d.j then return end
                    feedback.tap(target.root,p)
                    deck.dest=d.j
                    if d.settled and d.j==d.start then
                        local world=worlds[wrap(d.j)]
                        if guild.level>=world.level and world.map then
                            root.Visible=false
                            story.menu(world.map,story.lastStage[world.map] or story.maps[world.map].frontier)
                        else
                            deck.pulse=.28
                        end
                    end
                end
            end)
        end
        for i=1,#worlds do
            local q=picture(root,"Vista"..i,i==2 and "ExpressVista" or "Vista"..i,i)
            q.Alpha=0
            deck.sky[i]=q
        end
        deck.surface=zone(root,"Swipe",60)
        bind(deck.surface)
        for i=1,7 do
            local card=make(root,"UIPanel","Slot"..i,12)
            local slot={root=card,face=picture(card,"Painting",nil,1),
                lock=picture(card,"Seal","TravelSeal",4),rim=picture(card,"Rim","Wishlight",5),
                trim=picture(card,"Border","Wayfinder",3),title=caption(card,"NameLabel",4,48,white),
                gate=caption(card,"Gate",4,28,white)}
            card.Size=Vector2.new(380,526)
            slot.face.Size=card.Size
            slot.trim.Size=Vector2.new(388,534)
            pos(slot.trim,190,263)
            slot.title.Size=Vector2.new(316,67)
            pos(slot.title,190,421)
            slot.title.OutlineSize=3
            pos(slot.face,190,263)
            slot.rim.Size=Vector2.new(62,62)
            pos(slot.rim,190,4)
            slot.lock.Size=Vector2.new(122,122)
            pos(slot.lock,190,199)
            slot.gate.Size=Vector2.new(292,43)
            pos(slot.gate,190,493)
            deck.slots[i]=slot
        end
        deck.returnArt=picture(root,"ReturnArt","CompassBack",62)
        deck.back=zone(root,"Back",63)
        feedback.targets[deck.back]={deck.returnArt}
        feedback.bind(deck.back,function()
            deck.drag=nil
            root.Visible=false
            profile.Visible=true
            entry.Visible=true
            story.reflow()
            profileText()
        end)
        deck.hint=caption(root,"Hint",56,32,white)
        deck.hint.Size=Vector2.new(500,45)
        deck.hint.OutlineSize=3
        -- A whole painted wheel turns on each axle. Park the same layers on side cards.
        function deck.paint(slot)
            local m=make(slot.root,"UIPanel","TeyvatMotion",2)
            m.Size=Vector2.new(380,526)
            m.ClickPass=true
            pos(m,190,263)
            local function layer(name,art,x,y,w,h,z)
                local q=picture(m,name,art,z)
                q.Size=Vector2.new(w,h)
                pos(q,x,y)
                return q
            end
            local scene={root=m,seeds={},lights={},tiles={}}
            for row=0,3 do
                for col=0,3 do
                    local n=4*row+col+1
                    local x=6+col*92-(col>0 and 1 or 0)
                    local y=9+row*100-(row>0 and 1 or 0)
                    local w=(col==0 or col==3) and 93 or 94
                    local h=(row==0 or row==3) and 101 or 102
                    local q=layer("Tile"..n,"OldTown"..n,x,y,w,h,0)
                    q.Pivot=Vector2.new(0,0)
                    pos(q,x,y)
                    scene.tiles[n]=q
                end
            end
            scene.near=layer("NearMill","AnemoSails",94,82,134,134,1)
            scene.far=layer("FarMill","AnemoSails",356,137,33,33,1)
            scene.flower=layer("Dandelion","RoundBloom",70,325,111,166,3)
            scene.small=layer("SmallBloom","RoundBloom",135,360,59,89,3)
            for i=1,15 do scene.seeds[i]=layer("Seed"..i,"DriftingClock",0,0,41,41,4) end
            for i=1,7 do scene.lights[i]=layer("Water"..i,"GoldFlare",0,0,23,13,2) end
            slot.scene=scene
        end
        -- One prebound sequence follows the selected slot. Its lock and frame are separate.
        local strip=make(root,"UIPanel","ExpressSequence",2)
        strip.Size=Vector2.new(368,400)
        strip.Visible=false
        strip.ClickPass=true
        local rail={root=strip,frames={}}
        deck.rail=rail
        for i=1,72 do
            local key=string.format("Express%02d",i)
            local frame=picture(strip,key,key,1)
            frame.Size=strip.Size
            pos(frame,184,200)
            frame.Visible=false
            rail.frames[i]=frame
        end
        -- Glowing edge underneath the card and reflected light above it.
        deck.halo=picture(root,"OuterLight","SunCorona",39)
        deck.reflection=picture(root,"InnerLight","SunCorona",45)
        deck.halo.Size=Vector2.new(534,676)
        deck.reflection.Size=Vector2.new(526,660)
        deck.glints={}
        for i=1,60 do
            local q=picture(root,"Dust"..i,i%3==0 and "Wishlight" or "GoldFlare",48)
            q.Size=Vector2.new(36,36)
            deck.glints[i]=q
        end
        deck.make,deck.picture,deck.caption,deck.zone=make,picture,caption,zone
    end
    -- A three-second gust. The stem base stays planted as the two heads lean and rebound.
    local function breeze(f,small)
        local phase=(f-(small and 4 or 0))%72
        local gust=phase<32 and math.sin(phase*math.pi/32)^2 or 0
        local recoil=phase>=32 and phase<54 and math.sin((phase-32)*math.pi/22)^2 or 0
        return (small and 11 or 9)*gust-2.3*recoil+1.4*math.sin(phase*math.pi/36)
    end
    local function swayFlower(q,f,small)
        local angle=breeze(f,small)
        local r=angle*math.pi/180
        local half=small and 44.5 or 83
        q.Rotation=angle
        q.Position=Vector2.new((small and 135 or 70)+half*math.sin(r),
            (small and 360 or 325)+half*(1-math.cos(r)))
    end
    -- Release times in 24 Hz frames. Most seeds lift during the same gust.
    local launch={7,10,12,13,15,16,17,19,20,22,24,26,37,48,62}
    local function scatterSeed(q,i,f)
        local start=launch[i]
        local age=(f-start)%72
        local lifetime=48+(i*7)%21
        q.Visible=age<lifetime
        if not q.Visible then return end
        local p=age/lifetime
        local small=i%3==0
        local r=breeze(start,small)*math.pi/180
        local x=(small and 135 or 70)+(small and 67 or 125)*math.sin(r)
        local y=(small and 338 or 283)+(small and 67 or 125)*(1-math.cos(r))
        local wave=p*6.283185+i*2.4
        local drift=(1-(1-p)^1.46)
        local distance=(small and 134 or 192)+(i*19)%52
        local rise=85+(i*47)%138
        q.Alpha=math.min(1,p*9,(1-p)*5)
        q.Rotation=-8+math.sin(wave)*27+math.cos(wave*1.7)*12
        place(q,x+16+distance*drift+9*math.sin(wave),
            y-16-rise*p^.89+14*math.cos(wave),(.69+(i%4)*.13)*(.68+.32*math.min(1,p*6)))
    end
    local function paintFrame(scene,f)
        if scene.frame==f then return end
        scene.frame=f
        local turn=f/72
        scene.near.Rotation=f*2.5
        scene.far.Rotation=-f*5
        swayFlower(scene.flower,f,false)
        swayFlower(scene.small,f,true)
        for i,q in ipairs(scene.seeds) do scatterSeed(q,i,f) end
        for i,q in ipairs(scene.lights) do
            local p=(turn*2+i*.618)%1
            q.Alpha=.85*math.sin(p*math.pi)^2
            pos(q,125+28*i+9*p,326+(i*23)%37)
        end
    end
    local function expressFrame(slot,t)
        local rail=deck.rail
        if slot.id~=2 then
            if rail.slot then
                rail.root.Visible=false
                rail.slot=nil
            end
            return
        end
        if rail.slot~=slot then
            rail.slot=slot
            rail.root.Parent=slot.root
            pos(rail.root,190,209)
            rail.start=t
            rail.root.Visible=true
        end
        local f=math.floor((t-rail.start)*24+.00001)%72+1
        if rail.index==f and rail.locked==slot.locked then return end
        local old=rail.frames[rail.index]
        local frame=rail.frames[f]
        frame.Grayed=slot.locked
        frame.Visible=true
        if old and old~=frame then old.Visible=false end
        rail.index,rail.locked=f,slot.locked
    end
    local function animateWorld()
        local slot=deck.focus
        local t=deck.time
        local k=slot.k
        local a=math.abs(deck.pos-slot.j)
        expressFrame(slot,t)
        deck.playing=slot.id==1 and not slot.locked
        if deck.playing then paintFrame(slot.scene,math.floor(t*24)%144) end
        if deck.nextDust and t<deck.nextDust and deck.dustSlot==slot and not deck.drag then return end
        deck.dustSlot,deck.nextDust=slot,t+1/60
        deck.hint.Alpha=.35+.65*(.5+.5*math.cos((t-deck.hintStart)*2.85))
        local strength=math.max(0,1-a*1.75)
        local pulse=.5+.5*math.cos(t*3.9)
        local burst=math.max(0,1-(t-deck.hintStart)/.48)
        deck.halo.Alpha=strength*(.78+.22*pulse)
        deck.reflection.Alpha=strength*(.20+.20*pulse+.19*burst)
        place(deck.halo,slot.x,slot.y-3*k,k*(1+.012*pulse))
        place(deck.reflection,slot.x,slot.y-3*k,k)
        -- Staggered lifetimes. Per-particle offsets are independent of combat RNG.
        for i,q in ipairs(deck.glints) do
            local side=i%4
            local life=(t*(.64+(i%7)*.056)+i*.61803)%1
            local cycle=math.floor(t*(.64+(i%7)*.056)+i*.61803)
            local u=((i*.39173+cycle*.264)%1-.5)*2
            local x,y
            local distance=life*(36+(i%6)*6)
            local sway=math.sin(3*life+i)*4
            if side<2 then
                x=(side==0 and -1 or 1)*(188+distance)
                y=u*239-18*life+sway
            else
                x=u*165+sway+life*14
                y=(side==2 and -1 or 1)*(261+distance*.57)
            end
            local flash=math.sin(life*math.pi)^.65
            local twinkle=.82+.18*math.cos(life*15+i)
            q.Alpha=flash*strength*twinkle
            q.Rotation=i*11
            place(q,slot.x+x*k,slot.y+y*k,k*(.44+(i%5)*.17)*(.42+.78*flash)*twinkle)
        end
    end
    local function arrangeDeck(w,h)
        local function rect(q,x,y,width,height)
            q.Size=Vector2.new(width,height)
            pos(q,x+width/2,y+height/2)
        end
        deck.w,deck.h=w,h
        rect(deck.root,0,0,w,h)
        local s=math.min(w/544,h/647)
        story.placeBack(deck.returnArt,deck.back,w,h)
        deck.scale=s
        deck.cy=h/2-24*s
        deck.step=384*s
        deck.slop=math.max(5,deck.step*.023)
        deck.hintY=deck.cy+320*s
        rect(deck.surface,0,0,w,h)
        for i,q in ipairs(deck.sky) do
            if i==1 then cover(q,w,h,1859,846)
            elseif i==2 then cover(q,w,h,1860,846)
            else cover(q,w,h,1086,476) end
        end
        if deck.drag then deck.drag=nil deck.dest=math.floor(deck.pos+.5) end
        deck.dirty,deck.dirtyHint=true,true
    end
    local function renderDeck()
        local center=math.floor(deck.pos+.5)
        local idx=wrap(center)
        if deck.selected~=idx or deck.level~=guild.level then
            local world=worlds[idx]
            local locked=guild.level<world.level
            deck.hint.Title=locked and ("冒险团 Lv."..world.level.." 解锁") or
                (world.map and "点击进入" or (world.name.." · 敬请期待"))
            deck.hint.TitleColor=locked and gold or white
            deck.hintStart=deck.time
            deck.pulse=0
            if deck.selected~=idx then
                for i=1,#worlds do deck.from[i]=deck.mix[i] or (i==idx and 1 or 0) end
                deck.fade=deck.selected and 0 or 1
            end
            deck.selected,deck.level=idx,guild.level
            print("[Worlds] "..world.name)
        end
        for j=center-3,center+3 do
            local slot=deck.slots[j%7+1]
            local id=wrap(j)
            local d=j-deck.pos
            local a=math.abs(d)
            local side=math.min(a,1)
            local extra=math.max(0,a-1)
            local k=deck.scale*(1-.19*side-.12*extra)
            local x=deck.w/2+(d<0 and -1 or 1)*deck.step*(side+.77*extra)
            local visible=a<2.48 and x+190*k>0 and x-190*k<deck.w
            slot.root.Visible=visible
            if visible then
                local locked=guild.level<worlds[id].level
                if slot.id~=id or slot.locked~=locked then
                    slot.id,slot.locked=id,locked
                    if id==1 and not slot.scene then deck.paint(slot) end
                    if slot.scene then slot.scene.root.Visible=id==1 end
                    slot.face.Visible=id~=1
                    slot.face.Grayed=id==2 and locked
                    if id==2 then
                        slot.face.Size=Vector2.new(368,400)
                        pos(slot.face,190,209)
                        slot.face.Icon=texture("Express01")
                    elseif id~=1 then
                        slot.face.Size=Vector2.new(382,538)
                        pos(slot.face,190,264)
                        slot.face.Icon=texture((locked and "Muted" or "View")..id)
                    end
                    slot.title.Title=worlds[id].name
                    slot.lock.Visible=locked
                    slot.gate.TitleColor=locked and white or gold
                end
                local line=locked and ("冒险团 Lv."..worlds[id].level) or ("探索度 "..exploration(worlds[id]).."%")
                if slot.line~=line then
                    slot.gate.Title=line
                    slot.line=line
                end
                slot.j=j
                slot.root.RenderIndex=40-math.floor(10*a)
                slot.x,slot.y,slot.k=x,deck.cy+side*13*deck.scale,k
                if j==center then deck.focus=slot
                elseif id==1 and not slot.scene.frame then paintFrame(slot.scene,0) end
                place(slot.root,slot.x,slot.y,k)
                slot.rim.Visible=a<1
                slot.rim.Alpha=(1-side)^2
                slot.face.Alpha=math.min(1,(2.48-a)*2.1)
                if id==1 then slot.scene.root.Alpha=slot.face.Alpha end
                slot.lock.Alpha=slot.face.Alpha
                slot.gate.Alpha=slot.face.Alpha
                slot.trim.Alpha=slot.face.Alpha
                slot.title.Alpha=slot.face.Alpha
            end
        end
        deck.dirty=false
    end
    function story.slide(dt)
        story.reflow()
        deck.time=deck.time+dt
        if deck.w~=screen.w or deck.h~=screen.h then arrangeDeck(screen.w,screen.h) end
        if not deck.drag and deck.pos~=deck.dest then
            deck.pos=deck.dest+(deck.pos-deck.dest)*math.exp(-dt*14)
            if math.abs(deck.pos-deck.dest)<.003 then deck.pos=deck.dest end
            deck.dirty=true
        end
        if deck.dirty or deck.level~=guild.level then renderDeck() end
        animateWorld()
        if deck.fade then
            -- Blend from the current mix, including when a swipe reverses mid-fade.
            -- Each layer is normalized against the opaque stack below it.
            local t=math.min(1,deck.fade+dt/.42)
            local eased=t*t*(3-2*t)
            local sum=0
            for i,q in ipairs(deck.sky) do
                local weight=deck.from[i]*(1-eased)+(i==deck.selected and eased or 0)
                deck.mix[i]=weight
                sum=sum+weight
                q.Alpha=sum>0 and weight/sum or 0
            end
            deck.fade=t<1 and t or nil
        end
        if deck.dirtyHint or deck.pulse>0 or deck.lastY~=deck.hintY or deck.lastWidth~=deck.w then
            deck.lastY,deck.lastWidth=deck.hintY,deck.w
            deck.pulse=math.max(0,deck.pulse-dt)
            place(deck.hint,deck.w/2,deck.hintY,deck.scale*(1+.08*math.sin(deck.pulse*math.pi/.28)))
            deck.dirtyHint=false
        end
    end
    function story.worlds(index)
        if not deck.root then buildDeck() end
        story.view.Visible=false
        entry.Visible=false
        profile.Visible=false
        story.reflow()
        deck.root.Visible=true
        deck.pos,deck.dest=index,index
        deck.drag,deck.selected,deck.dirty,deck.dirtyHint=nil,nil,true,true
        deck.mix={}
        story.slide(0)
    end
    story.deck=deck
    buildDeck()
    do
        feedback.star=deck.picture(hud,"TapFlare","Wishlight",640)
        feedback.star.Visible=false
        feedback.size=feedback.size or 80
    end
    -- 地图和关卡共用固定触摸层。松手后才区分选关、挑战、换副本。
    do
        story.badges={}
        story.rail={track=deck.picture(story.view,"ChapterTrack",nil,6),
            thumb=deck.picture(story.view,"ChapterCursor",nil,7)}
        story.rail.track.Icon="sandboxId://Story/Voyage.png"
        story.rail.thumb.Icon="sandboxId://Story/Polaris.png"
        for i=1,7 do
            local q=deck.picture(story.view,"Crest"..i,nil,6)
            local t=deck.caption(story.view,"Nation"..i,7,23,white)
            local lock=deck.picture(story.view,"Gate"..i,"TravelSeal",8)
            local pct=deck.caption(story.view,"Explored"..i,7,22,gold)
            story.badges[i]={icon=q,text=t,lock=lock,progress=pct}
            feedback.targets[q]={q,t,lock,pct}
        end
        local row={slots={},visuals={},track=deck.picture(story.view,"StageTrack",nil,6),
            thumb=deck.picture(story.view,"StageCursor",nil,7)}
        story.row=row
        row.track.Icon="sandboxId://Story/Voyage.png"
        row.thumb.Icon="sandboxId://Story/Polaris.png"
        row.visuals={row.track,row.thumb}
        for i=1,7 do
            local root=child(story.view,"Pin"..i)
            local pick=child(root,"Pick")
            local c={root=root,pick=pick,pic=child(pick,"Skin"),text=label(pick),
                lock=child(root,"Lock"),state=child(root,"State"),stars={}}
            row.slots[i]=c
            feedback.targets[pick]={root}
            for _,v in ipairs({c.pic,c.text,c.state,c.lock}) do row.visuals[#row.visuals+1]=v end
            for j=1,3 do
                c.stars[j]=child(root,"Star"..j)
                row.visuals[#row.visuals+1]=c.stars[j]
            end
        end
        local function choose(i)
            local from=row.value
            story.select(story.map,i)
            if from~=i then
                row.motion={from=from,t=0}
                paintStages(from)
            end
        end
        local function jump(x)
            local n=#story.maps[story.map].stages
            paintStages(1+round((n-1)*math.min(1,math.max(0,(x-row.left)/row.width))))
        end
        local surface=deck.zone(story.view,"MapSwipe",9)
        story.surface=surface
        local function hit(p)
            for _,v in ipairs(story.targets) do
                if math.abs(p.x-v.x)<=v.rx and math.abs(p.y-v.y)<=v.ry then return v end
            end
        end
        local function seek(d,x)
            local r=story.rail
            local f=math.min(1,math.max(0,(x-r.left)/r.width))
            d.dest=1+round(f*(#story.groups[story.world]-1))
            renderRail(d.dest,false)
        end
        surface.TouchBegin:Connect(function(_,key,p)
            if key~=0 or not p or not story.view.Visible or story.fade or story.drag then return end
            local r=story.rail
            if p.x<=116*r.s and p.y<=109*r.s then return end
            if row.motion and p.y>=row.top and p.y<=row.bottom then row.motion=nil end
            if row.jump and math.abs(p.y-row.trackY)<=25*r.s and p.x>=row.left-10*r.s and p.x<=row.left+row.width+10*r.s then
                story.drag={locate=true,elapsed=0}
                jump(p.x)
                return
            end
            if r.jump and math.abs(p.y-r.y)<=31*r.s and p.x>=r.left-12*r.s and p.x<=r.left+r.width+12*r.s then
                story.drag={seek=true,elapsed=0}
                seek(story.drag,p.x)
                return
            end
            local t=hit(p)
            local inList=p.y>=row.top and p.y<=row.bottom and story.available(story.maps[story.map])
            story.drag={x=p.x,y=p.y,hit=t,list=inList,origin=row.value,slop=math.max(7,math.min(screen.w,screen.h)*.018),
                threshold=math.min(screen.w*.15,screen.h*.24),elapsed=0}
            if t then feedback.press(t.btn,true) end
        end)
        local function move(_,key,p)
            local d=story.drag
            if key~=0 or not p or not d then return end
            if d.locate then jump(p.x) return end
            if d.seek then seek(d,p.x) return end
            local dx,dy=d.x-p.x,d.y-p.y
            if not d.axis and math.max(math.abs(dx),math.abs(dy))>=d.slop then
                d.axis=math.abs(dx)>math.abs(dy)*1.15 and "x" or "y"
                if d.hit then feedback.press(d.hit.btn,false) end
            end
            if d.axis=="x" and d.list then
                d.travel=dx/row.step
                paintStages(d.origin+d.travel)
                return
            end
            if d.axis=="x" and #story.groups[story.world]>1 then
                d.dx=dx
                local rail=d.hit and d.hit.region
                local shift=dx/story.rail.stride
                if not rail then shift=math.max(-1,math.min(1,dx/d.threshold)) end
                renderRail(story.ordinal+shift,false)
                d.steps=rail and math.max(1,round(math.abs(shift))) or 1
                if rail then d.threshold=story.rail.stride*.58 end
                d.progress=math.min(1,math.abs(dx)/d.threshold)
                opacity(1-.48*d.progress)
            end
        end
        surface.TouchMove:Connect(move)
        surface.TouchEnd:Connect(function(node,key,p)
            local d=story.drag
            if key~=0 or not d then return end
            move(node,key,p)
            story.drag=nil
            if d.locate or d.travel then
                local dest=round(row.value)
                if not p then dest=story.stage
                elseif d.locate then feedback.tap(row.thumb,p)
                elseif dest==story.stage and math.abs(d.travel)>=(d.elapsed<.22 and .16 or .36) then
                    dest=story.stage+(d.travel>0 and 1 or -1)
                end
                choose(math.min(#story.maps[story.map].stages,math.max(1,dest)))
                return
            end
            if d.seek then
                local id=p and story.groups[story.world][d.dest]
                if id and id~=story.map then
                    feedback.tap(story.rail.thumb,p)
                    story.fade={id=id,t=0,from=1}
                else renderRail(story.ordinal,false) end
                return
            end
            if d.dx and p then
                local fast=d.elapsed<.22 and math.abs(d.dx)>=math.max(d.slop*2,d.threshold*.38)
                if d.progress>=1 or fast then
                    local group=story.groups[story.world]
                    local i=(story.ordinal-1+(d.dx>0 and d.steps or -d.steps))%#group+1
                    renderRail(i,false)
                    story.fade={id=group[i],t=0,from=1-.48*d.progress}
                    return
                end
            elseif not d.axis and d.hit then
                feedback.press(d.hit.btn,false)
                if p and hit(p)==d.hit and story.view.Visible then
                    feedback.tap(d.hit.btn,p)
                    if d.hit.region then
                        if d.hit.region~=story.map then story.fade={id=d.hit.region,t=0,from=1} end
                    elseif d.hit.stage then choose(d.hit.stage)
                    else story.enter(story.map,story.stage) end
                end
            end
            if d.list and not row.motion and row.value~=story.stage then row.motion={from=row.value,t=0} end
            if d.dx then renderRail(story.ordinal,false) end
            opacity(1)
        end)
    end

    -- 故事胜利沿用原结算容器和遮罩，普通战斗、失利和平局不切换皮肤。
    local function buildVictory()
        local artRoot="sandboxId://Story/Settlement/"
        local win=deck.make(result,"UIPanel","StoryWin",12)
        win.Size=Vector2.new(864,576)
        pos(win,432,288)
        win.Visible=false
        win.ClickPass=true
        local function art(name,path,x,y,w,h)
            local pic=deck.picture(win,name,nil,2)
            pic.Icon=path
            pic.Size=Vector2.new(w,h)
            pos(pic,x,y)
            return pic
        end
        local function text(name,title,x,y,w,size,tint)
            local t=deck.caption(win,name,4,size,tint or white)
            t.Size=Vector2.new(w,size+15)
            t.ClickPass=true
            t.Title=title
            pos(t,x,y)
            return t
        end
        local function actionButton(name,title,skin,x,tint)
            local pic=art(name.."Skin","sandboxId://Story/"..skin..".png",x,479,244,78)
            local t=text(name.."Title",title,x,479,195,31,tint)
            if tint==dark then t.OutlineEnable,t.ShadowEnable=false,false end
            local btn=deck.zone(win,name,8)
            btn.Size=Vector2.new(244,78)
            pos(btn,x,479)
            feedback.targets[btn]={pic,t}
            return {pic=pic,t=t,btn=btn}
        end
        text("Heading","战斗胜利",432,173,540,54,gold)
        local stars={}
        for i=1,3 do
            local size=i==2 and 150 or 120
            stars[i]=art("Star"..i,artRoot.."Empty.png",432+(i-2)*128,i==2 and 68 or 81,size,size)
        end
        local coin=art("Coin",artRoot.."Coin.png",295,288,132,132)
        local money=text("Coins","",295,385,242,35,white)
        local gem=art("Crystal",artRoot.."Crystal.png",569,288,132,132)
        local amount=text("Crystals","",569,385,242,35,white)
        local back=actionButton("Return","返回","Royal",295,white)
        local nextButton=actionButton("Next","下一关","RoyalGold",569,dark)
        local function placeButton(b,x,y)
            pos(b.pic,x,y)
            pos(b.t,x,y)
            pos(b.btn,x,y)
        end
        local function showing()
            return win.Visible and result.Visible and duel.Visible and story.saved and not active and not loading
        end
        feedback.bind(back.btn,function()
            if showing() then home() story.syncBack() end
        end)
        feedback.bind(nextButton.btn,function()
            if not showing() or not nextButton.btn.Visible then return end
            story.enter(story.saved.map,story.saved.stage+1)
        end)
        function story.fitResult(w,h)
            local k=win.Visible and math.min(w/898,h/592) or math.min(w/650,h/600)
            place(result,w/2,h/2,k)
        end
        function story.clearVictory()
            if not win.Visible then return end
            win.Visible=false
            story.receipt=nil
            child(result,"Verdict").Visible=true
            child(result,"Summary").Visible=true
            child(result,"Retry").Visible=true
            result.Icon="sandboxId://Story/Ledger.png"
            result.Size=Vector2.new(566,292)
            story.fitResult(dimensions())
        end
        function story.showVictory(r)
            story.receipt=r
            local run=story.saved
            local hasNext=story.canEnter(story.maps[run.map],run.stage+1)
            child(result,"Verdict").Visible=false
            child(result,"Summary").Visible=false
            child(result,"Retry").Visible=false
            result.Icon=artRoot.."Victory.png"
            local paid=r.coins>0 or r.crystals>0
            local height=paid and 576 or 380
            result.Size=Vector2.new(864,height)
            win.Size=Vector2.new(864,height)
            pos(win,432,height/2)
            for i,pic in ipairs(stars) do
                pic.Icon=artRoot..(i<=r.stars and "Lit.png" or "Empty.png")
            end
            coin.Visible,money.Visible=r.coins>0,r.coins>0
            gem.Visible,amount.Visible=r.crystals>0,r.crystals>0
            local cx,gx=r.crystals>0 and 295 or 432,r.coins>0 and 569 or 432
            pos(coin,cx,288)
            pos(money,cx,385)
            pos(gem,gx,288)
            pos(amount,gx,385)
            money.Title="金币 +"..r.coins
            amount.Title="晶石 +"..r.crystals
            nextButton.btn.Visible,nextButton.t.Visible,nextButton.pic.Visible=hasNext,hasNext,hasNext
            placeButton(back,hasNext and 295 or 432,height-97)
            placeButton(nextButton,569,height-97)
            win.Visible=true
            story.fitResult(dimensions())
        end
    end
    buildVictory()
    -- 角色图鉴与战斗共用角色定义。图鉴不改变阵容，也不使用测试面板的等级。
    local function buildGallery()
        local function size(q,w,h)
            q.Size=Vector2.new(w,h)
            return q
        end
        local function panel(parent,key,w,h,z)
            local q=size(deck.make(parent,"UIPanel",key,z),w,h)
            q.ClickPass=true
            return q
        end
        local function art(parent,key,file,x,y,w,h,z)
            local q=size(deck.picture(parent,key,nil,z),w,h)
            if file then q.Icon="sandboxId://Story/"..file..".png" end
            pos(q,x,y)
            return q
        end
        local function text(parent,key,str,x,y,w,font,tint,z)
            local q=size(deck.caption(parent,key,z or 4,font,tint or white),w,font+16)
            q.ClickPass=true
            q.Title=str
            pos(q,x,y)
            return q
        end
        local function touch(parent,key,x,y,w,h,z)
            local q=size(deck.zone(parent,key,z),w,h)
            pos(q,x,y)
            return q
        end
        local function option(parent,key,str,x,y,w,h)
            local skin=art(parent,key.."Art","Royal",x,y,w,h,2)
            local cap=text(parent,key.."Title",str,x,y,w-28,23,white)
            local btn=touch(parent,key,x,y,w,h,6)
            feedback.targets[btn]={skin,cap}
            return {skin=skin,caption=cap,btn=btn,name=str}
        end
        local function style(q,on)
            q.skin.Icon="sandboxId://Story/"..(on and "ArtEnter" or "Royal")..".png"
            q.caption.TitleColor=on and dark or white
            q.caption.OutlineEnable=not on
            q.caption.ShadowEnable=not on
        end
        local link=panel(hud,"GalleryEntry",330,116,7)
        link.Visible=false
        art(link,"Skin","Gallery/Ribbon",165,58,330,110,1)
        local title=text(link,"Caption","角色图鉴",214,64,146,31,white)
        title.OutlineEnable,title.ShadowEnable=true,true
        local enter=touch(link,"Open",165,58,330,110,6)
        feedback.targets[enter]={link}
        local root=panel(hud,"Gallery",1280,720,24)
        root.Visible=false
        root.Pivot=Vector2.new(0,0)
        pos(root,0,0)
        local g={root=root,link=link,rows={},lastHero="Kaeya",pick=1,offset=1,slots={}}
        story.gallery=g
        local bg=art(root,"Hall","Gallery/Hall",0,0,1672,941,0)
        local page=panel(root,"Page",1280,720,2)
        local head=panel(page,"Top",500,78,8)
        local compass=art(root,"Compass","Worlds/CompassBack",54,46,66,66,31)
        local back=touch(root,"Back",54,46,82,82,32)
        feedback.targets[back]={compass}
        local heading=text(head,"Heading","角色图鉴",183,39,193,40,white)
        local tally=text(head,"Count","",387,40,210,25,gold)
        local filterBar=panel(page,"Filters",680,68,9)
        local filters={
            {field=3,name="稀有度",items={"全部","SSR","SR","R"},control=option(filterBar,"Rarity","稀有度",124,34,204,56)},
            {field=2,name="职业",items={"全部","护卫","战士","射手","法师","辅助"},control=option(filterBar,"Role","职业",340,34,204,56)},
            {field="element",name="元素",items={"全部","火","水","风","雷","草","冰","岩"},control=option(filterBar,"Element","元素",556,34,204,56)}
        }
        for _,f in ipairs(filters) do f.selected=1 end
        local empty=text(page,"Empty","没有符合条件的角色",640,333,544,32,white,5)
        empty.Visible=false
        local stage=panel(page,"Stage",480,416,3)
        -- 主加载已绘制首帧。每个角色的首帧保留原节点，不再重设 Icon。
        local idle={pose={},gear={},aura={},bound=0,first={},banks={},recent={}}
        g.idle=idle
        local warm=panel(root,"GalleryWarm",8,8,0)
        pos(warm,4,4)
        bg.RenderIndex=1
        local function beginDisplay(r)
            local key=((r.owned or r.s[3]=="SSR") and "Actor_" or "Locked_")..r.key
            local b=idle.banks[key]
            if not b then
                local group=panel(stage,key,480,416,1)
                group.Visible=false
                pos(group,240,208)
                b={group=group,pose={index=1},gear={index=1},aura={index=1}}
                idle.banks[key]=b
            end
            idle.bank,idle.group,idle.owner=b,b.group,r
            idle.pose,idle.gear,idle.aura=b.pose,b.gear,b.aura
        end
        local function first(track,path,z,width)
            if not path or track[1] then return end
            local q=assert(idle.first[path.."1.png"],"Missing gallery preview "..path)
            q.Visible=false
            q.Parent=idle.group
            q.RenderIndex=z
            size(q,width,width)
            pos(q,240,208)
            track[1]=q
        end
        local function stopIdle()
            stage.Visible=false
            g.reveal,g.opacity=nil,0
            if idle.group then
                idle.group.Visible=false
                for _,track in ipairs({idle.pose,idle.gear,idle.aura}) do
                    selectLayer(track,1,false)
                end
                if idle.bank.sequence then idle.bank.sequence.Visible=false end
            end
            idle.group,idle.owner,idle.row,idle.bank,idle.bound=nil,nil,nil,nil,0
            idle.mount,idle.portrait=nil,nil
            idle.pose,idle.gear,idle.aura={},{},{}
            idle.bodyPath,idle.gearPath,idle.fxPath,idle.fxRate=nil,nil,nil,nil
        end
        -- 动画缓存仅留最近两名角色，首帧、未获取头像与完整动画的生命周期分开。
        local function prepareSequence(b)
            local list=idle.recent
            for i=#list,1,-1 do if list[i]==b then table.remove(list,i) end end
            table.insert(list,1,b)
            if #list>2 then
                local old=table.remove(list)
                old.sequence.Visible=false
                old.sequence:Destroy()
                old.sequence,old.pending,old.ready=nil,nil,nil
                for _,track in ipairs({old.pose,old.gear,old.aura}) do
                    for n=#track,2,-1 do track[n]=nil end
                end
            end
            if not b.sequence then
                b.sequence=panel(warm,"Sequence_"..idle.row.key,480,416,1)
                pos(b.sequence,4,4)
                b.pending,b.bound,b.budget={},1,0
            end
            b.sequence.Visible=true
            idle.bound=b.bound
        end
        local function queueFrame(b,track,key,path,z,n,width)
            if not path then return end
            local q=art(b.sequence,key..n,nil,240,208,4,4,z)
            local url=path..n..".png"
            local item={q=q,url=url,width=width,draws=0,age=0,w=z==3 and 128 or 320}
            item.h=item.w
            q.Icon=url
            track[n]=q
            b.pending[#b.pending+1]=item
            if content and not matched(checkStatus(url),"Success",1) then
                pcall(function()
                    local asset=SandboxNode.new("AssetObject")
                    item.asset=asset
                    asset.AssetId=url
                    asset.AssetResType=Enum.AssetResType.Texture
                    content:PreloadAsync(function(_,state)
                        -- 回调只写自己的记录，不能改当前选中角色。
                        item.loaded=matched(state,"Success",1)
                    end,asset)
                end)
            end
        end
        local function finishFrames(b,dt)
            -- 在不透明的图鉴背景后预绘真实播放节点，未知状态不能直接当成已加载。
            for i=#b.pending,1,-1 do
                local item=b.pending[i]
                local q=item.q
                local status=checkStatus(item.url)
                if item.loaded or matched(status,"Success",1) or sized(q,item) then
                    item.draws=item.draws+1
                    if item.draws>=2 then
                        q.Visible=false
                        size(q,item.width,item.height or item.width)
                        item.asset=nil
                        table.remove(b.pending,i)
                    end
                else
                    item.age=item.age+dt
                    if item.age>3 and not item.retry then
                        -- 同一个节点始终对应同一帧，重试期间维持已显示的姿势。
                        item.retry=true
                        q.Icon=""
                        q.Icon=item.url
                    end
                end
            end
        end
        local function warmSequence(b,dt)
            finishFrames(b,dt)
            b.budget=math.min(4,b.budget+dt*64)
            while b.bound<idle.limit and b.budget>=1 and #b.pending<=12 do
                local n=b.bound+1
                queueFrame(b,idle.pose,"Pose",idle.bodyPath,1,n,396)
                queueFrame(b,idle.gear,"Gear",idle.gearPath,2,n,396)
                if n<=24 then queueFrame(b,idle.aura,"Aura",idle.fxPath,3,n,160) end
                b.bound,b.budget=n,b.budget-1
            end
            idle.bound=b.bound
            if b.bound==idle.limit and #b.pending==0 then
                b.sequence.Parent=b.group
                pos(b.sequence,240,208)
                b.ready=true
                print("[Gallery] sequence ready "..idle.row.key.." "..idle.limit.."/"..idle.limit)
            end
        end
        local function readyFrame(q)
            if not q then return false end
            if idle.first[q.Icon]==q then return true end
            local status=checkStatus(q.Icon)
            return not (matched(status,"Failed",2) or matched(status,"TimeOut",4) or matched(status,"Loading",3))
        end

        local function playPose(n,j)
            local r=idle.row
            if not r or r~=g.current or idle.owner~=r then return end
            if n<=idle.bound and (n~=idle.pose.index or not idle.pose.shown) and
                readyFrame(idle.pose[n]) and (not idle.gearPath or readyFrame(idle.gear[n])) then
                selectLayer(idle.pose,n,true)
                if idle.gearPath then selectLayer(idle.gear,n,true) end
            end
            if not idle.fxPath or not idle.pose.shown then return end
            if j<=idle.bound and (j~=idle.aura.index or not idle.aura.shown) and readyFrame(idle.aura[j]) then
                selectLayer(idle.aura,j,true)
            end
            if idle.aura.shown then
                local f=idle.pose.index
                local p=r.hero and anchors[r.id][f] or troopTips[r.id][f]
                local unit=r.hero and 396/168 or 396/320
                local center=r.hero and 0 or 160
                pos(idle.aura[idle.aura.index],240+(p[1]-center)*unit,208+(p[2]-center)*unit)
            end
        end
        local function startIdle(r)
            local base="sandboxId://Battle/"
            idle.row,idle.seconds,idle.started=r,0,false
            idle.bodyPath=base..(r.hero and "Idle/"..r.key or "Troops/"..r.key.."Body").."_"
            idle.gearPath=nil
            idle.fxPath=nil
            idle.limit=r.hero and r.id>4 and 4 or 48
            if idle.limit==48 and (not r.hero or r.id~=4) then
                idle.gearPath=base..(r.hero and "Prop/"..r.key or "Troops/"..r.key.."Weapon").."_"
            end
            if idle.limit==48 and (r.hero or r.id==7) then
                idle.fxPath=base..(r.hero and "FX/"..r.key or "Troops/"..r.key.."FX").."_"
                idle.fxRate=r.hero and ({15,20,20,15})[r.id] or 12
            end
            first(idle.pose,idle.bodyPath,1,396)
            first(idle.gear,idle.gearPath,2,396)
            first(idle.aura,idle.fxPath,3,160)
            idle.bound=1
            playPose(1,1)
        end
        local function animateIdle(dt)
            if not idle.row or idle.row~=g.current or idle.owner~=g.current then return end
            if g.drag or math.abs(g.pick-g.offset)>.08 then return end
            local b=idle.bank
            if not idle.started then prepareSequence(b) idle.started=true end
            if not b.ready then
                warmSequence(b,dt)
                return
            end
            idle.seconds=(idle.seconds+math.min(dt,.125))%24
            local f=poseFrame(1,idle.seconds)
            if idle.limit==4 then f=combat.idleKey(f) end
            local j=1+math.floor(idle.seconds*(idle.fxRate or 12)+.000001)%24
            playPose(f,j)
        end
        local prompt=text(page,"Instructions","左右滑动切换角色",0,0,430,23,white,5)
        local panelInfo=panel(page,"Info",674,474,3)
        art(panelInfo,"Paper","Ledger",337,237,674,474,1)
        local name=text(panelInfo,"Hero","",184,65,174,34,white)
        local rank=text(panelInfo,"Rank","",67,65,65,28,gold)
        local owned=text(panelInfo,"Status","",575,65,110,24,gold)
        art(panelInfo,"TopRule","Divider",337,104,574,11,2)
        local locked=panel(panelInfo,"Locked",674,474,4)
        pos(locked,337,237)
        art(locked,"Lock","Worlds/TravelSeal",337,219,102,102,2)
        text(locked,"Reason","获取该角色后解锁详细信息",337,323,552,26,ice)
        local info=panel(panelInfo,"Details",674,474,4)
        pos(info,337,237)
        local job=text(info,"Profession","",314,65,74,25,gold)
        local elements={
            ["火"]={"Pyro",255,144,89},["水"]={"Hydro",85,200,255},["风"]={"Anemo",88,246,192},
            ["雷"]={"Electro",215,151,255},["草"]={"Dendro",177,235,76},
            ["冰"]={"Cryo",150,231,255},["岩"]={"Geo",255,194,62}
        }
        local symbol=art(info,"ElementIcon",nil,389,65,47,47,3)
        local affinity=text(info,"ElementName","",456,65,96,24,white)
        local keys={"max","atk","def","speed","crit","critDmg","charge","dodge"}
        local labels={"生命值","攻击力","防御力","攻速","暴击率","暴击伤害","充能","闪避率"}
        local values={}
        for j,k in ipairs(keys) do
            local x,y=52+((j-1)%2)*303,137+math.floor((j-1)/2)*44
            text(info,"Label"..j,labels[j],x+61,y,128,23,ice)
            values[k]=text(info,"Value"..j,"",x+208,y,146,26,white)
        end
        art(info,"SkillRule","Divider",337,306,574,11,2)
        local skill=text(info,"Skill","",195,342,300,29,gold)
        local cost=text(info,"Cost","",503,342,236,23,ice)
        local line1=text(info,"Summary","",337,384,602,23,white)
        local line2=text(info,"Extra","",337,418,602,23,white)
        local descriptions={
            swords={"6 秒内，我方普攻触发雨帘剑，造成 68% 攻击伤害。","每 0.8 秒至多一次，最多 6 次。自身减伤 15%。"},
            wheel={"旋火轮每秒命中一次，共 5 次。","主目标每次受 60% 攻击伤害，同排另一人受 24%。"},
            jade={"发射 6 枚宝石，每枚造成 48% 攻击伤害。","宝石优先追击当前目标，击倒后转向其他敌人。"},
            radish={"每秒治疗生命比例最低的队友，回复瑶瑶生命上限的 7%。","共 5 轮，每轮对一名敌人造成 32% 攻击伤害。"},
            meteor={"陨星对敌方全体造成 96% 攻击伤害。","命中后石化 1.1 秒，暂停行动和攻速读条。"},
            spirit={"同排主副目标受 210% / 85% 攻击伤害，每命中一人回血 7%。","生命不高于 50% 时，伤害与回复提高 40%。"},
            mask={"戴面具 7 秒，普攻伤害提高 65%，同排另一人受 35%。","强化普攻消耗自身生命上限的 2%，最低保留 1 点。"},
            thunder={"对全体敌人连续斩击 5 次，每次造成 12% 攻击伤害。","最后对主目标追加 85% 攻击伤害。"},

            dawn={"火鸟对目标造成 190% 攻击伤害，同路另一人受 100%。","火附魔持续 4 秒，普攻伤害提高 30%。"},
            breeze={"造成 125% 攻击伤害，全队回复琴攻击力的 95%。","之后每秒回复琴攻击力的 25%，持续 4 秒。"},
            vortex={"全体受击 6 轮，主目标每轮 30%，其余各 12%。","吸收火、水、冰或雷后，每轮每人追加 5% 攻击伤害。"},
            sparks={"每 0.8 秒追击生命比例最低的敌人，共 5 轮。","每轮造成 55% 攻击伤害，同排另一人受 15%。"},
            frostgun={"获得生命上限 10% 的冰甲，持续 6 秒。","冰铳对主目标造成 150% 攻击伤害，同路其他敌人受 70%。"},
            feather={"对当前目标挥出两次火焰斩击，间隔 0.2 秒。","首击造成 105% 攻击伤害，第二击造成 135%。"},
            frost={"冰棱每秒攻击一次，共 8 次，每次造成 52% 攻击伤害。","与主目标同排的其他敌人每次受 19% 攻击伤害。"},
            rain={"射出 5 轮箭雨，暴击率提高 10 个百分点。","每轮造成 43% 攻击伤害，同路其他敌人受 21%。"},
            rose={"轮流雷击敌方 6 次，每次造成 57% 攻击伤害。","命中后使目标防御降低 15%，持续 4 秒。"},
            heal={"为全体存活队友恢复相当于自身生命上限 18% 的生命。","满能立即施放，治疗包含自身，不能复活队友。"}
        }
        local function collect()
            g.rows={}
            local count=0
            local function add(s,id,hero)
                local uid=hero and artNames[id] or "U"..id
                local own=guild.members.owned[uid]==true
                local row={s=s,key=uid,id=id,hero=hero,owned=own,serial=#g.rows+1}
                if own then
                    count=count+1
                    row.stats=attributes(s,1)
                end
                g.rows[#g.rows+1]=row
            end
            for i,s in ipairs(heroes) do add(s,i,true) end
            for i,s in ipairs(soldiers) do add(s,i,false) end
            -- 图鉴使用固定展示顺序，筛选只取子集，不改变编队顺序。
            if not g.teamMode then
                g.catalog={}
                for _,tier in ipairs({"SSR","SR","R"}) do
                    for _,row in ipairs(g.rows) do
                        if row.s[3]==tier then g.catalog[#g.catalog+1]=row end
                    end
                end
            end
            tally.Title="已获取  "..count.." / "..#g.rows
        end
        local function format(row,k)
            local v=row.stats[k]
            if k=="speed" then return string.format("%.2f",v) end
            if k=="max" or k=="atk" or k=="def" then return tostring(v) end
            return percent(v)
        end
        local function stageOpacity(value)
            g.opacity=math.max(0,math.min(1,value))
            local a=g.opacity*g.opacity*(3-2*g.opacity)
            if idle.portrait then idle.portrait.Alpha,idle.mount.Alpha=a,a end
            for _,track in ipairs({idle.pose,idle.gear,idle.aura}) do
                if track.shown then track[track.index].Alpha=a end
            end
        end
        local function show(r)
            stopIdle()
            if not g.teamMode then g.reveal=r end
            local s=r.s
            name.Title,rank.Title=s[5]=="feather" and "结羽勇士·削羽人" or s[1],s[3]
            rank.TitleColor=petRarities[s[3]] or gold
            owned.Visible=g.teamMode or not r.owned
            owned.Title=r.owned and "" or "未获取"
            pos(job,g.teamMode and 314 or 354,65)
            pos(symbol,g.teamMode and 389 or 478,65)
            pos(affinity,g.teamMode and 456 or 554,65)
            owned.TitleColor=r.owned and ColorQuad.new(123,247,211,255) or ice
            info.Visible,locked.Visible=r.owned,not r.owned
            if not r.owned then
                job.Title,skill.Title,cost.Title,line1.Title,line2.Title="","","","",""
                for _,q in pairs(values) do q.Title="" end
                symbol.Icon,affinity.Title="",""
                return
            end
            job.Title=s[2]
            local e=elements[s.element]
            symbol.Icon="sandboxId://Story/Gallery/"..e[1]..".png"
            affinity.Title=s.element.."元素"
            affinity.TitleColor=ColorQuad.new(e[2],e[3],e[4],255)
            for _,k in ipairs(keys) do values[k].Title=format(r,k) end
            skill.Title=s[4]
            cost.Title="能量消耗  "..s[7]
            local lines=descriptions[s[5]]
            line1.Title=lines and lines[1] or s[9]
            line2.Title=lines and lines[2] or ""
        end
        local function reveal()
            local r=g.reveal
            if not r or r~=g.current or g.teamMode or not root.Visible then return end
            if not idle.group then beginDisplay(r) end
            if idle.owner~=r then return end
            if r.owned or r.s[3]=="SSR" then
                startIdle(r)
            else
                local b=idle.bank
                if not b.portrait then
                    b.mount=art(b.group,"Mount","Gallery/Tier"..r.s[3],240,212,258,258,1)
                    b.portrait=art(b.group,"Portrait","Gallery/"..r.key,240,212,219,219,2)
                    b.portrait.Grayed=true
                end
                idle.portrait,idle.mount=b.portrait,b.mount
            end
            idle.group.Scale=Vector2.new(1,1)
            stageOpacity(0)
            idle.group.Visible=true
            stage.Visible=true
            g.reveal=nil
        end
        -- 一条固定触摸层同时处理头像点击与整页横滑，拖动期间不换触摸目标。
        local swipe=touch(page,"Swipe",0,0,1280,600,6)
        local rail=panel(page,"Rail",1,1,5)
        for i=1,11 do
            local q=panel(rail,"Card"..i,132,154,1)
            local slot={q=q}
            slot.frame=art(q,"Frame","Gallery/Frame",66,66,108,108,1)
            slot.icon=art(q,"Face",nil,66,66,93,93,2)
            slot.lock=art(q,"Lock","Worlds/TravelSeal",94,90,42,42,3)
            slot.mark=art(q,"Star","Worlds/Wishlight",66,14,47,47,5)
            slot.label=text(q,"HeroName","",66,137,132,21,white)
            slot.grade=text(q,"Grade","",34,103,49,21,gold)
            g.slots[i]=slot
        end
        local function cycle(n) return (n-1)%#g.rows+1 end
        local function paint()
            if #g.rows==0 then return end
            local middle=round(g.offset)
            local selected=cycle(middle)
            if g.current~=g.rows[selected] then
                g.current=g.rows[selected]
                show(g.current)
                if g.teamMode then story.team.select(g.current) end
            end
            local half=math.floor(g.visible/2)
            for i,v in ipairs(g.slots) do
                local n=middle+i-half-2
                local gap=n-g.offset
                local dist=math.abs(gap)
                local r=g.rows[cycle(n)]
                local on=n==middle
                v.q.Visible=dist<half+.87 and i<=g.visible+2 and (#g.rows>g.visible or (gap>=-math.floor(#g.rows/2) and gap<math.ceil(#g.rows/2)))
                if v.q.Visible then
                    if v.row~=r then
                        v.row=r
                        v.icon.Icon="sandboxId://Story/Gallery/"..r.key..".png"
                        v.icon.Grayed=not r.owned
                        v.frame.Icon="sandboxId://Story/Gallery/Tier"..r.s[3]..".png"
                        v.frame.Grayed=false
                        v.lock.Visible=not r.owned
                        v.grade.Title=r.s[3]
                        v.grade.TitleColor=petRarities[r.s[3]] or gold
                    end
                    v.n,v.x=n,g.width/2+(gap+(#g.rows%2==0 and #g.rows<=g.visible and .5 or 0))*g.step
                    v.mark.Visible=on
                    v.label.Title=r.s[1]
                    v.label.TitleColor=on and gold or (r.owned and white or ice)
                    v.q.Alpha=math.min(1,math.max(0,(half+.87-dist)*2.15))
                    local focus=math.max(0,1-dist)
                    place(v.q,v.x,77-10*focus,.93+.18*focus)
                end
            end
        end
        local mask=touch(page,"CloseOptions",0,0,1,1,12)
        local menu=panel(page,"Options",548,360,14)
        art(menu,"Paper","Ledger",274,180,548,360,1)
        local titleFilter=text(menu,"Heading","",274,48,424,25,gold)
        local choices={}
        local function popup(key)
            g.drag=nil
            g.focus=key
            menu.Visible,mask.Visible=not not key,not not key
            if not key then return end
            local f=filters[key]
            titleFilter.Title="筛选"..f.name
            for i,v in ipairs(choices) do
                local value=f.items[i]
                local visible=value~=nil
                v.btn.Visible,v.skin.Visible,v.caption.Visible=visible,visible,visible
                if visible then
                    v.caption.Title=value
                    local y=104+64*math.floor((i-1)/2)+(8-#f.items)*16
                    local x=151+246*((i-1)%2)
                    for _,o in ipairs({v.btn,v.skin,v.caption}) do pos(o,x,y) end
                    style(v,i==f.selected)
                end
            end
        end
        feedback.bind(mask,function() popup(false) end)
        local function applyFilters(keep)
            g.dimming=false
            popup(false)
            g.rows={}
            for _,f in ipairs(filters) do
                f.control.caption.Title=f.selected==1 and f.name or f.items[f.selected]
                style(f.control,f.selected~=1)
            end
            g.pick=1
            for _,r in ipairs(g.catalog) do
                local match=true
                for _,f in ipairs(filters) do
                    if f.selected>1 and r.s[f.field]~=f.items[f.selected] then match=false break end
                end
                if match then
                    g.rows[#g.rows+1]=r
                    if r.key==keep then g.pick=#g.rows end
                end
            end
            g.offset=g.pick
            prompt.Visible=#g.rows>1
            if #g.rows==0 then
                stopIdle()
                g.current=nil
                rail.Visible,panelInfo.Visible=false,false
                empty.Visible=true
                return
            end
            empty.Visible=false
            rail.Visible,panelInfo.Visible=true,true
            paint()
        end
        for i=1,8 do
            local index=i
            local v=option(menu,"Choice"..i,"",0,0,216,56)
            choices[i]=v
            feedback.bind(v.btn,function()
                local f=filters[g.focus]
                if not menu.Visible or not f or not f.items[index] then return end
                f.selected=index
                applyFilters(g.current and g.current.key or g.lastHero)
            end)
        end
        for i,f in ipairs(filters) do
            local key=i
            feedback.bind(f.control.btn,function()
                if root.Visible and not g.teamMode and not menu.Visible then popup(key) end
            end)
        end

        local function layout(w,h)
            local tall=w/h<1.08
            local W,H=tall and 736 or 1280,tall and 1260 or 720
            local k=math.min(w/W,h/H)
            g.width,g.height,g.scale,g.w,g.h=W,H,k,w,h
            g.left,g.top=(w-W*k)/2,(h-H*k)/2
            g.drag=nil
            size(root,w,h)
            place(size(page,W,H),w/2,h/2,k)
            story.placeBack(compass,back,w,h)
            pos(head,285,45)
            pos(filterBar,tall and 368 or 921,tall and 119 or 45)
            local cx,cy=tall and 368 or 316,tall and 351 or 318
            place(stage,cx,cy,tall and .95 or 1)
            pos(empty,W/2,H/2)
            pos(prompt,cx,tall and 557 or 535)
            pos(panelInfo,tall and 368 or 922,tall and 819 or 317)
            pos(menu,tall and 368 or 958,tall and 336 or 271)
            pos(size(mask,W,H),W/2,H/2)
            if story.team then story.team.layout(tall,cx,cy) end
            local bar=tall and 154 or 84
            pos(size(swipe,W,H-bar),W/2,(H+bar)/2)
            g.visible,g.step=tall and 5 or 9,tall and 139 or 137
            g.railY=H-158
            rail.Pivot=Vector2.new(0,0)
            pos(size(rail,W,156),0,g.railY)
            -- 让星盘中心落在脚下。背景保持原始比例，超宽或竖屏仅裁切远景。
            local x,y=g.left+cx*k,g.top+(cy+(tall and 134 or 142))*k
            local z=math.max(x/414,(w-x)/1258,y/660,(h-y)/281)
            size(bg,math.ceil(z*1672)+2,math.ceil(z*941)+2)
            pos(bg,x+422*z,y-189.5*z)
        end
        local function inPage(p) return (p.x-g.left)/g.scale,(p.y-g.top)/g.scale end
        swipe.TouchBegin:Connect(function(_,button,p)
            if button~=0 or not p or not root.Visible or menu.Visible or (#g.rows<2 and not g.teamMode) then return end
            local x,y=inPage(p)
            if g.teamMode and y<g.railY-16 then return end
            g.dimming=false
            g.drag={x=x,y=y,start=g.offset,rail=y>=g.railY-16}
        end)
        local function move(_,button,p)
            local d=g.drag
            if not d or button~=0 or not p then return end
            local x,y=inPage(p)
            local dx,dy=d.x-x,d.y-y
            if not d.axis and math.max(math.abs(dx),math.abs(dy))>10 then
                d.axis=math.abs(dx)>math.abs(dy) and "x" or "y"
            end
            if d.axis=="x" then
                g.offset=d.start+dx/(d.rail and g.step or 340)
                if not g.teamMode then stageOpacity(math.min(g.opacity or 0,1-math.abs(g.offset-round(g.offset))/.48)) end
                paint()
            end
        end
        swipe.TouchMove:Connect(move)
        swipe.TouchEnd:Connect(function(node,button,p)
            local d=g.drag
            if not d or button~=0 then return end
            move(node,button,p)
            g.drag=nil
            if d.axis=="x" then
                local distance=g.offset-d.start
                g.pick=round(g.offset)
                if math.abs(distance)>=.17 and g.pick==round(d.start) then g.pick=g.pick+(distance>0 and 1 or -1) end
            elseif not d.axis and p and d.rail then
                local x,y=inPage(p)
                if y>=g.railY-16 then
                    for _,v in ipairs(g.slots) do
                        if v.q.Visible and math.abs(x-v.x)<g.step*.5 then
                            feedback.tap(v.icon,p)
                            g.pick=v.n
                            if not g.teamMode and round(g.offset)~=g.pick then g.dimming=true end
                            if g.teamMode then
                                g.current=nil
                                g.offset=g.pick
                                paint()
                            end
                            break
                        end
                    end
                end
            end
        end)
        function g.update(dt)
            local w,h=dimensions()
            if w~=g.w or h~=g.h then layout(w,h) paint() end
            if g.dimming then
                stageOpacity((g.opacity or 0)-dt/.105)
                if g.opacity>0 then return end
                g.dimming=false
            end
            if not g.drag and g.offset~=g.pick then
                g.offset=g.pick+(g.offset-g.pick)*math.exp(-18*dt)
                if math.abs(g.offset-g.pick)<.002 then g.offset=g.pick end
                paint()
            end
            if g.reveal then
                reveal()
            elseif not g.teamMode then animateIdle(dt) end
            if not g.teamMode and stage.Visible then
                local distance=math.abs(g.offset-round(g.offset))
                local limit=math.max(0,1-distance/.48)
                if not g.drag and math.abs(g.pick-g.offset)>.48 then limit=0 end
                stageOpacity(math.min(limit,(g.opacity or 0)+dt/.18))
            end
        end
        -- 两队共用一个版本化记录。0 是空位，不允许由客户端指定账号、属性或持有权。
        local function encodeSquads(t)
            local fields={"v1"}
            for _,side in ipairs({1,-1}) do
                local s=t[side]
                for j=1,4 do fields[#fields+1]=tostring(s[j] or 0) end
                fields[#fields+1]=s.pet and "1" or "0"
            end
            return table.concat(fields,",")
        end
        local function decodeSquads(data)
            if type(data)~="string" or #data>55 then return nil end
            local it=data:gmatch("[^,]+")
            if it()~="v1" then return nil end
            local t={}
            for _,side in ipairs({1,-1}) do
                local s,seen,any={},{},false
                for j=1,4 do
                    local id=tonumber(it() or "")
                    if not id or id%1~=0 or not ((id>=-16 and id<=7) or (id>=101 and id<=115)) then return nil end
                    if id~=0 then
                        if seen[id] then return nil end
                        seen[id],any=true,true
                        s[j]=id
                    else s[j]=false end
                end
                local pet=it()
                if not any or (pet~="0" and pet~="1") then return nil end
                s.pet=pet=="1"
                t[side]=s
            end
            if encodeSquads(t)==data then return t end
        end
        -- 测试阵容独立于正式队伍。阵位绘制和触摸命中共用屏幕坐标。
        local function buildPractice()
            local lab={seq=0,draft={[1]={-1,-2,-3,-4,pet=true},[-1]={1,2,5,7,pet=false}},
                cells={},pool={},list={},byId={},offset=0}
            story.practice=lab
            local board=panel(hud,"Practice",1280,720,24)
            lab.root=board
            board.Pivot=Vector2.new(0,0)
            board.Visible=false
            pos(board,0,0)
            local bg=art(board,"Arena",nil,0,0,1,1,0)
            bg.Icon="sandboxId://Battle/Arena.png"
            local arrow=art(board,"Compass","Worlds/CompassBack",54,46,66,66,31)
            local back=touch(board,"Back",54,46,82,82,32)
            local surface=touch(board,"Drag",0,0,1,1,10)
            local center=panel(board,"Confirm",190,68,12)
            local go=option(center,"Start","确定",95,34,190,68)
            style(go,true)
            go.caption.FontSize=30
            local note=text(board,"Notice","",0,0,550,23,gold,7)
            local labels={ [1]=text(board,"Left","我方",0,0,140,29,ColorQuad.new(133,255,234,255)),
                [-1]=text(board,"Right","敌方",0,0,140,29,ColorQuad.new(255,174,148,255)) }
            local function hint(s) note.Title=s end
            local function add(id,name,rank,key,body,prop)
                local url="sandboxId://Battle/"
                local r={id=id,name=name,frame="sandboxId://Story/Gallery/"..(rank=="C" and "Frame" or "Tier"..rank)..".png",
                    body=url..body.."_1.png",prop=prop and url..prop.."_1.png"}
                r.icon=key and "sandboxId://Story/Gallery/"..key..".png" or r.body
                lab.list[#lab.list+1],lab.byId[id]=r,r
            end
            for i=1,#artNames do
                local k=artNames[i]
                add(-i,heroes[i][1],heroes[i][3],k,"Idle/"..k,i<=3 and "Prop/"..k)
            end
            add(0,"派蒙","SR",nil,"Pets/PaimonIdle")
            for i=1,7 do
                local k="U"..i
                add(i,soldiers[i][1],"R",k,"Troops/"..k.."Body","Troops/"..k.."Weapon")
            end
            for i=1,15 do add(100+i,hilichurls[100+i][1],"C",nil,"Hilichurls/M"..i) end
            local function cell(key,side,i)
                local q=panel(board,key,180,180,3)
                local c={root=q,side=side,i=i,pet=i==5}
                c.shadow=art(q,"Shadow","Footfall",90,159,139,31,1)
                c.body=art(q,"Body",nil,90,90,180,180,2)
                c.weapon=art(q,"Weapon",nil,90,90,180,180,3)
                c.mark=art(q,"Focus","Worlds/Wishlight",90,149,92,92,5)
                c.plus=text(q,"Add","＋",90,90,110,52,gold)
                c.tag=text(q,"UnitName","",90,181,182,23,white)
                return c
            end
            for _,side in ipairs({1,-1}) do
                for i=1,5 do lab.cells[#lab.cells+1]=cell((side==1 and "Left" or "Right")..i,side,i) end
            end
            local ghost=cell("Held",1,1)
            ghost.root.RenderIndex=21
            ghost.root.Visible=false
            local function show(c,id)
                local r=lab.byId[id]
                c.id=id
                c.mark.Visible=false
                c.plus.Visible=not r
                c.shadow.Visible=r~=nil
                c.weapon.Visible=r~=nil and not not r.prop
                c.body.Icon=r and r.body or "sandboxId://Story/Gallery/Frame.png"
                local dir=r and c.side or 1
                local n=not r and 100 or id==0 and 153 or id>=113 and 212 or id>=101 and 192 or 180
                size(c.body,n,n)
                c.body.Scale=Vector2.new(dir,1)
                if r and r.prop then c.weapon.Icon=r.prop c.weapon.Scale=c.body.Scale end
                c.tag.Title=c.pet and (r and "派蒙 · 下阵" or "派蒙 · 上阵") or r and r.name or c.i<=2 and "前排" or "后排"
            end
            local function paintField()
                for _,c in ipairs(lab.cells) do
                    local t=lab.draft[c.side]
                    show(c,c.pet and t.pet and 0 or t[c.i])
                end
            end
            local function rail()
                local step,k=lab.step,lab.k
                local start=math.floor(lab.offset)
                for j=1,math.ceil(lab.w/step)+2 do
                    local v=lab.pool[j]
                    if not v then
                        local q=panel(board,"Pick"..j,132,150,5)
                        v={root=q,base=art(q,"Frame",nil,66,62,118,118,1),
                            face=art(q,"Face",nil,66,62,96,96,2),
                            tag=text(q,"UnitName","",66,136,134,21,white)}
                        lab.pool[j]=v
                    end
                    local index=start+j-1
                    local r=lab.list[index]
                    v.root.Visible=r~=nil
                    v.row=r
                    if r then
                        if v.id~=r.id then
                            v.id=r.id
                            v.base.Icon,v.face.Icon,v.tag.Title=r.frame,r.icon,r.name
                            local n=(r.id==0 or r.id>100) and 116 or 98
                            size(v.face,n,n)
                        end
                        v.x=lab.margin+(index-.5-lab.offset)*step
                        place(v.root,v.x,lab.railY+75*k,k)
                    end
                end
                for j=math.ceil(lab.w/step)+3,#lab.pool do lab.pool[j].root.Visible=false lab.pool[j].row=nil end
            end
            local function cancel()
                lab.drag=nil
                ghost.root.Visible=false
                for _,c in ipairs(lab.cells) do c.mark.Visible=false c.root.Alpha=1 end
            end
            local function layout(w,h)
                cancel()
                lab.w,lab.h=w,h
                local tall=h>w
                local k=math.min(h/720,w/(tall and 660 or 1080))
                local z=math.min(w/1250,(h-240*k)/465)
                lab.k,lab.z=k,z
                size(board,w,h)
                cover(bg,w,h,1832,859)
                story.placeBack(arrow,back,w,h)
                pos(size(surface,w,h),w/2,h/2)
                lab.railY=h-158*k
                lab.step,lab.margin=135*k,8*k
                lab.limit=math.max(0,#lab.list-(w-2*lab.margin)/lab.step)
                lab.offset=math.min(lab.limit,lab.offset)
                local mid=(lab.railY+72*k)/2
                local gap=math.min((lab.railY-85*k)*.26,z*(tall and 220 or 118))
                for _,side in ipairs({1,-1}) do
                    place(labels[side],w*(.5-side*.25),tall and 92*k or 45*k,k)
                end
                place(note,w/2,tall and 41*k or 45*k,math.min(k,w/1420))
                lab.cx,lab.cy=w/2,mid
                place(center,w/2,mid,math.min(w/1120,k*1.08))
                for _,c in ipairs(lab.cells) do
                    local dist=c.pet and .439 or c.i<=2 and .144 or .300
                    c.x=w*(.5-c.side*dist)
                    c.y=mid+(c.pet and 0 or c.i%2==1 and -gap or gap)-10*z
                    place(c.root,c.x,c.y,z)
                end
                rail()
            end
            local function hit(x,y,pet)
                local best,dist=nil,1.0
                for _,c in ipairs(lab.cells) do
                    if pet==nil or pet==c.pet then
                        local d=((x-c.x)/math.max(102*lab.z,lab.w*.075))^2+((y-c.y-8*lab.z)/(116*lab.z))^2
                        if d<dist then best,dist=c,d end
                    end
                end
                return best
            end
            local function drop(d,c,remove)
                local src,id=d.from,d.id
                if remove then
                    if src.pet then lab.draft[src.side].pet=false else lab.draft[src.side][src.i]=false end
                elseif not c or src==c then return end
                if not remove then
                    local t=lab.draft[c.side]
                    if c.pet then
                        if src then lab.draft[src.side].pet=t.pet end
                        t.pet=true
                    else
                        local old=t[c.i]
                        if src and src.side~=c.side then
                            for i=1,4 do
                                if t[i]==id or (old and lab.draft[src.side][i]==old) then hint("同队不能重复上阵") return end
                            end
                            lab.draft[src.side][src.i]=old
                        else
                            for i=1,4 do if t[i]==id then t[i]=old break end end
                        end
                        t[c.i]=id
                    end
                end
                lab.dirty=encodeSquads(lab.draft)~=lab.saved
                hint(lab.offline and "单机试打 · 未同步" or "")
                paintField()
                feedback.tap((c or src).root,{x=(c or src).x,y=(c or src).y})
            end
            surface.TouchBegin:Connect(function(_,button,p)
                if button~=0 or not p or not board.Visible or lab.pending then return end
                cancel()
                local d={x=p.x,y=p.y,start=lab.offset}
                if p.y>=lab.railY then
                    for _,v in ipairs(lab.pool) do
                        if v.row and math.abs(p.x-v.x)<=lab.step/2 then d.id=v.id break end
                    end
                else
                    d.from=hit(p.x,p.y)
                    if not d.from or (not d.from.id and not d.from.pet) then return end
                    d.id=d.from.id
                end
                lab.drag=d
            end)
            local function move(_,button,p)
                local d=lab.drag
                if not d or button~=0 or not p then return end
                if d.from and d.from.pet and d.id==nil then return end
                local dx,dy=p.x-d.x,p.y-d.y
                if not d.action then
                    if math.max(math.abs(dx),math.abs(dy))<math.max(5,10*lab.k) then return end
                    d.action=(d.from or (d.id and (p.y<lab.railY or -dy>math.abs(dx)*.46))) and "drag" or "scroll"
                    if d.action=="drag" then
                        if d.from then d.from.root.Alpha=.35 end
                        show(ghost,d.id)
                        ghost.root.Visible=true
                        ghost.tag.Visible,ghost.shadow.Visible=false,false
                    end
                end
                if d.action=="scroll" then
                    lab.offset=math.max(0,math.min(lab.limit,d.start-dx/lab.step))
                    rail()
                    return
                end
                place(ghost.root,p.x,p.y-20*lab.k,lab.z*1.12)
                d.target=hit(p.x,p.y,d.id==0)
                for _,c in ipairs(lab.cells) do c.mark.Visible=c==d.target end
            end
            surface.TouchMove:Connect(move)
            surface.TouchEnd:Connect(function(node,button,p)
                local d=lab.drag
                if not d or button~=0 then return end
                move(node,button,p)
                cancel()
                -- 双方的宠物位可独立点按，拖动仍按原来的换位规则处理。
                if p and not d.action and d.from and d.from.pet and hit(p.x,p.y)==d.from then
                    if d.id==0 then drop(d,nil,true) else drop({id=0},d.from,false) end
                    return
                end
                if not p or d.action~="drag" then return end
                drop(d,d.target,d.from and p.y>=lab.railY and p.y<=lab.h)
            end)
            local function close()
                cancel()
                board.Visible=false
                coast.Visible=true
            end
            feedback.bind(back,function()
                if lab.pending then lab.pending.play=false end
                close()
                entry.Visible,profile.Visible=true,true
                story.reflow()
            end,arrow)
            function lab.battle()
                if not board.Visible or lab.pending or loading or active or story.saved then return end
                local copy=decodeSquads(encodeSquads(lab.draft))
                if not copy then hint("双方各需至少一名角色") return end
                local pets={}
                for _,side in ipairs({1,-1}) do
                    if copy[side].pet then pets[side]=guild.members.pet end
                end
                combat.practice={units=copy,pets=pets}
                close()
                equip()
                requestLoad(false)
            end
            local function response(id,state,data)
                local q=lab.pending
                if not q or id~=q.id then return end
                lab.pending=nil
                go.caption.Title="确定"
                print("[Practice] "..q.action.." "..tostring(state))
                if q.action=="save" and state=="saved" and q.data==data then
                    lab.saved,lab.dirty,lab.loaded=data,false,true
                    hint("")
                    if q.play and board.Visible then lab.battle() end
                elseif q.action=="read" and state=="loaded" and decodeSquads(data) then
                    lab.draft,lab.saved,lab.dirty,lab.loaded=decodeSquads(data),data,false,true
                    hint("")
                    paintField()
                elseif q.action=="read" and state=="empty" then
                    lab.loaded,lab.dirty=true,true
                    hint("")
                    paintField()
                elseif state=="offline" and q.action=="read" then
                    lab.loaded,lab.offline=false,true
                    hint("单机试打 · 未同步")
                    paintField()
                else
                    hint(q.action=="read" and "读取失败，点确定重试" or "保存失败，点确定重试")
                    if q.action=="read" then lab.loaded=false end
                end
            end
            function lab.request(action,play)
                if lab.pending then return end
                lab.seq=lab.seq+1
                local q={id=lab.seq,action=action,play=play,age=0,data=action=="save" and encodeSquads(lab.draft) or ""}
                lab.pending=q
                hint(action=="read" and "正在读取云端阵容…" or "正在保存双方阵容…")
                go.caption.Title="同步中"
                local ok=pcall(function()
                    local event=game:GetService("MainStorage"):FindFirstChild("CoastPracticeV1")
                    if not event then error("no server") end
                    if event~=lab.event then
                        event.OnClientNotify:Connect(response)
                        lab.event=event
                    end
                    event:FireServer(q.id,action,q.data)
                end)
                if not ok then response(q.id,"offline") end
            end
            function lab.update(dt)
                if board.Visible then
                    local w,h=dimensions()
                    if lab.w~=w or lab.h~=h then layout(w,h) end
                end
                local q=lab.pending
                if not q then return end
                q.age=q.age+dt
                if q.age>=12 then response(q.id,"timeout") end
            end
            feedback.bind(go.btn,function()
                if not board.Visible or lab.pending or lab.drag then return end
                if not lab.loaded and not lab.offline then lab.request("read") return end
                if not decodeSquads(encodeSquads(lab.draft)) then hint("双方各需至少一名角色") return end
                if not lab.offline and lab.dirty then lab.request("save",true) else lab.battle() end
            end)
            function story.openPractice()
                if loading or active or combat.practice or story.saved or board.Visible or not entry.Visible or deck.boot then return end
                entry.Visible,profile.Visible,coast.Visible=false,false,false
                story.reflow()
                board.Visible=true
                layout(dimensions())
                paintField()
                if lab.pending then lab.pending.play=false return end
                lab.loaded,lab.offline=false,false
                lab.request("read")
            end
        end
        buildPractice()
        local function openPage(teamMode)
            if deck.boot or not profile.Visible or not entry.Visible or root.Visible then return end
            popup(false)
            g.teamMode=teamMode
            g.current=nil
            g.reveal=nil
            story.team.mode(teamMode)
            link.Visible,profile.Visible,entry.Visible,coast.Visible=false,false,false,false
            story.reflow()
            root.Visible=true
            collect()
            if teamMode then
                story.team.prepare()
                layout(dimensions())
                paint()
            else
                layout(dimensions())
                for _,f in ipairs(filters) do f.selected=1 end
                applyFilters(g.lastHero)
                reveal()
            end
        end
        -- 持有权限由服务器据连接身份决定。启动时请求，远端节点尚未同步时稍后再试。
        do
            local channel,wait,confirmed=nil,0,false
            local function receive(id,state,grant)
                if confirmed or id~=0 or state~="roster" or type(grant)~="boolean" then return end
                confirmed=true
                if not grant then return end
                for _,key in ipairs(artNames) do guild.members.owned[key]=true end
                for i=1,#soldiers do guild.members.owned["U"..i]=true end
                print("[Roster] full "..(#heroes+#soldiers))
                if not root.Visible then return end
                local keep=g.current and g.current.key or g.lastHero
                g.drag,g.current=nil,nil
                collect()
                if g.teamMode then
                    story.team.prepare()
                    layout(dimensions())
                    paint()
                else
                    applyFilters(keep)
                end
            end
            function story.syncRoster(dt)
                if confirmed then return end
                wait=wait-dt
                if wait>0 then return end
                wait=channel and 6 or 1
                pcall(function()
                    local event=game:GetService("MainStorage"):FindFirstChild("CoastPracticeV1")
                    if not event then return end
                    if event~=channel then
                        event.OnClientNotify:Connect(receive)
                        channel=event
                    end
                    event:FireServer(0,"roster")
                end)
            end
        end

        feedback.bind(enter,function() openPage(false) end)
        -- 队伍页与图鉴共用成员信息和可滑动头像栏。出战名单使用明确编号，false 表示空位。
        do
            local team={cells={},names={"前排上路","前排下路","后排上路","后排下路","宠物"}}
            story.team=team
            local button=panel(hud,"TeamEntry",330,116,7)
            team.link=button
            button.Visible=false
            art(button,"Skin","Gallery/Team",165,58,330,110,1)
            local caption=text(button,"Caption","我的队伍",220,61,148,31,white)
            caption.OutlineEnable,caption.ShadowEnable=true,true
            feedback.bind(touch(button,"Open",165,58,330,110,6),function() openPage(true) end,button)

            local board=panel(page,"Formation",560,447,10)
            local actions=panel(page,"Actions",680,68,10)
            local toggle=option(actions,"Deploy","下阵",553,34,206,58)
            local change=option(actions,"Move","换位",337,34,192,58)
            local message=text(actions,"Hint","",118,34,223,22,ice)
            local petInfo=panel(panelInfo,"Companion",674,474,5)
            pos(petInfo,337,237)
            local petName=text(petInfo,"Skill","",337,164,564,34,gold)
            local petKind=text(petInfo,"Kind","",337,229,550,25,ice)
            local petEffect=text(petInfo,"Effect","",337,321,580,26,white)
            local function slotOf(code)
                for i=1,4 do if team.ids[i]==code then return i end end
            end
            local function apply()
                for i=1,4 do lineup[i]=team.ids[i] end
                equip()
            end
            local function redraw(hint)
                local total=0
                for i,c in ipairs(team.cells) do
                    local pet=i==5
                    local row=team.lookup[team.ids[i]]
                    local filled=row~=nil or pet and petLineup[1]~=nil
                    local picked=pet and team.pet or not pet and row==team.selected and not team.pet
                    if row then total=total+1 end
                    c.base.Icon="sandboxId://Story/Gallery/"..(row and "Tier"..row.s[3] or pet and "Tier"..guild.members.pet.rarity or "Frame")..".png"
                    c.icon.Visible=row~=nil or pet
                    if row then c.icon.Icon="sandboxId://Story/Gallery/"..row.key..".png" end
                    c.icon.Grayed=not filled
                    c.base.Grayed=not filled
                    c.star.Visible=picked or (team.target and not pet)
                    c.star.Alpha=picked and 1 or .6
                    c.plus.Visible=not pet and not filled
                    c.tag.Title=pet and (filled and "派蒙 · 已上阵" or "派蒙 · 未上阵") or team.names[i]
                    c.tag.TitleColor=picked and gold or white
                    place(c.root,c.x,c.y,picked and 1.07 or 1)
                end
                tally.Title="角色 "..total.."/4   宠物 "..(petLineup[1] and 1 or 0).."/1"
                team.total=total
                local slot=slotOf(team.selected.code)
                local deployed=(team.pet and petLineup[1]~=nil) or (not team.pet and slot~=nil)
                owned.Title=deployed and "已上阵" or "未上阵"
                owned.TitleColor=deployed and ColorQuad.new(123,247,211,255) or ice
                toggle.caption.Title=deployed and "下阵" or "上阵"
                change.caption.Title=team.target and "取消" or (slot and "换位" or "替换")
                change.skin.Visible,change.btn.Visible,change.caption.Visible=not team.pet,not team.pet,not team.pet
                message.Title=hint or (team.pet and "宠物位" or slot and team.names[slot] or "候补成员")
                prompt.Title=team.target and "点击目标位置，交换或替换成员" or "点按阵位或滑动下方头像查看成员"
            end
            function team.select(row)
                team.pet,team.target=false,false
                team.selected=row
                info.Visible,petInfo.Visible=true,false
                redraw()
            end
            local function inspectPet()
                local pet=guild.members.pet
                local skillPet=petSkills[pet.skill]
                team.pet,team.target=true,false
                info.Visible,petInfo.Visible=false,true
                rank.Title,rank.TitleColor=pet.rarity,petRarities[pet.rarity] or gold
                name.Title=pet.name.."  Lv."..pet.level
                petName.Title=skillPet.name
                petKind.Title=skillPet.kind=="passive" and "被动技能" or ("主动技能   冷却 "..skillPet.cd.." 秒")
                petEffect.Title=pet.skill=="resonance" and ("全队充能提升 "..percent(.05+.05*(pet.level-1)/(pet.level+49))) or "治疗生命比例最低的队友"
                redraw()
            end
            local function choose(i)
                if i==5 then inspectPet() return end
                local row=team.lookup[team.ids[i]]
                if team.target or (not row and not team.pet) then
                    local code=team.selected.code
                    local from=slotOf(code)
                    if from then team.ids[from]=team.ids[i] end
                    team.ids[i]=code
                    team.target=false
                    apply()
                    redraw()
                elseif row then
                    g.current=nil
                    g.pick,g.offset=row.at,row.at
                    paint()
                else
                    redraw("请先选角色")
                end
            end
            for i,p in ipairs({{452,108},{452,310},{270,108},{270,310},{90,211}}) do
                local index=i
                local q=panel(board,"Slot"..i,160,196,3)
                local c={root=q,x=p[1],y=p[2]}
                c.base=art(q,"Frame","Gallery/Frame",80,81,148,148,1)
                c.icon=art(q,"Face",nil,80,81,124,124,2)
                if i==5 then
                    c.icon.Icon="sandboxId://Battle/Pets/PaimonIdle_1.png"
                    size(c.icon,155,155)
                end
                c.star=art(q,"Star","Worlds/Wishlight",80,11,55,55,4)
                c.tag=text(q,"SlotTitle","",80,176,168,22,white)
                c.plus=text(q,"Add","＋",80,81,110,50,white)
                feedback.bind(touch(q,"Pick",80,96,158,188,8),function() choose(index) end,q)
                team.cells[i]=c
            end
            feedback.bind(change.btn,function()
                if team.pet then return end
                team.target=not team.target
                redraw(team.target and "选择目标阵位" or nil)
            end)
            feedback.bind(toggle.btn,function()
                if team.pet then
                    if petLineup[1] then petLineup[1]=nil else petLineup[1]=guild.members.pet end
                    redraw()
                    return
                end
                local from=slotOf(team.selected.code)
                team.target=false
                if from then
                    if team.total==1 then redraw("至少保留一名角色") return end
                    team.ids[from]=false
                else
                    team.target=true
                    redraw("选择目标阵位")
                    return
                end
                apply()
                redraw()
            end)
            function team.prepare()
                team.ids,team.lookup={},{}
                local rows={}
                for _,r in ipairs(g.rows) do
                    if r.owned then
                        r.code=r.hero and -r.id or r.id
                        r.stats=attributes(r.s,guild.members.combatLevel)
                        rows[#rows+1]=r
                        r.at=#rows
                        team.lookup[r.code]=r
                    end
                end
                local first
                for i=1,4 do
                    local id=lineup[i]
                    if id==0 then id=-i end
                    team.ids[i]=id
                    first=first or team.lookup[id]
                end
                g.rows,g.current=rows,nil
                g.pick=(first or rows[1]).at
                g.offset=g.pick
            end
            function team.mode(on)
                team.pet,team.target=false,false
                button.Visible=false
                board.Visible,actions.Visible=on,on
                stage.Visible,filterBar.Visible=not on,not on
                rail.Visible,panelInfo.Visible,prompt.Visible,empty.Visible=true,true,true,false
                heading.Title=on and "我的队伍" or "角色图鉴"
                petInfo.Visible=false
                prompt.Title="左右滑动切换角色"
            end
            function team.layout(tall,x,y)
                place(board,x,tall and 356 or y-10,tall and .89 or 1)
                pos(actions,tall and 368 or 921,tall and 119 or 45)
                if g.teamMode then
                    pos(size(swipe,g.width,168),g.width/2,g.height-84)
                    g.visible=tall and 5 or 9
                    if #g.rows>0 and #g.rows<g.visible and #g.rows%2==1 then g.visible=math.max(5,#g.rows) end
                end
            end
            team.mode(false)
        end
        feedback.bind(back,function()
            if not root.Visible then return end
            popup(false)
            if g.teamMode then g.current=nil else g.lastHero=g.current and g.current.key end
            g.drag,g.dimming=nil,false
            stopIdle()
            root.Visible=false
            link.Visible,profile.Visible,entry.Visible,coast.Visible=true,true,true,true
            story.reflow()
        end)
    end
    buildGallery()
    screen.mode=nil
    -- A single entry gate for home and story. Battle frames have their own, roster-specific loader.
    local function startBoot()
        local root=deck.make(hud,"UIPanel","MainLoad",600)
        root.ClickPass=false
        root.IsTouchEventBlocked=true
        local job={root=root,items={},elapsed=0,shown=0,done=0}
        deck.boot=job
        local bg=deck.picture(root,"Dawn","FirstLight",2)
        local track=deck.picture(root,"Rail",nil,3)
        track.Icon="sandboxId://Story/Voyage.png"
        local bar=deck.picture(root,"Gold","JourneyFill",4)
        local tip=deck.caption(root,"Tip",5,27,white)
        local status=deck.caption(root,"Progress",5,26,gold)
        local retry=deck.zone(root,"Retry",6)
        tip.Title="左右滑动选择世界，点击中央卡片进入"
        tip.OutlineSize,status.OutlineSize=3,3
        retry.Visible=false
        feedback.targets[retry]={status}
        job.retry=retry
        for i,r in ipairs(uiAssets) do
            job.items[i]={path=r[1],w=r[2],h=r[3],attempt=0}
        end
        local function fetch(item,index)
            item.attempt=item.attempt+1
            local attempt=item.attempt
            item.sent=job.elapsed
            if not item.probe then
                item.probe=deck.picture(root,"Warm"..index,nil,1)
                local native=item.path:find("Story/Worlds/",1,true) and item.w<=256
                item.probe.Size=native and Vector2.new(item.w,item.h) or Vector2.new(2,2)
                pos(item.probe,1,1)
            end
            if attempt>1 then item.probe.Icon="" end
            item.probe.Icon=item.path
            if matched(checkStatus(item.path),"Success",1) then
                item.success=true
                return
            end
            if content then
                pcall(function()
                    local asset=SandboxNode.new("AssetObject")
                    item.asset=asset
                    asset.AssetId=item.path
                    asset.AssetResType=Enum.AssetResType.Texture
                    content:PreloadAsync(function(_,state)
                        if deck.boot~=job or item.done or attempt~=item.attempt then return end
                        item.success=matched(state,"Success",1)
                        item.failed=matched(state,"Failed",2) or matched(state,"TimeOut",4)
                    end,asset)
                end)
            end
        end
        feedback.bind(retry,function()
            if not job.failed then return end
            for _,item in ipairs(job.items) do
                if not item.done then
                    item.attempt=item.attempt+1
                    item.sent,item.failed,item.success=nil,nil,nil
                    item.limit=item.attempt+2
                end
            end
            retry.Visible=false
            job.failed=false
        end)
        local function layout()
            story.reflow()
            local w,h=screen.w,screen.h
            if job.w~=w or job.h~=h then
                job.w,job.h=w,h
                root.Size=Vector2.new(w,h)
                pos(root,w/2,h/2)
                retry.Size=root.Size
                pos(retry,w/2,h/2)
                cover(bg,w,h,1836,856)
                local s=math.min(w/640,h/640)
                local bw=math.min(w*.86,1280*s)
                local y=h-88*s
                track.Size=Vector2.new(bw,bw*.056)
                pos(track,w/2,y)
                tip.Size=Vector2.new(w*.92/s,46)
                status.Size=tip.Size
                place(tip,w/2,y-53*s,s)
                place(status,w/2,y+45*s,s)
                job.bw,job.y=bw,y
            end
            local length=job.bw*.79
            local filled=math.floor(length*job.shown+.5)
            bar.Visible=filled>0
            bar.Size=Vector2.new(math.max(1,filled),math.max(2,job.bw*.013))
            pos(bar,job.w/2-length/2+filled/2,job.y)
            local pct=math.floor(100*job.shown)
            status.Title=job.failed and "界面资源加载失败，点击重试" or ("正在加载界面   "..pct.."%")
        end
        function story.bootStep(dt)
            if job.failed then layout() return end
            job.elapsed=job.elapsed+math.min(dt,.1)
            local pending,started=0,0
            for i,item in ipairs(job.items) do
                if not item.done then
                    if item.sent then
                        local age=job.elapsed-item.sent
                        if item.success or sized(item.probe,item) or matched(checkStatus(item.path),"Success",1) then
                            item.done=true
                            item.probe.Visible=false
                            if item.path:find("sandboxId://Battle/",1,true)==1 then
                                story.gallery.idle.first[item.path]=item.probe
                            end
                            item.asset=nil
                            job.done=job.done+1
                        elseif age>=6 or (item.failed and age>1) then
                            if item.attempt>=(item.limit or 2) then
                                job.failed=true
                                retry.Visible=true
                                print("[MainLoad] failed "..item.path)
                                break
                            end
                            item.sent,item.failed=nil,nil
                        end
                    end
                    if not item.done then
                        if not item.sent and pending<10 and started<6 then
                            fetch(item,i)
                            started=started+1
                        end
                        if item.sent then pending=pending+1 end
                    end
                end
            end
            job.shown=math.min(job.done/#job.items,job.shown+math.min(dt,.1)/1.55)
            layout()
            if job.shown>=1 then
                job.finish=job.finish or job.elapsed+.18
                if job.elapsed>=job.finish then
                    root.Visible=false
                    deck.boot=nil
                    story.bootStep=nil
                    profile.Visible,entry.Visible,coast.Visible=true,true,true
                    story.reflow()
                    print("[MainLoad] ready "..job.done.."/"..#job.items)
                end
            end
        end
        profile.Visible,entry.Visible,exit.Visible,coast.Visible=false,false,false,false
        layout()
        print("[MainLoad] start "..#job.items)
    end
    startBoot()
    feedback.bind(child(profile,"Story"),function() story.worlds(0) end)
    local function initNavigation()
        local function returnToWorld()
            story.fade,story.drag=nil,nil
            for i,world in ipairs(worlds) do
                if world.map==story.world then story.worlds(i-1) return end
            end
        end
        local icon=deck.picture(hud,"ReturnArrow","CompassBack",551)
        local go=deck.zone(hud,"ReturnTarget",552)
        story.back=go
        feedback.targets[go]={icon}
        icon.Visible,go.Visible=false,false
        function story.syncBack()
            local visible=story.view.Visible or duel.Visible and
                ((loading and loading.failed==true) or (not loading and (showcase or result.Visible)))
            if visible~=go.Visible then icon.Visible,go.Visible=visible,visible end
            if not visible then return end
            local w,h=dimensions()
            if screen.bw~=w or screen.bh~=h then
                screen.bw,screen.bh=w,h
                story.placeBack(icon,go,w,h)
            end
        end
        feedback.bind(go,function()
            if not go.Visible then return end
            if loading then
                if loading.failed then endLoad() home() end
            elseif story.view.Visible then returnToWorld()
            elseif duel.Visible then
                home()
            end
            story.syncBack()
        end)
    end
    initNavigation()
    function story.enter(index,number)
        if loading or active then return end
        local map=story.maps[index]
        local stage=map and map.stages[number]
        if not stage or not story.canEnter(map,number) then return end
        -- 连续进入下一关时仍保留故事模式外的测试阵容、等级。
        if not story.saved then story.saved={level=level,enemies=enemyLineup} end
        story.saved.map,story.saved.stage=index,number
        story.map,story.stage=index,number
        level=guild.members.combatLevel
        enemyLineup=stage.alternate and (stage.wins or 0)%2==1 and stage.alternate or stage.enemies
        equip()
        requestLoad(false)
    end
end
feedback.bind(child(entry,"Show"),function() requestLoad(true) end)
feedback.bind(child(entry,"Fight"),function() story.openPractice() end)
feedback.bind(child(result,"Retry"),function()
    if result.Visible and not story.receipt then requestLoad(false) end
end)
feedback.bind(speed,function()
    if not active then return end
    rate=3-rate
    label(speed).Title=rate.." 倍速"
    print("[Battle] speed "..rate)
end)
game:GetService("RunService").RenderStepped:Connect(function(dt)
    feedback.update(dt)
    story.syncRoster(dt)
    story.practice.update(dt)
    if story.deck.boot then story.bootStep(dt) return end
    story.syncBack()
    if story.gallery.root.Visible then story.gallery.update(dt) return end
    if story.deck.root and story.deck.root.Visible then story.slide(dt) return end
    if story.view.Visible then story.advance(dt) story.layout() return end
    story.reflow()
    if loading then
        loadStep(dt)
        return
    end
    if not active then return end
    combat.sound.update(dt)
    local delta=math.min(dt,0.25)*(combat.castRate or rate)
    if combat.opening then
        delta=combat.advanceSupport(delta)
        if not delta then return end
    end
    if not combat.queue then combat.advanceCut(delta) end
    remainder=remainder+delta
    while active do
        if combat.queue then
            local slice=math.min(combat.castDuration-combat.elapsed,remainder)
            combat.elapsed=combat.elapsed+slice
            remainder=math.max(0,remainder-slice)
            if combat.elapsed<combat.castDuration-1e-8 then
                combat.showFrame()
                return
            end
            combat.closeCast()
            if not combat.queue then combat.advanceCut(remainder) end
        elseif remainder>=.05-1e-8 then
            remainder=math.max(0,remainder-.05)
            if showcase then tick=(tick+1)%480
            else
                step()
                if not active then return end
                combat.openCasts()
            end
        else break end
    end
    local moved=false
    for _,a in ipairs(party) do
        if a.hp>0 then
            local m=a.motion
            if not showcase and m and (m.dash or m.contactCast) and tick>=a.stoneUntil and tick>=a.shake then
                a.drawX,a.drawY=combat.stride(a,m,tick-m.start+remainder*20)
                pos(a.body,a.drawX,a.drawY)
                pos(a.shadow,a.drawX,a.drawY+65)
                moved=true
            end
            layers(a,a.drawX,a.drawY)
        end
    end
    if moved then placeMeters() end
    renderCombat()
end)
print("[Battle] ready support-v50")
