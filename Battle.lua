-- 迷你原 4v4 本地自动对战。逻辑以 0.05 秒为一步，不使用墙钟计时。
local hud = gui:WaitForChild("CoastHUD")
local function child(obj, name) return obj:WaitForChild(name) end
local entry = child(hud,"Entry")
local duel = child(hud,"Duel")
local field = child(duel,"Field")
local result = child(duel,"Result")
local shade = child(duel,"Shade")
local clock = child(duel,"Clock")
local clockPlate = child(duel,"ClockPlate")
local speed = child(duel,"Speed")
local function label(btn) return child(btn,"Caption") end
local sheet=child(duel,"Sheet")
local levels={1,100,10000,100000}
local level,selected=1,1
local K=1.0
-- 职业决定八项基准。攻速按每秒次数的百分之一填写，后四项按百分数填写。
local classStats={
    ["护卫"]={max=1600,atk=68, def=108,speed=62, crit=4, critDmg=150,charge=120,dodge=2},
    ["战士"]={max=1280,atk=94, def=70, speed=80,crit=10,critDmg=160,charge=100,dodge=4},
    ["射手"]={max=960, atk=90, def=43, speed=96,crit=18,critDmg=165,charge=105, dodge=10},
    ["法师"]={max=800, atk=133,def=32, speed=58, crit=12,critDmg=175,charge=89,dodge=4},
    ["辅助"]={max=980, atk=82, def=53, speed=69, crit=5, critDmg=150,charge=139,dodge=6}
}
local rarityPercent={R=100,SR=106}
-- 同职业内用取舍区分专精，未列出的属性沿用职业基准。
local specialties={
    ["标准"]={},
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
    {"凯亚","战士","SR","凛冽轮舞","frost","防御型",80},
    {"安柏","射手","SR","箭雨","rain","标准",80},
    {"丽莎","法师","SR","蔷薇的雷光","rose","标准",100},
    {"芭芭拉","辅助","SR","闪耀奇迹♪","heal","标准",90}
}
local soldiers = {
    {"西风骑士","护卫","R","骑士守护","guard","标准",80,"蒙德","125% 攻击，嘲讽 2.5 秒，自身减伤 35%"},
    {"千岩军","战士","R","千岩列阵","formation","重装枪兵",75,"璃月","285% 攻击，自身防御提升 50%，持续 4 秒"},
    {"幕府足轻","战士","R","三连刺","triple","速攻枪兵",75,"稻妻","65%、72%、93% 三连刺"},
    {"巡林员","射手","R","林间狙击","snipe","游猎",80,"须弥","锁定残血，275% 攻击，无视闪避"},
    {"女警卫","射手","R","精准铳击","pierce","重铳",95,"枫丹","315% 攻击，忽略 25% 防御"},
    {"削羽人","战士","R","赤羽连斩","feather","轻刃",75,"纳塔","近身挥动锯齿剑，连续造成 105%、135% 攻击伤害。"},
    {"冰铳重卫士","护卫","R","霜甲压制","frostgun","冰铳重装",85,"至冬","获得生命上限 10% 的冰甲，持续 6 秒。"}
}
-- 元素跟随角色的战斗设定，特效资源名与元素独立。
do
    local byKind={frost="冰",rain="火",rose="雷",heal="水",guard="风",formation="岩",
        triple="雷",snipe="草",pierce="水",feather="火",frostgun="冰"}
    for _,group in ipairs({heroes,soldiers}) do
        for _,s in ipairs(group) do s.element=assert(byKind[s[5]],"Missing element: "..s[1]) end
    end
end
-- 按前上、前下、后上、后下配置，0 为该位置的初始 SR，-1..-4 指定 SR，1..7 指定士兵。
local roster={}
local lineup={0,0,0,0}
local enemyLineup={1,2,5,7}
-- 宠物稀有度独立于角色数值。1 为我方，-1 为敌方。
local petRarities={R=ColorQuad.new(127,206,255,255),SR=ColorQuad.new(224,174,255,255)}
local petLineup={[1]={name="派蒙",rarity="SR",level=1,skill="resonance"},[-1]=nil}
local party={}
local function round(x) return math.floor(x+0.5) end
local function attributes(s,lv)
    local base=assert(classStats[s[2]],"Invalid class: "..s[1])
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
local function showLevel(lv)
    selected=lv
    child(sheet,"Heading").Title="角色属性    Lv."..lv
    for i,s in ipairs(roster) do
        local a=attributes(s,lv)
        -- 充能不受英雄等级影响，预览沿用本局已结算的宠物加成。
        a.charge=party[i].charge or a.charge
        local values={a.max,a.atk,a.def,a.speed,percent(a.crit),percent(a.critDmg),percent(a.charge),percent(a.dodge)}
        for j,value in ipairs(values) do
            child(sheet,"V"..i.."_"..j).Title=party[i].empty and "—" or tostring(value)
        end
    end
end
-- 人物和道具共用握持关键帧。独立特效仅从这里取挂点，不取动画帧。
local anchors={
    {{69,-38},{67,-41},{64,-45},{61,-49},{58,-52},{56,-55},{53,-57},{50,-59},{48,-61},{47,-62},{46,-62},{46,-63},{46,-62},{47,-62},{48,-61},{49,-59},{51,-58},{53,-56},{55,-54},{57,-51},{59,-49},{61,-47},{62,-45},{64,-43},{65,-41},{66,-39},{67,-38},{68,-37},{69,-36},{70,-34},{70,-33},{71,-32},{72,-31},{72,-29},{74,-28},{74,-27},{75,-26},{75,-25},{76,-24},{76,-23},{76,-23},{76,-23},{76,-24},{75,-25},{75,-26},{74,-29},{72,-31},{71,-35}},
    {{56,8},{56,8},{56,7},{56,7},{56,6},{56,6},{56,5},{56,5},{56,4},{56,3},{56,3},{56,3},{56,2},{56,2},{56,2},{56,1},{56,1},{56,1},{56,1},{56,1},{56,1},{56,2},{56,2},{56,2},{56,2},{56,2},{56,3},{56,3},{56,3},{56,4},{56,4},{56,4},{56,5},{56,5},{56,6},{56,6},{56,7},{56,7},{56,8},{56,8},{56,8},{56,9},{56,9},{56,9},{56,9},{56,9},{56,9},{56,9}},
    {{39,-44},{39,-46},{39,-47},{39,-49},{38,-51},{38,-52},{38,-54},{38,-55},{38,-56},{38,-57},{38,-57},{38,-58},{39,-58},{39,-58},{40,-57},{40,-57},{41,-56},{41,-55},{41,-55},{41,-54},{41,-52},{41,-52},{41,-51},{41,-50},{40,-49},{40,-49},{39,-48},{39,-47},{38,-46},{38,-46},{38,-45},{37,-44},{37,-43},{37,-42},{37,-41},{37,-40},{37,-40},{37,-39},{38,-38},{38,-38},{38,-37},{38,-37},{38,-38},{39,-38},{39,-39},{39,-39},{39,-41},{39,-42}},
    {{46,-33},{46,-34},{47,-34},{47,-35},{47,-35},{48,-35},{48,-36},{48,-36},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{48,-37},{47,-37},{47,-37},{47,-36},{46,-36},{46,-36},{45,-36},{45,-36},{45,-36},{44,-35},{44,-35},{44,-35},{43,-35},{43,-35},{43,-35},{43,-35},{42,-34},{42,-34},{42,-34},{42,-34},{42,-33},{42,-33},{43,-33},{43,-33},{43,-32},{43,-32},{43,-32},{44,-31},{44,-31},{45,-32},{45,-32},{45,-33},{46,-33}}
}
local showcase=false
local effectsEnabled=true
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
local heroTips={[2]={116,5},[3]={92,-86},[4]={103,-57}}
local artNames={"Kaeya","Amber","Lisa","Barbara"}
local heroKinds={"Frost","Flame","Volt","Tide"}
local troopKinds={[4]="Leaf",[5]="Bullet",[7]="Frost"}
local function element(a,kind)
    if kind=="heal" then return "Mend" end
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
    if code==-i then return originals[i] end
    local key=i.."_"..(code>0 and "R" or "H")..math.abs(code)
    if variants[key] then return variants[key] end
    local v={}
    if code>0 then
        -- 旧工程的我方预留节点仅分配给一个站位，镜像和重复单位使用自己的容器。
        local reserve=child(field,"Recruit"..code)
        if i<=4 and not variants[reserve] then
            v.body=reserve
            variants[reserve]=true
            reserve.Icon=""
        else v.body=holder("Unit"..key,168,11) end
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
        shots[token]=combatTrack(field,token.."Flight",key.."Shot",8,104,52,43)
    end
    return shots[token]
end
local function newBurst(key)
    local pool=bursts[key] or {}
    bursts[key]=pool
    local copy=#pool+1
    local track= combatTrack(field,key.."Splash"..copy.."_",key.."Hit",10,108,108,45)
    if copy>1 then
        for _,image in ipairs(track) do image.Icon=deferred[image] deferred[image]=nil end
    end
    pool[copy]=track
    return track
end
-- 大招特效单独挂在战场层，直接复用该角色已经预载的帧。每条轨迹仅占一个节点。
local combat={pending={},events={},sprites={},skip=child(duel,"Skip"),skipping=false}
-- 本地 2D 战斗音效。节点仅由客户端创建，不修改系统或 SoundService 的总音量。
do
    local sound={bank={},playing={},locked=false,paused=false}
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
        stop(sound.voice)
        sound.playing,sound.voice={},nil
        sound.locked,sound.paused=false,false
    end
    local function freeze(slot,on)
        if not slot or slot.held==on then return end
        local ok=pcall(function()
            if on then slot.node:PauseSound() else slot.node:PlaySound() end
        end)
        if ok then slot.held=on end
    end
    function sound.pause(on)
        sound.paused=on
        for _,slot in ipairs(sound.playing) do freeze(slot,on or sound.locked) end
        freeze(sound.voice,on)
    end
    function sound.update(dt)
        if sound.paused or sound.locked then return end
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
        if combat.skipping or sound.locked or sound.paused or not a.sounds then return end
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
        sound.pause(sound.paused)
        if not a or not a.sounds then return end
        local v=a.sounds[rate==2 and "Fast" or "Burst"]
        if play(v,.72) then
            sound.voice=v
            freeze(v,sound.paused)
        end
    end
    local durations={Attack=.335,Hit=.27,Burst=.8,Fast=.4}
    function sound.plan(job,content,ready)
        local keep={}
        for _,a in ipairs(party) do
            a.sounds=nil
            if not a.empty and not job.showOnly then
                local key=a.recruit and "U"..a.troopId or artNames[a.art]
                if not keep[key] then
                    keep[key]=sound.bank[key] or {}
                    for _,part in ipairs({"Attack","Hit","Burst","Fast"}) do
                        local path="sandboxId://Battle/Audio/"..key.."_"..part..".ogg"
                        local slot=keep[key][part]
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
                                keep[key][part]=slot
                            else warnOnce(key) end
                        end
                        if slot then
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
                a.sounds=keep[key]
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
local function clearCombat()
    combat.sound.reset()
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
        local code=(i<=4 and lineup or enemyLineup)[a.slot]
        a.empty=code==false
        if a.empty then code=0 end
        if code==0 then code=-a.slot end
        local s=assert((code>0 and soldiers or heroes)[math.abs(code)],"Invalid lineup slot "..i)
        local v=visual(i,code)
        roster[i]=s
        a.name,a.role,a.skill,a.kind,a.cost=s[1],s[2],s[4],s[5],s[7]
        a.element=s.element
        a.melee=(s[2]=="护卫" or s[2]=="战士") and a.kind~="frostgun"
        a.recruit=code>0
        a.troopId=a.recruit and code or nil
        a.art=not a.recruit and -code or nil
        a.facing=a.side
        a.idleStart=nil
        a.body,a.basic,a.ult=v.body,v.basic,nil
        a.pose,a.prop,a.aura,a.fx=v.pose,v.prop,v.aura,v.fx
        a.body.Scale=Vector2.new(a.facing,1)
        if a.aura then a.aura.Scale=Vector2.new(a.facing,1) end
        local rank=child(sheet,"Rank"..(i-1))
        rank.Title=s[3] or "—"
        rank.TitleColor=s[3]=="SR" and ColorQuad.new(224,174,255,255) or ColorQuad.new(127,206,255,255)
        if i<=4 then
            local card=child(field,"Card"..(i-1))
            child(card,"Text").Visible=not a.recruit
            child(card,"Text").Title=(s[3] or "").."   "..a.name
            child(card,"Reserve").Visible=a.recruit
            child(card,"Reserve").Title=s[3].."   "..a.name
            child(sheet,"Reserve"..(i-1)).Title=s[3]
            rank.Visible=not a.recruit
            child(sheet,"Reserve"..(i-1)).Visible=a.recruit
        end
        child(sheet,"Unit"..(i-1)).Title=a.name.." · "..a.role
        child(sheet,"Unit"..(i-1)).FontSize=a.recruit and 16 or 19
        if a.empty then
            rank.Visible=false
            child(sheet,"Unit"..(i-1)).Title="空位"
            a.kind,a.name="empty","空位"
        end
    end
end
equip()
local active,paused,rate,tick,remainder=false,false,1,0,0
local loadUI,loading
local function pos(obj,x,y)
    obj.Position=Vector2.new(math.floor(x+0.5),math.floor(y+0.5))
end
-- 24 帧动作独立于 20 Hz 战斗，使用不足一个逻辑步的时间补齐渲染帧。
local function poseFrame(id,seconds)
    return 1+(math.floor(seconds*24+0.000001)+(id-1)*10)%48
end
-- 对齐 21 帧的出手与伤害判定。只切换贴图，不改战斗步长或攻击间隔。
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
        local pet=petLineup[side]
        local show=not showOnly and pet and pet.name=="派蒙"
        if show and not petViews[side] then
            petViews[side]={root=anchor,
                pose=combatTrack(anchor,"Idle","PaimonIdle",48,152,152,1,"Pets",76),
                fx=combatTrack(anchor,"Stars","PaimonFX",24,152,152,2,"Pets",76)}
        end
        if petViews[side] then petViews[side].enabled=show end
    end
end
local function renderPets(seconds,warm)
    for _,v in pairs(petViews) do
        if v.enabled then
            v.root.Visible=true
            selectLayer(v.pose,poseFrame(1,seconds),true)
            selectLayer(v.fx,1+math.floor(seconds*12+0.000001)%24,warm or effectsEnabled)
        end
    end
end
local function emitHit(key,b,side)
    if combat.skipping or not key or not effectsEnabled then return end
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
    if not effectsEnabled then return end
    local m=a.motion
    if a.hp<=0 or not m or a.melee or m.kind=="rain" or m.kind=="rose" or m.kind=="heal" then return end
    local elapsed=now-m.start
    local release=math.max(1,math.floor(m.half*3/7))
    if elapsed<release or elapsed>=m.half then return end
    local key=element(a,m.kind)
    if not key then return end
    local t=getShot(key,a)
    local b=m.victim
    local p
    if a.recruit then p=releaseTips[a.troopId] else p=heroTips[a.art] end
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
    local f=1+math.min(7,math.floor(8*u))
    local theta
    if math.abs(dx)<0.001 then theta=vy>=0 and 90 or -90
    else theta=math.atan(vy/dx)*180/math.pi+(dx<0 and 180 or 0) end
    t[f].RenderIndex=(u<.5 and a or b).body.RenderIndex+3
    t[f].Rotation=theta
    -- 192×96 图里的弹头位于 (144,48)，显示时距中心 26 像素。
    local scale=m.kind=="basic" and 1 or 1.6
    t[f].Scale=Vector2.new(scale,scale)
    pos(t[f],x-26*scale*dx/length,y-26*scale*vy/length)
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
    if kind=="rain" or kind=="frostgun" then return main.slot%2==v.slot%2 end
    if kind=="frost" then return (v.slot>2)==(main.slot>2) end
    if kind=="heal" then return true end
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
    if not effectsEnabled then combat.clearCue() return end
    local m=a.motion
    local b=m.victim
    local p=(f-1)/23
    if m.kind=="heal" then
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
    if active and m and m.kind~="basic" and m.kind~="heal" and now<m.start+m.half then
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
    if combat.skipping or not effectsEnabled or not a.ult then return end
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
            if e.kind=="guard" then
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
                local k=math.min(9,3+math.floor(t*7))
                local q=combat.fx(key,a.ult.fx[k],b.drawX,b.drawY+25,178,140,b.body.RenderIndex+3,alpha*.78)
                if q then q.Scale=Vector2.new(a.side,1) end
            end
        end
    end
end
function combat.spellEffects(a,now)
    local u=a.ult
    if not u then return end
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
local function renderCombat()
    if not showcase then combat.depthOrder() renderPets(tick/20+remainder,false) end
    local now=tick+remainder*20
    for _,t in pairs(shots) do t.live=false end
    for _,q in pairs(combat.sprites) do q.used=false end
    for _,a in ipairs(party) do
        flight(a,now)
        if effectsEnabled and not showcase then
            combat.statusFX(a,now)
            combat.contactsFX(a,now)
            combat.spellEffects(a,now)
        end
    end
    for _,q in pairs(combat.sprites) do if not q.used then q.pic.Visible=false end end
    for _,t in pairs(shots) do
        if not t.live then selectLayer(t,1,false) end
    end
    for _,pool in pairs(bursts) do
        for _,t in ipairs(pool) do
            if t.start then
                local f=1+math.floor((now-t.start)*10/6+0.000001)
                if f>10 or f<1 or not effectsEnabled then
                    selectLayer(t,1,false)
                    t.start=nil
                else
                    t[f].RenderIndex=t.target.body.RenderIndex+4
                    t[f].Alpha=.78
                    t[f].Scale=Vector2.new(t.direction,1)
                    pos(t[f],t.hitX,t.hitY)
                    selectLayer(t,f,true)
                end
            end
        end
    end
end
local function attackLayers(a,k,settled)
    local m=not settled and a.motion
    local attacking=m and m.kind=="basic" or false
    local f=1
    if attacking then
        local elapsed=tick-m.start+remainder*20
        -- 第 7 帧与 flight 的发射时刻共用同一逻辑步，第 11 帧对齐命中。
        local release=math.max(1,math.floor(m.half*3/7))
        if elapsed<release then
            f=1+math.min(5,math.floor(elapsed*6/release+0.000001))
        elseif elapsed<m.half then
            f=7+math.min(3,math.floor((elapsed-release)*4/(m.half-release)+0.000001))
        else
            f=1+math.min(20,math.floor(elapsed*10/m.half+0.5))
        end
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
    selectLayer(a.basic.fx,f,attacking and effectsEnabled)
    if a.aura then
        a.aura.Visible=not attacking and effectsEnabled and a.hp>0
    elseif a.fx then
        local j=1+math.floor((tick/20+remainder)*12+0.000001)%24
        selectLayer(a.fx,j,not attacking and effectsEnabled)
        if a.fx.shown then
            local p=troopTips[a.troopId][k]
            pos(a.fx[j],p[1]*168/320,p[2]*168/320)
        end
    end
end
local function layers(a,x,y,settled)
    if not a.pose then return end
    local k=poseFrame(a.slot,tick/20+remainder)
    if a.idleStart then k=poseFrame(1,(tick-a.idleStart)/20+remainder) end
    attackLayers(a,k,settled)
    if a.recruit or (not settled and a.motion and a.motion.kind=="basic") or not effectsEnabled then return end
    local rateFX=({15,20,20,15})[a.art]
    display(a.fx,1+(math.floor(tick*rateFX/20)+a.slot*3)%24)
    local p=anchors[a.art][k]
    local scale=showcase and 1.6 or 1
    pos(a.aura,x+a.facing*p[1]*scale,y+p[2]*scale)
end
-- 大招独立演出时钟。人物、武器和术式各占一层，复用原容器的朝向。
combat.castLayout={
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
        u={body=combatTrack(a.body,"Cast",name.."Body",24,w,h,4,"Ultimate"),
           fx=combatTrack(a.body,"Spell",name.."FX",9,layout[3],a.kind=="frost" and 78 or layout[3],a.kind=="frost" and 3 or 6,"Ultimate")}
        if a.art~=4 then u.weapon=combatTrack(a.body,"CastGear",name.."Weapon",24,w,h,5,"Ultimate") end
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
-- 角标与时停共用 0.8 秒时间轴。镜像只作用于画面，文字始终正向。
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
    local current
    function combat.bindCut(a,sequence)
        local key=a.art and artNames[a.art] or "U"..a.troopId
        local e=assert(elements[a.element])
        if not portraits[key] then
            portraits[key]=combatTrack(field,"Portrait"..key,key,3,208,176,153,"CutIn",140)
            waves[key]=combatTrack(field,"Wave"..key,key.."FX",9,250,a.kind=="frost" and 51 or 98,152,"Ultimate",140)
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
        if not current then return end
        selectLayer(current.face,1,false)
        selectLayer(current.slash,1,false)
        selectLayer(current.wave,1,false)
            name.Visible=false
        current=nil
    end
    function combat.drawCut(a,f,k)
        local c=a.cut
        if not effectsEnabled or not c then combat.hideCut() return end
        local dir=a.side
        if current~=c then
            combat.hideCut()
            current=c
                        name.Title=a.skill
        end
        local t=combat.elapsed/.8
        local intro=math.max(0,1-t/.19)^3
        local out=math.max(0,(t-.84)/.16)^2
        local flash=math.max(0,1-math.abs(t-.30)/.16)
        local alpha=math.min(1,.4+9*t,math.max(0,(1-t)*8))
        local edge=dir==1 and 0 or 1280
        local function draw(track,i,x,y,sx,sy,opacity)
            if combat.playable(track[i]) then selectLayer(track,i,true) end
            local pic=track[track.index]
            pos(pic,edge+dir*x,y)
            pic.Scale=Vector2.new(dir*sx,sy)
            pic.Alpha=opacity*alpha
        end
        local w=1-.38*intro+.028*flash-.23*out
        draw(c.slash,1,29+318*w-12*intro,131,w,1-.28*intro-.26*out,1)
        draw(c.wave,k,175+t*395-32*intro,143-2*math.sin(t*math.pi),1.33+.55*flash,1,.68)
        local scale=.93+.065*t+.06*flash-.13*intro-.08*out
        draw(c.face,f<=5 and 1 or f<=18 and 2 or 3,(dir==1 and 185 or 221)-17*intro+9*t-14*out,191-88*scale,scale,scale,1)
        pos(name,edge+dir*((dir==1 and 436 or 460)-54*intro-25*out),143)
        local zoom=1+.075*flash-.12*intro
        name.Scale=Vector2.new(zoom,zoom)
        name.Alpha=alpha
        name.Visible=true
    end
end
function combat.showFrame()
    local a=combat.queue[1]
    local f=math.min(24,1+math.floor(combat.elapsed*30+.000001))
    local k=1+math.floor((f-1)*9/24)
    local u=a.ult
    local ready=combat.playable(u.body[f]) and (not u.weapon or combat.playable(u.weapon[f]))
    if ready then
        selectLayer(u.body,f,true)
        selectLayer(u.weapon,f,true)
        selectLayer(a.pose,1,false)
        selectLayer(a.prop,1,false)
        if a.aura then a.aura.Visible=false else selectLayer(a.fx,1,false) end
    elseif a.waitFrame~=f then
        a.waitFrame=f
        print("[BattleLoad] held "..a.name.." frame "..f)
    end
    local fxReady=not effectsEnabled or (combat.playable(u.fx[k]) and (not u.front or combat.playable(u.front[k])))
    if fxReady then
        u.fx[k].Alpha=math.min(1,(f-1)/5,(24-f)/5)
        selectLayer(u.fx,k,effectsEnabled)
        if u.front then
            u.front[k].Alpha=u.fx[k].Alpha
            selectLayer(u.front,k,effectsEnabled)
        end
    end
    combat.drawCut(a,f,k)
    combat.cue(a,f,fxReady and k or u.fx.index)
end
function combat.closeCast(cancel)
    combat.hideCut()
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
    combat.queue,combat.elapsed=q,0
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
    a.energy=math.min(a.cost,a.energy+amount*a.charge)
    if a.energy>a.cost-0.000001 then a.energy=a.cost end
    if not combat.skipping then combat.syncEnergy(a) end
end
function combat.syncEnergy(a)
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
    if not live then a.motion=nil end
    if combat.skipping then return end
    a.stat.Visible=live
    a.body.Visible=live
    if a.aura then a.aura.Visible=live and effectsEnabled and not a.motion end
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
            b.hp=math.min(b.max,math.max(0,b.hp-dealt+r.heal))
            if lost>0 and b.hp>0 then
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
                b.shake=tick+4
            end
            if b.hp>0 then
                if r.shield then
                    b.shield=math.max(b.shield,r.shield)
                    b.shieldUntil=tick+120
                    b.shieldFlash=tick
                end
                if r.guard then b.guard=tick+50 end
                if r.armor then b.armorUntil=tick+80 end
                if r.shred then b.shredUntil=tick+80 end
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
            elseif kind=="snipe" then score=b.hp/b.max
            else score=(b.slot>2 and 2 or 0)+(same and 0 or 1) end
            if score<best then pick,best=b,score end
        end
    end
    return pick
end
-- 只有宠物等级参与技能成长。被动在每局属性重置之后应用一次，主动按战斗步数冷却。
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
            if a.side==side then a.charge=math.min(2.5,a.charge+bonus) end
        end
    end}
}
local activePets={}
local function startPets()
    activePets={}
    for side=1,-1,-2 do
        local pet=petLineup[side]
        local info=child(sheet,side==1 and "AllyPet" or "EnemyPet")
        info.Visible=pet~=nil
        info.Title=""
        if pet then
            local color=assert(petRarities[pet.rarity],"Invalid pet rarity")
            local skill=assert(petSkills[pet.skill],"Invalid pet skill")
            local lv=pet.level
            assert(type(lv)=="number" and lv>=1 and lv%1==0,"Invalid pet level")
            info.TitleColor=color
            info.Title=(side==1 and "我方宠物   " or "敌方宠物   ")..pet.rarity.."  "..pet.name.."   Lv."..lv.."   ·   "..skill.name
            if skill.kind=="passive" then
                skill.apply(side,lv)
            else
                assert(skill.kind=="active" and skill.cd>0,"Invalid pet cooldown")
                local period=math.max(1,math.ceil(skill.cd*20))
                activePets[#activePets+1]={side=side,level=lv,apply=skill.apply,period=period,due=period}
            end
        end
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
    if kind~="snipe" and math.random()<b.dodge then return end
    combat.sound.cue(a,"Hit",kind~=nil)
    emitHit(element(a,"basic"),b,a.side)
    if kind and kind~="rain" then combat.contact(a,b,kind) end
    local chance=math.min(.8,a.crit+(kind=="rain" and .10 or 0))
    local defense=b.def
    if b.armorUntil>=tick and b.armorUntil>0 then defense=defense*1.50 end
    if b.shredUntil>tick then defense=defense*.85 end
    if kind=="pierce" then defense=defense*.75 end
    local r=combat.record(b)
    r.damage=r.damage+damage(a,b,scale,math.random()<chance,b.guard>=tick and b.guard>0,defense)
    if kind=="rose" then r.shred=true end
end
-- 已命中的范围技能保留落点。冰棱和近战连段随施法者阵亡而结束。
function combat.pulse(e)
    local a,b,k=e.actor,e.victim,e.kind
    if a.hp<=0 and k~="rain" and k~="rose" then return false end
    if k=="frost" then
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
    if k=="frost" or k=="rose" then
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
    if kind=="basic" then
        hit(a,b,1)
        gain(a,5)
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
    local kind=a.energy>=a.cost and a.kind or "basic"
    local b=target(a,friendlySkill(kind),kind)
    if kind=="heal" and b and b.hp>b.max*.75 then
        kind="basic"
        b=target(a,false)
    end
    if not b then return end
    if kind~="basic" then a.energy=0 gain(a,0) end
    -- 起手登记自身冰甲，本步同时结算。喷射命中只看敌方选定路线。
    if kind=="frostgun" then combat.record(a).shield=round(a.max*.10) end
    local clash=b.melee and
        (b.progress+9*b.tempo>=2000 or (b.motion and tick-b.motion.start<10))
    local half=math.min(7,math.floor(1000/a.tempo))
    if kind=="rain" then a.rainAt,a.rainLane=tick+half,b.slot%2 end
    a.motion={start=tick,victim=b,kind=kind,clash=clash,half=half}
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
        local f=math.min(n,2*m.half-n)/m.half
        if a.melee then
            local endX=m.clash and (640-a.side*64) or (b.x-a.side*132)
            local stride=f*f*(3-2*f)
            x=x+(endX-x)*stride
            y=y+(b.y-y)*stride
        end
        if m.kind=="basic" and n==math.max(1,math.floor(m.half*3/7)) then
            combat.sound.cue(a,"Attack")
        end
        if n==m.half then impact(a,m) end
        if n>=2*m.half then
            if a.basic then a.idleStart=tick end
            a.motion=nil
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
    renderPets(tick/20,false)
    if effectsEnabled then
        for _,a in ipairs(party) do combat.statusFX(a,tick) end
    end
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
        if diff>0 and story.saved then
            story.maps[story.saved.map].stages[story.saved.stage].cleared=true
        end
        child(result,"Verdict").Title=verdict
        child(result,"Summary").Title="用时 "..math.ceil(tick/20).." 秒     我方存活 "..l.." 人     敌方存活 "..r.." 人"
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
            a.progress=a.progress+a.tempo
        end
    end
    if #activePets>0 then stepPets() end
    for _,a in ipairs(party) do
        if a.hp>0 and a.progress>=2000 then
            launch(a)
            a.progress=a.progress-2000
        end
    end
    for _,a in ipairs(party) do animate(a) end
    combat.advance()
    combat.resolve()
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
    if not active or loading or showcase or paused or sheet.Visible or combat.skipping or not duel.Visible then return end
    combat.skipping=true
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
combat.skip.Click:Connect(combat.skipToEnd)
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
    {name="提瓦特",minLevel=1,art="sandboxId://Story/Teyvat.png",stages={
        {name="风起海港",x=0.54,y=0.49,enemies={1,2,4,5}},
        {name="山巅遗迹",x=0.84,y=0.22,enemies={3,6,4,7}}
    }},
    {name="云海群岛",minLevel=5,art="sandboxId://Coast.png",stages={
        {name="远帆海岸",x=0.64,y=0.44,enemies={1,6,5,7}}
    }}
}}
-- Count unique victories against this world's current stage list.
local function exploration(world)
    local map=story.maps[world.map]
    if not map or #map.stages==0 then return 0 end
    local count=0
    for _,stage in ipairs(map.stages) do
        if stage.cleared then count=count+1 end
    end
    return math.floor(count*100/#map.stages)
end
local function start()
    setupStage(false)
    tick,remainder,paused,rate=0,0,false,1
    result.Visible=false
    sheet.Visible=false
    shade.Visible=false
    entry.Visible=false
    duel.Visible=true
    label(speed).Title="1 倍速"
    clock.Title="01:00"
    for _,a in ipairs(party) do
        for key,value in pairs(attributes(roster[a.id],level)) do a[key]=value end
        a.tempo,a.progress=round(a.speed*100),0
        a.recent,a.received,a.width={},0,-1
        if a.empty then a.max=0 end
        a.hp,a.energy,a.guard,a.shake=a.max,0,0,0
        a.shield,a.shieldUntil=0,0
        gain(a,0)
        a.armorUntil,a.shredUntil=0,0
        a.shieldFlash,a.contacts=nil,nil
        a.frostAt,a.rainAt,a.roseAt,a.zap,a.songAt=nil,nil,nil,nil,nil
        a.idleStart=nil
        a.motion=nil
        a.stat.RenderIndex=90
        pos(a.body,a.x,a.y)
        a.drawX,a.drawY=a.x,a.y
        if not a.empty then layers(a,a.x,a.y) end
        bars(a)
    end
    combat.depthOrder()
    startPets()
    renderPets(0,false)
    active=true
    score()
    print("[Battle] start 4v4 Lv."..level)
end
local function showIdle()
    setupStage(true)
    active,paused,rate,tick,remainder=true,false,1,0,0
    result.Visible=false
    sheet.Visible=false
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
            if a.aura then a.aura.Visible=effectsEnabled end
            layers(a,a.drawX,a.drawY)
        end
    end
    print("[Battle] showcase")
end
local function home()
    clearCombat()
    active=false
    duel.Visible=false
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
            sequence(a.pose,a.name.." · 待机",320,320)
            sequence(a.prop,a.name.." · 武器",320,320)
            sequence(a.fx,a.name.." · 待机特效",128,128)
        end
    end
    preparePetViews(showOnly)
    if showOnly then return list end
    combat.bindFields(add)
    for _,v in pairs(petViews) do
        if v.enabled then
            sequence(v.pose,"派蒙 · 待机",256,256)
            sequence(v.fx,"派蒙 · 星光",128,128)
        end
    end
    for _,a in ipairs(party) do
        if not a.empty then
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
            sequence(a.basic.fx,a.name.." · 出手特效",480,384)
        end
    end
    local function effect(key,a)
        if not key then return end
        if not a.melee and key~="Mend" then sequence(getShot(key,a),"投射物",192,96) end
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
        "满能量后，下次行动自动施放技能。",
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
    active=false
    paused=false
    clearCombat()
    if not loadUI then
        loadUI=makeLoadUI()
        loadUI.probes={}
        loadUI.undrawn={}
        loadUI.castSeen={}
        loadUI.probeCount=0
        loadUI.cancel.Click:Connect(function()
            if not loading then return end
            endLoad()
            home()
        end)
        loadUI.again.Click:Connect(function()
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
    sheet.Visible=false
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
    label(child(result,"Home")).Title=back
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
    local function add(image)
        if loadUI.undrawn[item.path] or (item.castStep and not loadUI.castSeen[image]) then
            local q={image=image,path=item.path,step=item.castStep,w=item.w,h=item.h}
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
    if item.castStep then for _,copy in ipairs(item.copies) do add(copy) end end
end

function combat.finishBatch(job,completed)
    if not job or not job.batch then return end
    for _,item in ipairs(job.batch) do
        local image=item.image
        image.Visible=item.wasVisible
        if item.restoreAlpha then image.Alpha=item.restoreAlpha end
        if completed then
            loadUI.undrawn[item.path]=nil
            if item.step then loadUI.castSeen[image]={w=item.w,h=item.h,sized=sized(image,item)} end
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
        child(nav,"Rank").Title=rank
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
    local bottom,veil=child(story.view,"Bottom"),child(story.view,"Veil")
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
        fill(story.view,w,h)
        fill(duel,w,h)
        fill(shade,w,h)
        cover(coast,w,h,1817,866)
        cover(sea,w,h,1832,859)
        coast.Visible=mode==0 and not (story.deck and story.deck.boot)
        local unit=math.min(w/1280,h/720)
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
        place(result,w/2,h/2,math.min(w/650,h/600))
        local panelScale=math.min(w/1200,(h-130*unit)/626)
        place(sheet,w/2,h/2+38*unit,panelScale)
        story.w=nil
    end
    function story.layout()
        story.reflow()
        local w,h=screen.w,screen.h
        if story.w==w and story.h==h then return end
        story.w,story.h=w,h
        local map=story.maps[story.map]
        if story.map==1 then cover(landscape,w,h,1921,819)
        else cover(landscape,w,h,1817,866) end
        local narrow=w/h<1.18
        local stacked=w/h<0.82
        local s=math.min(w/(narrow and 840 or 1190),h/720)
        local margin=26*s
        local bar=stacked and math.min(w/620,h/1000) or s
        local footer=h-(stacked and 240 or 174)*bar
        if stacked then
            place(action,w/2+269*bar,h-120*bar,bar)
            place(bottom,w/2-110*bar,h-24*bar,bar)
        else
            place(action,w-margin,h-30*bar,bar)
            place(bottom,margin,h-40*bar,bar)
        end
        -- On compact displays the map tabs go above the play area instead of
        -- competing with the two pins for the same horizontal space.
        local title=child(nav,"Heading")
        local rank=child(nav,"Rank")
        local rule,hint=child(nav,"Rule"),child(nav,"Hint")
        hint.Visible=not narrow
        rule.Visible=not narrow
        if narrow then
            place(nav,w/2-396*s,18*s,s)
            pos(title,284,34)
            pos(rank,515,34)
            veil.Rotation=90
            veil.Size=Vector2.new(320*s,w)
            pos(veil,w,0)
        else
            place(nav,32*s,40*s,s)
            pos(title,256,33)
            pos(rank,178,88)
            pos(hint,178,161)
            pos(rule,172,124)
            veil.Rotation=0
            veil.Size=Vector2.new(540*s,h)
            pos(veil,0,0)
        end
        for i=1,2 do
            local row=child(nav,"Map"..i)
            if narrow then pos(row,196,144)
            else pos(row,188,240) end
        end
        local route=child(story.view,"Route")
        route.Visible=#map.stages==2 and guild.level>=map.minLevel
        local x1,y1
        local pinScale=narrow and math.min(w/660,(footer-230*s)/340) or s
        local left=narrow and 0 or 436*s
        local top=narrow and 228*s or 106*s
        local yMin,yMax=top+120*pinScale,footer-120*pinScale
        for i,stage in ipairs(map.stages) do
            local x,y
            if narrow then
                x=w*(#map.stages==1 and 0.5 or (i==1 and 0.28 or 0.72))
                y=yMin+(yMax-yMin)*(i==1 and 0.78 or 0.22)
            else
                x=math.min(w-142*s,math.max(left+138*s,w*stage.x))
                y=math.min(yMax,math.max(yMin,h*stage.y))
            end
            place(child(story.view,"Pin"..i),x,y,pinScale)
            if i==1 then x1,y1=x,y elseif route.Visible then
                route.Size=Vector2.new(math.max(1,x-x1),math.max(1,y1-y))
                pos(route,x1,y-13*pinScale)
            end
        end
    end
    story.reflow()
    function story.select(index,number)
        local map=story.maps[index]
        if not map or not map.stages[number] then return end
        story.map,story.stage=index,number
        profileText()
        child(story.view,"Landscape").Icon=map.art
        for i,m in ipairs(story.maps) do
            local key="Map"..i
            local row=child(nav,key)
            local chosen=i==index
            row.Visible=chosen
            local locked=guild.level<m.minLevel
            local text=i==1 and dark or (chosen and gold or white)
            local scale=chosen and 1.04 or 0.94
            row.Scale=Vector2.new(scale,scale)
            child(row,"World").Title=m.name
            child(row,"World").TitleColor=text
            child(row,"Gate").Title="冒险团 Lv."..m.minLevel.." 开放"
            child(row,"Gate").TitleColor=i==1 and dark or ice
            child(row,"Lock").Visible=locked
        end
        local unlocked=guild.level>=map.minLevel
        local function title(i) return index.."-"..i.."  "..map.stages[i].name end
        for i=1,2 do
            local pin=child(story.view,"Pin"..i)
            pin.Visible=unlocked and map.stages[i]~=nil
            if pin.Visible then
                local chosen=i==number
                local text=label(child(pin,"Pick"))
                text.Title=title(i)
                text.TitleColor=chosen and dark or white
                local icon=i==1 and "Port" or "Temple"
                skin(child(pin,"Pick"),chosen and (icon.."On") or icon)
            end
        end
        child(action,"World").Title=map.name
        child(action,"Stage").Title=unlocked and title(number) or ("冒险团 Lv."..map.minLevel.." 开放")
        skin(child(action,"Enter"),unlocked and "Enter" or "Disabled")
        local caption=label(child(action,"Enter"))
        caption.Title=unlocked and "进入副本" or "未解锁"
        caption.TitleColor=unlocked and dark or ice
        story.w=nil
        story.layout()
    end
    function story.menu(index,number)
        profile.Visible=false
        entry.Visible=false
        story.view.Visible=true
        story.select(index,number)
    end
    -- 启动时创建隐藏的世界选择页。七个槽位循环使用，列表与关卡编号独立。
    local worlds={
        {name=story.maps[1].name,level=story.maps[1].minLevel,map=1},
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
                    deck.dest=d.j
                    if d.settled and d.j==d.start then
                        local world=worlds[wrap(d.j)]
                        if guild.level>=world.level and world.map then
                            root.Visible=false
                            story.menu(world.map,1)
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
        deck.back.Click:Connect(function()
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
        local root=panel(hud,"Gallery",1280,720,24)
        root.Visible=false
        root.Pivot=Vector2.new(0,0)
        pos(root,0,0)
        local g={root=root,link=link,rows={},mode="rank",down=true,pick=1,offset=1,slots={}}
        story.gallery=g
        local bg=art(root,"Hall","Gallery/Hall",0,0,1672,941,0)
        local page=panel(root,"Page",1280,720,2)
        local head=panel(page,"Top",500,78,8)
        local compass=art(root,"Compass","Worlds/CompassBack",54,46,66,66,31)
        local back=touch(root,"Back",54,46,82,82,32)
        local heading=text(head,"Heading","角色图鉴",183,39,193,40,white)
        local tally=text(head,"Count","",387,40,210,25,gold)
        local sorts=panel(page,"Sort",680,68,9)
        local buttons={
            rank=option(sorts,"Rarity","稀有度",78,34,154,56),
            role=option(sorts,"Role","职业",228,34,134,56),
            owned=option(sorts,"Acquired","获取状态",383,34,158,56),
            stat=option(sorts,"Stats","属性",541,34,146,56),
            order=option(sorts,"Order","↓",652,34,56,56)
        }
        local stage=panel(page,"Stage",480,416,3)
        -- 只保留当前角色的一组展示节点，不移动实战角色，也不使用战斗时钟。
        local idle={pose={index=1,shown=false},gear={index=1,shown=false},aura={index=1,shown=false}}
        g.idle=idle
        local function idleLayer(track,key,z,n,width)
            if not track[n] then
                local q=art(stage,n==1 and key or key..n,nil,240,208,width,width,z)
                q.Visible=false
                track[n]=q
            end
            return track[n]
        end
        local function bindPose(n)
            idleLayer(idle.pose,"Pose",1,n,396).Icon=idle.bodyPath..n..".png"
            if idle.gearPath then
                idleLayer(idle.gear,"Gear",2,n,396).Icon=idle.gearPath..n..".png"
            end
            if idle.fxPath and n<=24 then
                idleLayer(idle.aura,"Aura",3,n,160).Icon=idle.fxPath..n..".png"
            end
            idle.bound=n
        end
        local function stopIdle()
            if not idle.row then return end
            for _,track in ipairs({idle.pose,idle.gear,idle.aura}) do
                selectLayer(track,1,false)
                for n=1,math.min(#track,idle.bound) do
                    if track[n].Icon~="" then track[n].Icon="" end
                end
            end
            idle.row,idle.bound=nil,0
        end
        local function readyFrame(q,w)
            if not q or not q.Icon or q.Icon=="" then return false end
            local status=checkStatus(q.Icon)
            if matched(status,"Failed",2) or matched(status,"TimeOut",4) then return false end
            if matched(status,"Loading",3) then return sized(q,{w=w,h=w}) end
            return true
        end
        local function playPose(n,j)
            local r=idle.row
            if n<=idle.bound and (n~=idle.pose.index or not idle.pose.shown) and
                readyFrame(idle.pose[n],320) and (not idle.gearPath or readyFrame(idle.gear[n],320)) then
                selectLayer(idle.pose,n,true)
                if idle.gearPath then selectLayer(idle.gear,n,true) end
            end
            if not idle.fxPath or not idle.pose.shown then return end
            if j<=idle.bound and (j~=idle.aura.index or not idle.aura.shown) and readyFrame(idle.aura[j],128) then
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
            idle.row,idle.seconds,idle.budget=r,0,0
            idle.bodyPath=base..(r.hero and "Idle/"..r.key or "Troops/"..r.key.."Body").."_"
            idle.gearPath=nil
            idle.fxPath=nil
            if not r.hero or r.id~=4 then
                idle.gearPath=base..(r.hero and "Prop/"..r.key or "Troops/"..r.key.."Weapon").."_"
            end
            if r.hero or r.id==7 then
                idle.fxPath=base..(r.hero and "FX/"..r.key or "Troops/"..r.key.."FX").."_"
                idle.fxRate=r.hero and ({15,20,20,15})[r.id] or 12
            end
            bindPose(1)
            playPose(1,1)
        end
        local function animateIdle(dt)
            if not idle.row then return end
            -- 滑过的角色只绑定首帧。落位后提前逐批绑定后续帧，每张原图只绑定一次。
            if idle.bound==1 and (g.drag or math.abs(g.pick-g.offset)>.08) then
                if not idle.pose.shown then playPose(1,1) end
                return
            end
            if not idle.pose.shown then
                playPose(1,1)
                if not idle.pose.shown then return end
            end
            -- 每秒至多绑定 32 组。切人后旧任务即止，低帧率也限制单帧开销。
            if idle.bound<48 and dt>0 then
                idle.budget=math.min(4,idle.budget+dt*32)
                local batch=math.min(48-idle.bound,math.floor(idle.budget))
                idle.budget=idle.budget-batch
                for n=idle.bound+1,idle.bound+batch do bindPose(n) end
            end
            idle.seconds=(idle.seconds+math.min(dt,.125))%24
            local f=poseFrame(1,idle.seconds)
            local j=1+math.floor(idle.seconds*(idle.fxRate or 12)+.000001)%24
            playPose(f,j)
        end
        local mount=art(stage,"Mount","Gallery/Frame",240,212,258,258,1)
        mount.Grayed=false
        local portrait=art(stage,"Portrait",nil,240,212,219,219,2)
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
            frostgun={"获得生命上限 10% 的冰甲，持续 6 秒。","冰铳对主目标造成 150% 攻击伤害，同路其他敌人受 70%。"},
            feather={"对当前目标挥出两次火焰斩击，间隔 0.2 秒。","首击造成 105% 攻击伤害，第二击造成 135%。"},
            frost={"冰棱每秒攻击一次，共 8 次，每次造成 52% 攻击伤害。","与主目标同排的其他敌人每次受 19% 攻击伤害。"},
            rain={"射出 5 轮箭雨，暴击率提高 10 个百分点。","每轮造成 43% 攻击伤害，同路其他敌人受 21%。"},
            rose={"轮流雷击敌方 6 次，每次造成 57% 攻击伤害。","命中后使目标防御降低 15%，持续 4 秒。"},
            heal={"为全体存活队友恢复相当于自身生命上限 18% 的生命。","有队友生命降至 75% 或以下时才会释放。"}
        }
        local roleOrder={["护卫"]=1,["战士"]=2,["射手"]=3,["法师"]=4,["辅助"]=5}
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
            tally.Title="已获取  "..count.." / "..#g.rows
        end
        local function format(row,k)
            local v=row.stats[k]
            if k=="speed" then return string.format("%.2f",v) end
            if k=="max" or k=="atk" or k=="def" then return tostring(v) end
            return percent(v)
        end
        local function show(r)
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
            -- 先关闭旧的整个展示层，清掉头像和三个轨道。下一帧只允许最后选中的角色出现。
            stage.Visible=false
            stopIdle()
            portrait.Visible,mount.Visible=false,false
            portrait.Icon=""
            g.reveal=nil
            if not g.teamMode then
                g.reveal=r
            end
            if not r.owned then
                mount.Icon="sandboxId://Story/Gallery/Tier"..s[3]..".png"
                portrait.Icon="sandboxId://Story/Gallery/"..r.key..".png"
                portrait.Grayed=true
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
            if r.owned then
                if idle.row~=r then startIdle(r) end
                local ready=readyFrame(idle.pose[1],320)
                    and (not idle.gearPath or readyFrame(idle.gear[1],320))
                    and (not idle.fxPath or readyFrame(idle.aura[1],128))
                if not ready then return end
                playPose(1,1)
            else
                if matched(checkStatus(portrait.Icon),"Loading",3) then return end
                portrait.Visible,mount.Visible=true,true
            end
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
                v.q.Visible=dist<half+.87 and i<=g.visible+2 and (not g.teamMode or (gap>=-math.floor(#g.rows/2) and gap<math.ceil(#g.rows/2)))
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
                    v.n,v.x=n,g.width/2+(gap+(g.teamMode and #g.rows%2==0 and #g.rows<=g.visible and .5 or 0))*g.step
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
        text(menu,"Heading","按属性排序",274,48,424,25,gold)
        local choices={}
        local function popup(open)
            g.drag=nil
            menu.Visible,mask.Visible=open,open
            for i,v in ipairs(choices) do style(v,g.attr==i and g.mode=="stat") end
        end
        mask.Click:Connect(function() popup(false) end)
        local function sort(mode,attr,keep)
            g.mode,g.attr=mode,attr
            local function score(r)
                if mode=="rank" then return rarityPercent[r.s[3]] end
                if mode=="role" then return roleOrder[r.s[2]] end
                if mode=="owned" then return r.owned and 1 or 0 end
                return r.owned and r.stats[keys[attr]] or 0
            end
            table.sort(g.rows,function(a,b)
                if mode=="stat" and a.owned~=b.owned then return a.owned end
                local x,y=score(a),score(b)
                if x==y then return a.serial<b.serial end
                if g.down then return x>y end
                return x<y
            end)
            for k,v in pairs(buttons) do style(v,k==mode) end
            buttons.order.skin.Icon="sandboxId://Story/Gallery/Frame.png"
            buttons.order.caption.FontSize=29
            buttons.stat.caption.Title=attr and labels[attr] or "属性"
            buttons.order.caption.Title=g.down and "↓" or "↑"
            g.pick=1
            if keep then
                for i,r in ipairs(g.rows) do if r.key==keep then g.pick=i end end
            end
            g.offset=g.pick
            popup(false)
            paint()
        end
        for i,str in ipairs(labels) do
            local v=option(menu,"Attr"..i,str,151+246*((i-1)%2),104+64*math.floor((i-1)/2),216,56)
            choices[i]=v
            v.btn.Click:Connect(function()
                if menu.Visible then g.down=true sort("stat",i) end
            end)
        end
        for k,v in pairs(buttons) do
            v.btn.Click:Connect(function()
                if not root.Visible or menu.Visible then return end
                if k=="stat" then popup(true) return end
                if k=="order" or g.mode==k then
                    g.down=not g.down
                    sort(g.mode,g.attr)
                else
                    g.down=k~="role"
                    sort(k)
                end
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
            pos(sorts,tall and 368 or 921,tall and 119 or 45)
            local cx,cy=tall and 368 or 316,tall and 351 or 318
            place(stage,cx,cy,tall and .95 or 1)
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
            local x,y=g.left+cx*k,g.top+(cy+(tall and 163 or 175))*k
            local z=math.max(x/414,(w-x)/1258,y/660,(h-y)/281)
            size(bg,math.ceil(z*1672)+2,math.ceil(z*941)+2)
            pos(bg,x+422*z,y-189.5*z)
        end
        local function inPage(p) return (p.x-g.left)/g.scale,(p.y-g.top)/g.scale end
        swipe.TouchBegin:Connect(function(_,button,p)
            if button~=0 or not p or not root.Visible or menu.Visible then return end
            local x,y=inPage(p)
            if g.teamMode and y<g.railY-16 then return end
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
                            g.pick=v.n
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
            local waiting=g.reveal
            local w,h=dimensions()
            if w~=g.w or h~=g.h then layout(w,h) paint() end
            if not g.drag and g.offset~=g.pick then
                g.offset=g.pick+(g.offset-g.pick)*math.exp(-18*dt)
                if math.abs(g.offset-g.pick)<.002 then g.offset=g.pick end
                paint()
            end
            if g.reveal then
                if waiting==g.reveal then reveal() end
            else animateIdle(dt) end
        end
        local function openPage(teamMode)
            if deck.boot or not profile.Visible or not entry.Visible or root.Visible then return end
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
                sort(g.mode,g.attr,g.lastHero)
                reveal()
            end
        end
        enter.Click:Connect(function() openPage(false) end)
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
            touch(button,"Open",165,58,330,110,6).Click:Connect(function() openPage(true) end)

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
                touch(q,"Pick",80,96,158,188,8).Click:Connect(function() choose(index) end)
                team.cells[i]=c
            end
            change.btn.Click:Connect(function()
                if team.pet then return end
                team.target=not team.target
                redraw(team.target and "选择目标阵位" or nil)
            end)
            toggle.btn.Click:Connect(function()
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
                stage.Visible,sorts.Visible=not on,not on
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
        back.Click:Connect(function()
            if not root.Visible then return end
            popup(false)
            if g.teamMode then g.current=nil else g.lastHero=g.current and g.current.key end
            g.reveal=nil
            stage.Visible=false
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
        retry.Click:Connect(function()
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
    child(profile,"Story").Click:Connect(function() story.worlds(0) end)
    local function initNavigation()
        local returnWorld=child(bottom,"Home")
        label(returnWorld).Title="返回世界"
        local function returnToWorld()
            for i,world in ipairs(worlds) do
                if world.map==story.map then story.worlds(i-1) return end
            end
        end
        returnWorld.Click:Connect(returnToWorld)
        bottom.Visible=false
        child(result,"Home").Visible=false
        child(sheet,"Close").Visible=false
        local icon=deck.picture(hud,"ReturnArrow","CompassBack",551)
        local go=deck.zone(hud,"ReturnTarget",552)
        story.back=go
        icon.Visible,go.Visible=false,false
        function story.syncBack()
            local visible=story.view.Visible or duel.Visible and
                ((loading and loading.failed==true) or (not loading and (showcase or result.Visible or sheet.Visible)))
            if visible~=go.Visible then icon.Visible,go.Visible=visible,visible end
            if not visible then return end
            local w,h=dimensions()
            if screen.bw~=w or screen.bh~=h then
                screen.bw,screen.bh=w,h
                story.placeBack(icon,go,w,h)
            end
        end
        go.Click:Connect(function()
            if not go.Visible then return end
            if loading then
                if loading.failed then endLoad() home() end
            elseif story.view.Visible then returnToWorld()
            elseif duel.Visible then
                if sheet.Visible then sheet.Visible,shade.Visible=false,false combat.sound.pause(paused) else home() end
            end
            story.syncBack()
        end)
    end
    initNavigation()
    child(nav,"Heading").Title="选择副本"
    child(nav,"Hint").Title="当前世界"
    for i=1,2 do
        local number=i
        child(child(story.view,"Pin"..i),"Pick").Click:Connect(function() story.select(story.map,number) end)
    end
    child(action,"Enter").Click:Connect(function()
        if loading or active or not story.view.Visible then return end
        local map=story.maps[story.map]
        if guild.level<map.minLevel then return end
        story.saved={level=level,enemies=enemyLineup,map=story.map,stage=story.stage}
        level=guild.members.combatLevel
        enemyLineup=map.stages[story.stage].enemies
        equip()
        requestLoad(false)
    end)
end
child(entry,"Show").Click:Connect(function() requestLoad(true) end)
child(entry,"Fight").Click:Connect(function() requestLoad(false) end)
for i,lv in ipairs(levels) do
    local choice=lv
    child(sheet,"Level"..(i-1)).Click:Connect(function() showLevel(choice) end)
end
child(sheet,"Close").Click:Connect(function()
    combat.sound.pause(paused)
    sheet.Visible=false
    shade.Visible=false
end)
child(sheet,"Apply").Click:Connect(function()
    if story.saved then return end
    level=selected
    requestLoad(false)
end)
child(result,"Retry").Click:Connect(function() requestLoad(false) end)
child(result,"Home").Click:Connect(home)
speed.Click:Connect(function()
    if not active then return end
    rate=3-rate
    label(speed).Title=rate.." 倍速"
    print("[Battle] speed "..rate)
end)
game:GetService("RunService").RenderStepped:Connect(function(dt)
    if story.deck.boot then story.bootStep(dt) return end
    story.syncBack()
    if story.gallery.root.Visible then story.gallery.update(dt) return end
    if story.deck.root and story.deck.root.Visible then story.slide(dt) return end
    if story.view.Visible then story.layout() return end
    story.reflow()
    if loading then
        loadStep(dt)
        return
    end
    if not active or paused or sheet.Visible then return end
    combat.sound.update(dt)
    remainder=remainder+math.min(dt,0.25)*rate
    while active do
        if combat.queue then
            local slice=math.min(.8-combat.elapsed,remainder)
            combat.elapsed=combat.elapsed+slice
            remainder=math.max(0,remainder-slice)
            if combat.elapsed<.8-1e-8 then
                combat.showFrame()
                return
            end
            combat.closeCast()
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
    for _,a in ipairs(party) do
        if a.hp>0 then layers(a,a.drawX,a.drawY) end
    end
    renderCombat()
end)
print("[Battle] ready skip-v24")
