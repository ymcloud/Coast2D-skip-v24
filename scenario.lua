-- 只模拟本工程用到的 Studio 接口。找不到节点就失败。
local methods={}
function methods:FindFirstChild(k) return self[k] end
function methods:WaitForChild(k) return assert(self[k],"Missing node: "..k) end
local function node(kind,visible)
  local obj=setmetatable({Visible=visible},{__index=methods})
  if kind=="UIButton" then
    for _,event in ipairs({"TouchBegin","TouchMove","TouchEnd"}) do
      obj[event]={Connect=function(self,fn) self.fire=fn end}
    end
    obj.Click={Connect=function(self,fn) self.fire=fn end}
  end
  return obj
end
SandboxNode={new=function(kind,parent)
  if kind=="Sound" then
    assert(parent and parent.audio)
    local v={starts=0}
    function v:PlaySound()
        assert(not self.destroyed and self.SoundPath:match("%.ogg$") and self.Volume>0 and self.Volume<=1)
        if not self.held then self.starts=self.starts+1 end
        self.on,self.held=true,false
    end
    function v:PauseSound() self.held,self.on=true,false end
    function v:StopSound() self.held,self.on=false,false end
    function v:Destroy() self.destroyed=true end
    return v
  end
  if kind=="AssetObject" then return {} end
  assert(kind=="UIImage" or kind=="UIPanel" or kind=="UITextLabel" or kind=="UIButton",kind)
  local obj=node(kind,true)
  function obj:Destroy()
    assert(not self.Visible and not self.destroyed and parent[self.Name]==self)
    self.destroyed=true
    parent[self.Name]=nil
  end
  return setmetatable(obj,{__index=methods,__newindex=function(t,key,value)
    if key=="Name" then
      assert(not parent[value],"Duplicate image "..value)
      parent[value]=t
    end
    rawset(t,key,value)
  end})
end}
local root=node("PlayerGui",true)
local run={RenderStepped={Connect=function(self,fn) self.frame=fn end}}
local core={HideCoreUi=function(self,mode) self.hidden=mode end,ExitGame=function(self) self.exit=true end}
core.saves,core.writes={},0
function core:GetGameData(k) return self.saves[k] or 0 end
function core:SetGameData(k,n)
    if self.failSave then return false end
    self.saves[k]=n
    self.writes=self.writes+1
end
local player=node("Player",true)
player.PlayerGui=root
player.UserId,player.Nickname=42,"晨风"
function core:GetHeadNode(id)
  assert(id=="42")
  self.portrait=node("Head",true)
  return self.portrait
end
local services={WorkSpace={audio=true},Players={LocalPlayer=player},RunService=run,CoreUI=core}
game={GetService=function(self,name) return assert(services[name],name) end}
Vector2={new=function(x,y) return {x=x,y=y} end}
Enum={CoreUiComponent={All=1}}
local requests,cache,callbacks={}, {}, {}
local holdAsset,failAsset,unsupported
local contentMock={failBoot=sampleLevel==1,homeCalls=0}
function contentMock:GetAssetFetchStatus(path)
    if unsupported then error("No fetch status for local PNG") end
    return cache[path] or 0
end
function contentMock:PreloadAsync(callback,asset)
    if asset.AssetResType==3 then
        local path=asset.AssetId
        assert(path:match("^sandboxId://Battle/Audio/%w+_%w+%.ogg$"))
        cache[path]=1
        callback(path,1)
        return
    end
    assert(asset.AssetResType==5)
    local path=asset.AssetId
    if path=="sandboxId://Coast.png" or path:find("sandboxId://Story/",1,true)==1 then
        self.homeCalls=self.homeCalls+1
        local blocked=self.failBoot and path:find("AnemoSails.png",1,true)
        cache[path]=blocked and 2 or 1
        callback(path,cache[path])
        return
    end
    assert(type(path)=="string" and path:find("sandboxId://Battle/",1,true)==1,path)
    requests[path]=(requests[path] or 0)+1
    if unsupported then error("No native preload") end
    if path==holdAsset then
      callbacks[#callbacks+1]=callback
      cache[path]=3
    elseif path==failAsset then
      cache[path]=2
      callback(path,2)
    else
      cache[path]=1
      callback(path,1)
    end
end
services.ContentService=contentMock
Enum.AssetFetchStatus={Success=1,Failed=2,Loading=3,TimeOut=4}
Enum.AssetResType={Texture=5,Audio=3}
Enum.TextHAlignment={Left=0,Center=1,Right=2}
Enum.TextVAlignment={Center=1}
Enum.AutoSizeType={SHRINK=3}
ColorQuad={new=function(r,g,b,a) return {r,g,b,a} end}
local journal={}
-- 两次测试固定使用相同的随机序列，实机仍正常随机。
local randomState
math.random=function()
  randomState=(randomState*16807.0)%2147483647
  return randomState/2147483647
end
print=function(s) journal[#journal+1]=s end
-- NODES
local testControls={}
local testLineup,testReserveSkills,testTroopAttack,testGate,drainLoad
local actors,defaultEnemies,testMirrors,testPets,testStory
do
-- GAME
testControls.home=home
testControls.direct=function() requestLoad(false) end
function testControls.finalState()
    assert(not active and result.Visible and shade.Visible and not combat.skip.Visible and not speed.Visible)
    assert(not combat.queue and not combat.skipping and not combat.sound.voice and #combat.sound.playing==0)
    for _,t in pairs(shots) do assert(not t.shown) end
    for _,pool in pairs(bursts) do for _,t in ipairs(pool) do assert(not t.shown and not t.start) end end
    local values={tick,randomState,clock.Title,result.Verdict.Title,result.Summary.Title}
    for _,v in ipairs(party) do
        local alive=v.hp>0
        assert(v.body.Visible==alive and v.shadow.Visible==alive and v.stat.Visible==alive)
        assert(not v.cut.title.Visible and not v.cut.face.shown and (not alive or v.pose.shown and not v.basic.body.shown))
        if alive then
            assert(v.life.Size.x==math.max(1,math.floor(112*(v.hp/v.max))))
            assert(v.width==math.floor(112*v.energy/v.cost) and v.mana.Visible==(v.width>0))
            assert(v.width==0 or v.mana.Size.x==v.width)
            assert(v.body.Position.x==round(v.drawX) and v.body.Position.y==round(v.drawY))
            assert(v.stat.Position.x==v.barX and v.stat.Position.y==v.barY)
        end
        values[#values+1]=table.concat({v.hp,v.energy,v.shield,v.guard,v.armorUntil,v.shredUntil,v.progress,
            v.drawX,v.drawY,v.motion and v.motion.kind or "-",alive and v.barY or 0,alive and v.pose.index or 0},"/")
    end
    return table.concat(values,"|")
end
function testControls.inCast() return combat.queue and combat.queue[1].cut.title.Visible end

do
    local job=story.deck.boot
    assert(job and job.root.Visible and not entry.Visible and not profile.Visible and not hud.Exit.Visible)
    if contentMock.failBoot then
        for i=1,160 do run.RenderStepped.frame(.033) end
        assert(job.failed and job.retry.Visible and job.done==#uiAssets-1 and job.shown<1 and not entry.Visible)
        hud.Viewport.Size=Vector2.new(360,800)
        run.RenderStepped.frame(.033)
        assert(job.root.Size.x==360 and job.root.Rail.Size.x<360 and job.root.Progress.Position.y<800)
        hud.Viewport.Size=Vector2.new(1280,720)
        contentMock.failBoot=false
        job.retry.Click.fire()
    end
    for i=1,100 do
        if not story.deck.boot then break end
        local previous=job.shown
        run.RenderStepped.frame(.033)
        assert(job.shown>=previous and job.shown<=job.done/#uiAssets)
        if story.deck.boot then assert(not entry.Visible and not profile.Visible and job.root.Visible) end
    end
    assert(not story.deck.boot and not job.root.Visible and job.shown==1 and entry.Visible and profile.Visible and hud.Exit.Visible)
    local n=0
    for path,count in pairs(requests) do
        assert(path:find("_1.png",1,true) and count==1 and cache[path]==1,path)
        n=n+1
    end
    assert(n==38 and contentMock.homeCalls==#uiAssets-38+(sampleLevel==1 and 2 or 0))
    for i=1,7 do
        for _,layer in ipairs({"Body","Weapon"}) do assert(cache["sandboxId://Battle/Troops/U"..i..layer.."_1.png"]==1) end
    end
    assert(cache["sandboxId://Battle/Troops/U7FX_1.png"]==1)
    for _,key in ipairs({"Kaeya","Lisa","Amber","Barbara"}) do
        for _,dir in ipairs({"Idle","Prop","FX"}) do
            if key~="Barbara" or dir~="Prop" then assert(cache["sandboxId://Battle/"..dir.."/"..key.."_1.png"]==1) end
        end
    end
    requests={}
end
do
    local g=story.gallery
    assert(g.link.Visible and g.link.Position.y==316 and not g.root.Visible)
    local page=g.root.Page
    local function checkGallery()
        local details=page.Info.Details
        assert(g.root.Visible and not entry.Visible and not profile.Visible and not hud.Exit.Visible)
        assert(page.Top.Count.Title=="已获取  4 / 23" and #g.rows==23)
        assert(g.idle.bound==1 and g.idle.pose[1].Visible and not page.Info.Status.Visible and page.Stage.Visible)
        for _,v in ipairs(g.slots) do if v.q.Visible then
            assert(v.frame.Icon=="sandboxId://Story/Gallery/Tier"..v.row.s[3]..".png" and not v.frame.Grayed)
        end end
        assert(g.current.s==heroes[1] and details.Visible and details.Skill.Title==heroes[1][4])
        assert(details.Value1.Title==tostring(attributes(heroes[1],1).max))
        assert(g.idle.pose[1].Icon=="sandboxId://Battle/Idle/Kaeya_1.png" and g.idle.gear[1].Visible)
        -- 真实故障是同一个节点重复写 Icon 后，旧纹理迟到。逐帧检查节点归属和路径。
        local function verifyDisplay()
            local d,r=g.idle,g.current
            if not page.Stage.Visible then return end
            assert(d.owner==r and d.group.Visible and not d.group.destroyed)
            assert(page.Info.Hero.Title==r.s[1])
            if not r.owned then
                assert(not d.row and d.portrait.Icon=="sandboxId://Story/Gallery/"..r.key..".png")
                return
            end
            assert(d.row==r and d.pose.shown)
            for _,track in ipairs({d.pose,d.gear,d.aura}) do
                if track.shown then
                    local tex=track[track.index]
                    assert(tex.Visible and tex.Icon:find("/"..r.key.."_",1,true),tex.Icon)
                end
            end
        end
        local function drag(x,y,x2)
            local q=page.Swipe
            q.TouchBegin.fire(q,0,{x=x,y=y})
            q.TouchMove.fire(q,0,{x=x2,y=y})
            q.TouchEnd.fire(q,0,{x=x2,y=y})
            for n=1,22 do run.RenderStepped.frame(.033) verifyDisplay() end
        end
        assert(g.opacity==0)
        g.update(.08)
        assert(g.opacity>0 and g.opacity<1 and g.idle.pose[g.idle.pose.index].Alpha==g.idle.aura[g.idle.aura.index].Alpha)
        g.update(.15)
        assert(g.opacity==1)
        local swipe=page.Swipe
        swipe.TouchBegin.fire(swipe,0,{x=400,y=302})
        swipe.TouchMove.fire(swipe,0,{x=290,y=302})
        assert(g.opacity<1 and g.current.s==heroes[1])
        swipe.TouchEnd.fire(swipe,0,{x=400,y=302})
        -- 先跑满凯亚的 48 帧，再让安柏首帧延迟，模拟连点和迟到的旧资源。
        for i=1,54 do g.update(.033) end
        local function tapNext()
            local p={x=777,y=630}
            swipe.TouchBegin.fire(swipe,0,p)
            swipe.TouchEnd.fire(swipe,0,p)
        end
        local kaeya=g.idle.group
        local path="sandboxId://Battle/Prop/Amber_1.png"
        local status=cache[path]
        holdAsset="sandboxId://Battle/Idle/Amber_3.png"
        cache[path]=3
        tapNext()
        for i=1,18 do
            g.update(1/60)
            if g.idle.gear[1] then g.idle.gear[1].ResourceSize=Vector2.new(320,320) end
            verifyDisplay()
        end
        local waiting=g.idle.group
        assert(not kaeya.Visible and g.current.key=="Amber" and waiting~=kaeya and page.Stage.Visible)
        assert(g.idle.gear[1]==g.idle.first[path] and g.idle.gear[1].Visible and g.idle.pose[1].Visible)
        for i=1,105 do
            g.update(1/60)
            verifyDisplay()
            assert(g.idle.pose[1].Visible and g.idle.gear[1].Visible and not g.idle.bank.ready)
        end
        assert(#callbacks==1 and requests[holdAsset]==1)
        tapNext()
        for i=1,20 do g.update(1/60) verifyDisplay() end
        cache[holdAsset]=1
        callbacks[1](holdAsset,1)
        callbacks,holdAsset={},nil
        verifyDisplay()
        cache[path]=status
        assert(not waiting.Visible and g.current.key=="Lisa" and page.Stage.Visible)
        for i=1,3 do
            drag(503,630,640)
            assert(g.current.key=="Amber" and g.idle.group==waiting)
            drag(503,630,640)
            assert(g.current.key=="Kaeya")
            if i<3 then drag(640,630,503) drag(640,630,503) end
        end
        local soundCount=feedback.voices[1].starts+feedback.voices[2].starts
        drag(400,302,139)
        assert(g.opacity==1 and feedback.voices[1].starts+feedback.voices[2].starts==soundCount and not feedback.star.Visible)
        assert(g.current.s==heroes[2] and details.Skill.Title=="箭雨" and not page.Info.Status.Visible)
        drag(640,630,503)
        assert(g.current.s==heroes[3])
        drag(777,630,777)
        assert(g.current.s==heroes[4] and not g.idle.gear[1])
        drag(777,630,777)
        assert(g.current.s==heroes[9] and not details.Visible and page.Info.Locked.Visible)
        assert(not g.idle.pose[1] and g.idle.group.Mount.Visible)
        assert(details.Skill.Title=="" and details.Cost.Title=="" and details.Value1.Title=="")
        assert(not g.idle.row and details.ElementName.Title=="" and details.ElementIcon.Icon=="")
        assert(not page.Sort and not page.Playback and not page.SSRTrial and not result.Trial)
        local function choose(key,i,count)
            page.Filters[key].Click.fire()
            assert(page.Options.Visible and page.CloseOptions.Visible and page.Options["Choice"..i].Visible)
            page.Options["Choice"..i].Click.fire()
            g.update(.033)
            assert(not page.Options.Visible and not page.CloseOptions.Visible and #g.rows==count,key.." "..i.." "..#g.rows)
            local seen={}
            for _,v in ipairs(g.slots) do
                if v.q.Visible and page.Rail.Visible then assert(not seen[v.row.key]) seen[v.row.key]=true end
            end
        end
        choose("Rarity",2,8)
        choose("Role",4,1)
        assert(g.current.key=="Venti" and not details.Visible and g.idle.row==g.current)
        choose("Element",2,0)
        assert(page.Empty.Visible and not page.Stage.Visible and not page.Info.Visible and not page.Rail.Visible and not g.current)
        choose("Role",1,3)
        assert(g.current.key=="Diluc" and page.Info.Visible and page.Stage.Visible and not page.Empty.Visible)
        choose("Rarity",1,6)
        for i,n in ipairs({6,3,4,3,2,2,3}) do
            choose("Element",i+1,n)
            for _,row in ipairs(g.rows) do assert(row.s.element==page.Filters.ElementTitle.Title) end
        end
        choose("Element",1,23)
        choose("Role",2,3)
        choose("Role",1,23)
        choose("Rarity",3,8)
        choose("Rarity",4,7)
        choose("Rarity",1,23)
        drag(168,307,487)
        assert(g.current.s==heroes[12])
        choose("Rarity",4,7)
        drag(168,307,487)
        assert(g.current.s==soldiers[7] and not details.Visible,g.current.key)
        for _,sz in ipairs({{360,800},{980,322},{1024,768},{720,720},{1280,720}}) do
            hud.Viewport.Size=Vector2.new(sz[1],sz[2])
            run.RenderStepped.frame(.033)
            assert(g.left>=-.01 and g.top>=-.01 and g.root.Size.x==sz[1])
            assert(page.Info.Position.x-337>=0 and page.Info.Position.x+337<=g.width)
            assert(page.Info.Position.y+237<g.railY and page.Info.Position.y>237)
            assert(page.Filters.Position.x+340<=g.width and page.Rail.Position.y+156<=g.height)
        end
        g.root.Back.Click.fire()
        assert(g.link.Visible and entry.Visible and profile.Visible and hud.Exit.Visible and not g.root.Visible)
        guild.members.owned.U7=true
        g.link.Open.Click.fire()
        assert(g.current.s==soldiers[7] and details.Visible and details.Skill.Title=="霜甲压制")
        assert(g.idle.gear[1].Visible and g.idle.aura[1].Visible)
        guild.members.owned.U7=nil
        g.root.Back.Click.fire()
        g.link.Open.Click.fire()
        assert(not details.Visible and not g.idle.aura[1] and details.Skill.Title=="")
        g.root.Back.Click.fire()
    end
    local function taps() return feedback.voices[1].starts+feedback.voices[2].starts end
    local start,tally=g.link.Scale.x,taps()
    local btn=g.link.Open
    btn.TouchBegin.fire(btn,0,{x=100,y=310})
    assert(g.link.Scale.x<start and taps()==tally)
    btn.TouchEnd.fire(btn,0,{x=100,y=310})
    btn.Click.fire()
    assert(taps()==tally+1 and feedback.star.Visible)
    checkGallery()
    -- 全图鉴只在本地测试临时解锁。检查独立时钟、分层同步、属性等级及返回清理。
    local function testGalleryIdle()
        local details=page.Info.Details
        local saved=guild.members.combatLevel
        guild.members.combatLevel=100000
        for i=1,7 do guild.members.owned["U"..i]=true end
        local names={"冰","火","雷","水","风","岩","雷","草","水","火","冰","火","风","风","火","水","火","岩","草","岩","火","风","雷"}
        local files={"Cryo","Pyro","Electro","Hydro","Anemo","Geo","Electro","Dendro","Hydro","Pyro","Cryo","Pyro","Anemo","Anemo","Pyro","Hydro","Pyro","Geo","Dendro","Geo","Pyro","Anemo","Electro"}
        local t=g.idle
        local function check(track,f)
            local count=0
            for n,q in ipairs(track) do
                if q.Visible then
                    assert(n==f and q.Icon:find("_"..f..".png",1,true))
                    count=count+1
                end
            end
            assert(count==(f and 1 or 0))
        end
        local before=tick
        for i=5,16 do guild.members.owned[artNames[i]]=true end
        for j=1,23 do
            g.current=nil
            g.link.Open.Click.fire()
            local rank=j<=4 and j+8 or j<=11 and j+12 or j<=15 and j-11 or j<=19 and j-3 or j-15
            g.pick=rank
            g.offset=rank
            g.w=nil
            g.update(0)
            if g.reveal then assert(not page.Stage.Visible and not t.row) g.update(0) end
            local r=g.current
            assert(r.serial==(j>11 and j-7 or j>4 and j+12 or j) and r.owned and t.row==r)
            assert(r.s.element==names[j] and details.ElementName.Title==names[j].."元素")
            assert(details.ElementIcon.Icon=="sandboxId://Story/Gallery/"..files[j]..".png")
            assert(details.Profession.Title==r.s[2] and not r.level)
            assert(details.Value1.Title==tostring(attributes(r.s,1).max))
            for turn=1,160 do
                if t.bank.ready and t.bound==(j>11 and 4 or 48) then break end
                assert(t.pose[1].Visible and page.Stage.Visible)
                run.RenderStepped.frame(1/60)
            end
            assert(t.bank.ready and t.bound==(j>11 and 4 or 48))
            local seen={}
            for f=1,49 do
                local k=(f-1)%48+1
                check(t.pose,j>11 and combat.idleKey(k) or k)
                check(t.gear,j<=11 and j~=4 and k or nil)
                local a=t.fxPath and 1+math.floor((f-1)*t.fxRate/24+.000001)%24
                check(t.aura,a)
                if a then seen[a]=true end
                run.RenderStepped.frame(1/24)
            end
            if t.fxPath then for i=1,24 do assert(seen[i]) end end
            if j==1 then
                local path=t.gear[3].Icon
                cache[path]=3
                run.RenderStepped.frame(1/24)
                check(t.pose,2) check(t.gear,2)
                cache[path]=nil
                run.RenderStepped.frame(0)
                check(t.pose,3) check(t.gear,3)
            end
            local group,tracks=t.group,{t.pose,t.gear,t.aura}
            g.root.Back.Click.fire()
            assert(not t.row and not t.group and not group.Visible and tick==before and #t.recent<=2)
            for _,track in ipairs(tracks) do
                for _,q in ipairs(track) do assert(not q.Visible and q.Icon~="") end
            end
        end
        for i=1,7 do guild.members.owned["U"..i]=nil end
        for i=5,16 do guild.members.owned[artNames[i]]=nil end
        guild.members.combatLevel=saved
        g.current=nil
    end
    testGalleryIdle()
    for path in pairs(requests) do assert(not path:find("_1.png",1,true)) end
    requests={}
end
-- Isolate the cold battle loader after checking the main cache.
for path in pairs(cache) do if path:find("sandboxId://Battle/",1,true)==1 then cache[path]=nil end end
actors=party
actors.getTick=function() return tick end
actors.getRarity=function(i) return roster[i][3] end
actors.setTestLevel=function(lv) level=lv end
assert(#party==8 and #heroes==16 and #soldiers==7)
for side,pet in pairs({[1]=field.PetLeft,[-1]=field.PetRight}) do
    assert(pet.Scale.x==side and pet.Scale.y==1 and not pet.Visible)
    assert(pet.Position.x==640-side*formation[5][1] and pet.Position.y==formation[5][2])
    assert(pet.Position.x>=pet.Size.x/2 and pet.Position.x<=1280-pet.Size.x/2)
    for _,a in ipairs(party) do
        assert(math.abs(pet.Position.x-a.x)>=pet.Size.x/2+84,"Pet overlaps a fighter or its bars")
    end
end
defaultEnemies=enemyLineup
local function finishLoading(keepOpening)
  for i=1,240 do
    if not loading then
        if not keepOpening then
            for j=1,8 do if combat.opening then run.RenderStepped.frame(.25) end end
            assert(not combat.opening)
        end
        return
    end
    assert(not active and loadUI.root.Visible and not loading.failed)
    assert(#loading.pending<=16)
    if loading.frame then
        assert(field.Visible and duel.Sea.RenderIndex==250 and not active)
        assert(loading.done==#loading.list and party[1].body.Visible==not party[1].empty)
    end
    run.RenderStepped.frame(1/60)
  end
  error("Loading did not finish")
end
drainLoad=finishLoading
local function enterTest()
   requestLoad(false)
   finishLoading()
end
-- Change the same live tree repeatedly. Verify transitions and hit areas, not
-- just the initial size, including both sides of the compact layout cutoffs.
local resolutions={
    {1707,720},{1280,778},{2128,720},{1280,1713},{1280,913},{1568,720},
    {1920,1080},{1920,819},{2520,1080},{3840,2160},{3440,1440},{2560,720},
    {1164,400},{1164,712},{1024,768},{800,600},{720,720},{912,1080},
    {1080,1920},{720,1600},{390,844},{320,480},{1280,2772},{540,960},
    {820,1000},{819,1000},{1180,1000},{1179,1000},{360,800},{1280,720}
}
local function testViewport()
    local view=story.view
    for _,wh in ipairs(resolutions) do
        local w,h=wh[1],wh[2]
        local function check(msg,ok)
            assert(ok,tostring(w).."x"..h.." "..msg)
        end
        local function rect(n,obj,l,t,r,b)
            local p,k=obj.Position,obj.Scale and obj.Scale.x or 1
            local a={p.x+l*k,p.y+t*k,p.x+r*k,p.y+b*k}
            check(n.." outside screen",a[1]>=0 and a[2]>=0 and a[3]<=w and a[4]<=h and k>0)
            return a
        end
        local function apart(n,a,b)
            check(n.." overlap",a[3]<=b[1] or b[3]<=a[1] or a[4]<=b[2] or b[4]<=a[2])
        end
        local function cover(n,obj)
            local p,s=obj.Position,obj.Size
            check(n.." gap",p.x-s.x/2<=0 and p.y-s.y/2<=0 and p.x+s.x/2>=w and p.y+s.y/2>=h)
        end
        hud.Viewport.Size=Vector2.new(w,h)
        run.RenderStepped.frame(0)
        for _,obj in ipairs({view,duel,shade}) do
            check("root drift",obj.Size.x==w and obj.Size.y==h and obj.Position.x==0 and obj.Position.y==0)
        end
        cover("world",view.Landscape)
        cover("home",hud.Coast)
        cover("arena",duel.Sea)
        local quit=rect("exit",hud.Exit,-164,-6,20,68)
        local left=rect("profile",profile,-8,0,342,245)
        apart("home header",left,quit)
        apart("home buttons",left,rect("fight/show",entry,-146,-59,146,123))
        local tabs=rect("maps",view.Nav,-98,-48,98,48)
        local back=rect("back",story.back,-.5*story.back.Size.x,-.5*story.back.Size.y,.5*story.back.Size.x,.5*story.back.Size.y)
        local action=rect("action",view.Action,-542,-116,5,4)
        local a=rect("port",view.Pin1,-117,-116,117,116)
        local b=rect("ruin",view.Pin2,-117,-116,117,116)
        apart("destinations",a,b)
        apart("footer",action,back)
        check("exit outside home",not hud.Exit.Visible)
        for _,box in ipairs({tabs,action,back}) do
            apart("first marker",a,box)
            apart("second marker",b,box)
        end
        apart("nav and back",tabs,back)
        apart("nav and action",tabs,action)
        rect("field",field,-639,-356,639,356)
        rect("result",result,-258,-133,258,133)
        check("selection changed",story.map==1 and story.stage==2)
    end
end

testStory=function()
    local view=story.view
    assert(guild.leader==player and guild.members.pet==petLineup[1] and guild.members.heroes==heroes)
    assert(core.portrait.Parent==profile.Portrait and profile.Leader.Title==player.Nickname)
    assert(profile.Visible and profile.Rank.Title=="冒险团  Lv.1" and not view.Visible)
    local oldLevel,oldPet=level,petLineup[1].level
    level,petLineup[1].level=100000,100
    profile.Story.Click.fire()
    local d=story.deck
    local function frames(n) for i=1,n do run.RenderStepped.frame(1/60) end end
    local function clickCard(j)
        local slot=d.slots[j%7+1]
        assert(slot.j==j and slot.root.Visible)
        local q,p=d.surface,slot.root.Position
        q.TouchBegin.fire(q,0,p)
        q.TouchEnd.fire(q,0,p)
    end
    assert(not view.Visible and d.root.Visible and not entry.Visible and not profile.Visible)
    assert(d.selected==1 and d.hint.Title=="点击进入"
        and d.focus.gate.Title=="探索度 0%" and d.playing and not hud.Exit.Visible)
    assert(not d.header and not d.rank and not hud.Pill)
    local firstAlpha=d.hint.Alpha
    assert(#d.focus.scene.tiles==16 and not d.focus.face.Visible and d.focus.scene.root.Visible)
    assert(#d.glints==60 and not d.comets and d.halo.Alpha>.7)
    assert(d.halo.Icon:find("SunCorona",1,true) and d.focus.scene.near.Icon:find("AnemoSails",1,true))
    local firstGlow=d.halo.Alpha
    local firstDust=d.glints[1].Position
    frames(18)
    assert(d.focus.scene.near.Rotation>0 and d.focus.scene.far.Rotation<0 and d.focus.scene.seeds[1].Position.y<300)
    assert(d.halo.Alpha~=firstGlow)
    assert(d.glints[1].Position.y~=firstDust.y and d.hint.Alpha<firstAlpha)
    local flower=d.focus.scene.flower
    frames(25)
    assert(flower.Rotation>8 and flower.Position.x>80 and #d.focus.scene.seeds==15)
    local fresh=0
    for _,q in ipairs(d.focus.scene.seeds) do if q.Visible and q.Position.y>203 then fresh=fresh+1 end end
    assert(fresh>=5,"missing seed burst")
    frames(69)
    assert(flower.Rotation<0 and flower.Position.x<70)
    for _,wh in ipairs(resolutions) do
        local w,h=wh[1],wh[2]
        hud.Viewport.Size=Vector2.new(w,h)
        frames(1)
        local s=d.scale
        assert(d.cy-298*s>=-1 and d.hintY+23*s<=h+1)
        assert(d.hintY-22*s>=d.cy+297*s and 500*s<=w)
        assert(math.abs(d.slots[1].root.Position.x-w/2)<1 and d.slots[1].rim.Visible)
        for _,v in ipairs(d.sky) do assert(v.Size.x>=w and v.Size.y>=h) end
        assert((d.back.Position.x+d.back.Size.x/2<w/2-190*s or d.back.Position.y+d.back.Size.y/2<d.cy-263*s) and d.back.Position.y>=d.back.Size.y/2-1)
    end
    clickCard(1)
    frames(10)
    assert(d.selected==2 and d.slots[2].lock.Visible and d.sky[2].Alpha>0 and d.sky[2].Alpha<1)
    assert(d.hint.Title=="冒险团 Lv.5 解锁" and not d.playing)
    assert(math.abs(d.halo.Position.x-d.focus.root.Position.x)<2 and d.focus.face.Visible)
    local frozen=d.slots[1].scene.frame
    frames(4)
    assert(frozen==d.slots[1].scene.frame)
    frames(35)
    local rail=d.rail
    assert(rail.slot==d.focus and rail.root.Visible and rail.root.Parent==d.focus.root and #rail.frames==72)
    assert(rail.frames[rail.index].Grayed and d.sky[2].Icon:find("ExpressVista",1,true))
    local seen={}
    for i=1,72 do
        run.RenderStepped.frame(1/24)
        assert(not seen[rail.index] and rail.frames[rail.index].Visible and rail.frames[rail.index].Grayed)
        seen[rail.index]=true
        for n,frame in ipairs(rail.frames) do assert(frame.Visible==(n==rail.index)) end
    end
    guild.level=5
    frames(1)
    assert(not d.focus.lock.Visible and not rail.frames[rail.index].Grayed)
    guild.level=1
    frames(1)
    clickCard(0)
    frames(40)
    assert(not rail.root.Visible)
    assert(d.pos==0 and d.sky[1].Alpha==1 and d.sky[2].Alpha==0 and not view.Visible)
    for j=1,4 do
        clickCard(j)
        frames(40)
        assert(d.selected==j%4+1 and d.sky[d.selected].Alpha==1)
        if j<4 then
            clickCard(j)
            assert(not view.Visible and not loading and d.slots[j+1].locked)
        end
    end
    -- Press directly over artwork, side lock, nameplate, and finally a gap.
    local q=d.surface
    local function swipe(x,y,dx,dy,expected,hold)
        local start=d.pos
        q.TouchBegin.fire(q,0,Vector2.new(x,y))
        local mid=Vector2.new(x+dx*.6,y+dy*.6)
        q.TouchMove.fire(q,0,mid)
        frames(1)
        if math.abs(dx)>math.abs(dy) then assert(math.abs(d.pos-start+dx*.6/d.step)<.001) end
        local finish=Vector2.new(x+dx,y+dy)
        q.TouchMove.fire(q,0,finish)
        frames(hold or 9)
        q.TouchEnd.fire(q,0,finish)
        frames(40)
        assert(not view.Visible and d.pos==expected and d.root.Visible,"swipe did not settle")
    end
    assert(q.RenderIndex>d.hint.RenderIndex and q.RenderIndex<d.back.RenderIndex)
    assert(d.surface.Size.x==d.w and d.surface.Size.y==d.h)
    swipe(d.focus.x,d.focus.y-95*d.scale,-.3*d.step,5,5)
    local right=d.slots[7]
    assert(right.locked and right.root.Visible)
    swipe(right.x,right.y-64*right.k,-.3*d.step,0,6)
    swipe(d.focus.x,d.focus.y+163*d.scale,.28*d.step,0,5)
    swipe(d.focus.x,d.focus.y,.1*d.step,0,4,1)
    swipe(d.focus.x,d.focus.y,0,86,4)
    swipe(d.focus.x,d.focus.y,.12*d.step,0,4)
    swipe(d.w*.5,4,-.33*d.step,0,5)
    swipe(d.focus.x,d.focus.y,.73*d.step,0,4)
    q.TouchBegin.fire(q,0,Vector2.new(640,300))
    local p=Vector2.new(640+d.step*.88,300)
    q.TouchMove.fire(q,0,p)
    frames(8)
    q.TouchEnd.fire(q,0,p)
    frames(40)
    assert(not view.Visible and d.pos==3 and d.selected==4)
    clickCard(4)
    frames(40)
    assert(d.pos==4 and not view.Visible)
    clickCard(4)
    assert(view.Visible and not d.root.Visible and story.map==1 and story.stage==1)
    assert(not view.Country1 and not story.cards and story.badges[4].text.Title=="01 蒙德" and view.Action.Visible)
    local surface=view.MapSwipe
    local function point(n)
        local panel=n and view["Pin"..n] or view.Action
        if n then return panel.Position end
        return Vector2.new(panel.Position.x-145*panel.Scale.x,panel.Position.y-56*panel.Scale.y)
    end
    local function touch(p,x,y)
        local dest=Vector2.new(p.x+x,p.y+y)
        surface.TouchBegin.fire(surface,0,p)
        surface.TouchMove.fire(surface,0,dest)
        surface.TouchEnd.fire(surface,0,dest)
    end
    local function tap(n) touch(point(n),0,0) end
    local function swipe(id,right,p)
        local prev=story.map
        local tally=feedback.voices[1].starts+feedback.voices[2].starts
        touch(p or story.badges[4].icon.Position,story.rail.stride*(right and .93 or -.93),0)
        assert(not loading and story.fade.id==id and prev==story.map)
        assert(feedback.voices[1].starts+feedback.voices[2].starts==tally)
        frames(4)
        assert(story.map==prev and view.Landscape.Alpha<1 and view.Landscape.Alpha>0)
        assert(view.Pin1.Pick.Skin.Alpha==view.Landscape.Alpha and view.Pin1.State.Alpha==view.Landscape.Alpha and view.Pin2.Star2.Alpha==view.Landscape.Alpha)
        tap()
        assert(not loading)
        frames(7)
        assert(view.Pin1.Visible==story.available(story.maps[id]) and view.Action.Visible and story.map==id)
        assert(view.Landscape.Alpha==view.Pin1.Pick.Skin.Alpha and view.Landscape.Alpha<1)
        assert(view.Landscape.Icon==story.maps[id].art and view.Action.World.Title:find(story.maps[id].name,1,true))
        frames(12)
        assert(not story.fade and view.Landscape.Alpha==1)
    end
    for _,wh in ipairs(resolutions) do
        hud.Viewport.Size=Vector2.new(wh[1],wh[2])
        frames(1)
        assert(surface.Size.x==wh[1] and surface.Size.y==wh[2])
        local edge=story.back.Position.x+story.back.Size.x*.5
        local count=0
        for i,b in ipairs(story.badges) do
            if b.icon.Visible then
                count=count+1
                local target=story.targets[count]
                assert(target.region==b.id and b.text.Title==string.format("%02d ",story.maps[b.id].ordinal)..story.maps[b.id].name)
                assert(b.progress.Visible and b.progress.Title=="0%")
                assert(b.lock.Visible==(b.id~=1) and b.icon.Grayed==(b.id~=1))
                assert(b.icon.Size.x>story.rail.stride*.76)
                assert(target.x-target.rx>=edge-.01 and target.y>=target.ry)
                edge=target.x+target.rx
                assert(edge<=view.Nav.Position.x-98*view.Nav.Scale.x)
                assert(target.y+target.ry<point(2).y-108*view.Pin2.Scale.x)
            end
        end
        assert(count==story.rail.count and (count==3 or count==5))
        touch(story.back.Position,0,0)
        assert(not story.drag and not story.fade)
        touch(point(1),24,130)
        touch(point(),-math.max(9,.032*math.min(wh[1],wh[2])),0)
        assert(story.map==1 and not story.fade and not loading)
        tap(2) assert(story.stage==2)
        tap(1) assert(story.stage==1)
    end
    for i=1,7 do
        local b=story.badges[5]
        local id=b.id
        touch(b.icon.Position,0,0)
        assert(story.fade.id==id)
        frames(24)
        assert(story.map==id and story.stage==1 and view.Landscape.Icon==story.maps[id].art)
        local selected=story.badges[4]
        assert(selected.id==id and selected.icon.Size.x>b.icon.Size.x)
        touch(selected.text.Position,0,0)
        assert(not story.fade and not loading)
    end
    touch(story.badges[4].icon.Position,-story.rail.stride*2,0)
    frames(24)
    assert(story.map==4)
    touch(story.badges[4].icon.Position,story.rail.stride*2,0)
    frames(24)
    assert(story.map==1)
    do
        local g=story.groups[1]
        local base=#story.maps
        for i=8,1000 do
            local id=base+i
            g[i]=id
            story.maps[id]={name="副本"..i,world=1,chapter=i,minLevel=1,
                badge=story.maps[3].badge,art=story.maps[3].art,stages=story.maps[3].stages}
        end
        story.refreshProgress()
        story.select(1,1)
        local r=story.rail
        assert(r.track.Visible and #story.badges==7)
        for _,i in ipairs({800,1000,1}) do
            touch(Vector2.new(r.left,r.y),r.width*(i-1)/999,0)
            frames(24)
            assert(story.ordinal==i and story.map==g[i] and story.badges[4].id==g[i])
            assert(#story.targets==(i==1 and 8 or 6) and #story.badges==7)
            assert(story.badges[4].text.Title:find(string.format("%02d ",i),1,true)==1)
        end
        for i=1000,8,-1 do g[i]=nil story.maps[base+i]=nil end
        story.refreshProgress()
        story.select(1,1)
        assert(not r.track.Visible)
    end
    -- 预览不放行，直接调用开战也不能绕过。零星通关后才开放下一副本。
    assert(not view.Route and not view.Pin1.Lock.Visible and view.Pin1.State.Title=="待挑战")
    assert(view.Pin2.Lock.Visible and view.Pin2.State.Title=="未解锁")
    touch(point(1),-story.row.step*.75,0)
    frames(15)
    assert(story.stage==2 and story.map==1 and not story.fade and view.Action.Stage.Title=="先通关 1-1")
    tap()
    story.enter(1,2)
    assert(not loading and not story.saved)
    touch(Vector2.new(surface.Size.x*.5,story.row.y),story.row.step*.65,0)
    frames(15)
    assert(story.stage==1 and not loading and not story.fade)
    do
        local m=story.maps[1]
        for i=3,1000 do
            m.stages[i]={name="测试"..i,saveId="test"..i,enemies=m.stages[1].enemies}
        end
        story.refreshProgress()
        story.select(1,1)
        local row=story.row
        assert(row.jump and #row.slots==7)
        for _,i in ipairs({800,1000,1}) do
            touch(Vector2.new(row.left,row.trackY),row.width*(i-1)/999,0)
            frames(15)
            assert(story.stage==i and story.map==1 and not loading and #story.targets<=13)
            local found=false
            for _,c in ipairs(row.slots) do
                if c.root.Visible and c.index==i then
                    assert(c.text.Title:find("1-"..i.." ",1,true) and c.lock.Visible==(i>1))
                    found=true
                end
            end
            assert(found)
        end
        touch(point(1),-row.step*2,0)
        frames(15)
        assert(story.stage==3 and story.map==1 and not loading)
        for i=1000,3,-1 do m.stages[i]=nil end
        story.refreshProgress()
        story.select(1,1)
        assert(not row.track.Visible and not view.Pin3.Visible)
    end
    swipe(3,false)
    assert(not view.Route and not view.Pin1.Visible and not view.Pin2.Visible)
    assert(view.Action.Stage.Title=="先通关蒙德" and story.badges[4].lock.Visible)
    tap()
    story.enter(3,2)
    assert(not loading and not story.saved)
    local firstMap=story.maps[1]
    firstMap.stages[1].paid=4
    story.refreshProgress()
    assert(not story.available(story.maps[3]) and firstMap.percent==50)
    firstMap.stages[1].paid=1
    firstMap.stages[2].paid=1
    story.refreshProgress()
    story.select(3,1)
    assert(story.available(story.maps[3]) and not story.available(story.maps[4]))
    assert(firstMap.complete and firstMap.percent==0 and not story.badges[4].lock.Visible)
    assert(story.totals[1].earned==0 and story.totals[1].max==42)
    assert(view.Pin1.Visible and view.Pin2.Visible and not view.Route)
    for _,id in ipairs(story.groups[1]) do
        for _,stage in ipairs(story.maps[id].stages) do stage.paid=4 end
    end
    story.refreshProgress()
    story.select(1,1)
    assert(story.totals[1].earned==42 and story.badges[4].progress.Title=="100%")
    local ids={}
    for i=2,7 do
        swipe(i+1,false)
        local map=story.maps[story.map]
        assert(map.chapter==i and map.world==1 and #map.stages==2)
        for _,s in ipairs(map.stages) do assert(not ids[s.saveId]) ids[s.saveId]=true end
        tap(2)
        assert(story.stage==2 and view.Action.Stage.Title:find(map.stages[2].name,1,true))
    end
    swipe(1,false)
    assert(story.stage==1)
    swipe(8,true)
    assert(story.stage==2)
    swipe(1,false)
    for _,id in ipairs(story.groups[1]) do
        for _,stage in ipairs(story.maps[id].stages) do stage.paid=nil end
    end
    story.refreshProgress()
    story.select(2,1)
    assert(not story.badges[1].icon.Visible and not story.badges[1].text.Visible)
    tap()
    assert(not loading and not story.saved and view.Visible and not view.Pin1.Visible)
    assert(view.Action.Enter.Caption.Title=="未解锁")
    assert(view.Action.Enter.Skin.Icon=="sandboxId://Story/ArtDisabled.png")
    story.select(1,1)
    tap(2)
    testViewport()
    assert(view.Pin2.Pick.Skin.Icon=="sandboxId://Story/ArtTemple.png" and view.Pin2.Pick.Skin.Grayed)
    assert(view.Pin1.Pick.Skin.Icon=="sandboxId://Story/ArtPort.png")
    assert(view.Action.Enter.Skin.Icon=="sandboxId://Story/ArtDisabled.png")
    tap()
    assert(not loading)
    tap(1)
    frames(15)
    assert(view.Action.Enter.Skin.Icon=="sandboxId://Story/ArtEnter.png")
    tap()
    assert(loading and not view.Visible and not profile.Visible)
    for _,wh in ipairs(resolutions) do
        hud.Viewport.Size=Vector2.new(wh[1],wh[2])
        story.reflow()
        progress(loading)
        local root=loadUI.root
        assert(math.abs(root.Position.x-wh[1]/2)<=1 and math.abs(root.Position.y-wh[2]/2)<=1)
        assert(root.Rail.Size.x*root.Scale.x<wh[1] and root.Progress.Position.y+23<root.Size.y)
        assert(not hud.Exit.Visible and not speed.Visible and not clock.Visible)
        local w,h=wh[1],wh[2]
        local s=speed.Scale.x
        assert(not combat.skip.Visible and combat.skip.Position.x-78*s>0 and combat.skip.Position.x+156*s<speed.Position.x and combat.skip.Position.y==speed.Position.y)
        assert(math.abs(speed.Position.x-w+100*s)<1 and math.abs(speed.Position.y-h+50*s)<1,"corner speed")
        assert(math.abs(clock.Position.x-w/2)<1 and clock.Position.y>29*clock.Scale.y)
        assert(speed.Position.x+78*s<w and speed.Position.y+30*s<h)
    end
    finishLoading()
    assert(active and not field.Stats and level==1 and enemyLineup[1]==101 and guild.level==1)
    story.syncBack()
    assert(not story.back.Visible and clock.Visible and clockPlate.Visible and speed.Visible and not hud.Exit.Visible)
    hud.Exit.Click.fire() assert(not core.exit)
    home()
    assert(level==100000 and enemyLineup==defaultEnemies and view.Visible and story.stage==1)
    assert(not story.maps[1].stages[2].cleared and not hud.Exit.Visible)
    local function resolve(which,win,percent)
        story.select(1,which)
        tap()
        finishLoading()
        assert(story.saved and active)
        local current=story.maps[1].stages[which]
        assert(enemyLineup==((current.wins or 0)%2==1 and current.alternate or current.enemies))
        for _,a in ipairs(party) do if a.side==(win and -1 or 1) then a.hp=0 end end
        assert(combat.skip.Visible)
        combat.skip.Click.fire()
        assert(result.Visible and not active and not combat.skip.Visible)
        assert((story.receipt~=nil)==win and result.StoryWin.Visible==win)
        if not win then assert(core.writes==0 and result.Retry.Visible) end
        story.syncBack() assert(story.back.Visible) story.back.Click.fire()
        story.syncBack() assert(story.back.Visible) story.back.Click.fire()
        assert(d.focus.gate.Title=="探索度 "..percent.."%" and d.hint.Title=="点击进入")
        clickCard(0)
    end
    resolve(1,false,0)
    assert(not story.canEnter(story.maps[1],2))
    resolve(1,true,7)
    assert(view.Pin1.State.Title=="已通关" and view.Pin1.Star3.Icon:find("Lit.png",1,true))
    assert(story.canEnter(story.maps[1],2) and not view.Pin2.Lock.Visible)
    tap(2)
    assert(view.Pin2.Pick.Skin.Icon=="sandboxId://Story/ArtTempleOn.png")
    resolve(1,true,7)
    resolve(2,true,14)
    local win=result.StoryWin
    local function finish(alive,coins,crystals,skip)
        for i=1,8 do if i>alive then party[i].hp=0 end end
        if skip then combat.skip.Click.fire() else run.RenderStepped.frame(.05) end
        local r=story.receipt
        assert(r and not r.failed and r.stars==alive-1 and r.coins==coins and r.crystals==crystals)
        assert(result.Visible and win.Visible and not result.Retry.Visible and win.Return.Visible)
        assert(win.Coins.Title=="金币 +"..coins and win.Crystals.Title=="晶石 +"..crystals)
        for i=1,3 do
            assert(win["Star"..i].Icon=="sandboxId://Story/Settlement/"..(i<alive and "Lit.png" or "Empty.png"))
        end
        assert(not win.Stage and not win.Reason and not win.LastStage)
        assert(win.Next.Visible==(story.saved.stage==1))
        assert(win.ReturnSkin.Size.x==win.NextSkin.Size.x and win.ReturnSkin.Size.y==win.NextSkin.Size.y)
        assert(win.Return.Size.x==win.Next.Size.x and win.Return.Size.y==win.Next.Size.y)
        assert(win.NextSkin.Icon=="sandboxId://Story/RoyalGold.png" and win.ReturnSkin.Position.y==win.NextSkin.Position.y)
        assert(win.Return.Position.x==(win.Next.Visible and 295 or 432))
        assert(win.Coin.Visible==(coins>0) and win.Coins.Visible==win.Coin.Visible)
        assert(win.Crystal.Visible==(crystals>0) and win.Crystals.Visible==win.Crystal.Visible)
        if coins>0 and crystals==0 then assert(win.Coin.Position.x==432 and win.Coins.Position.x==432) end
        assert(result.Size.y==((coins>0 or crystals>0) and 576 or 380))
        assert(win.Return.Position.y==result.Size.y-97)
        for i=1,3 do
            local star=win["Star"..i]
            assert(star.Position.y+star.Size.y*.5<=win.Heading.Position.y-win.Heading.FontSize*.5)
        end
        local writes=core.writes
        combat.skip.Click.fire()
        result.Retry.Click.fire()
        assert(result.Visible and not loading and core.writes==writes)
    end
    local function first()
        story.select(1,1)
        tap()
        finishLoading()
        assert(story.saved and active and story.saved.stage==1)
    end
    assert(guild.wallet.coins==600 and guild.wallet.crystals==40 and core.writes==2)
    -- 独立玩家的全新存档，先打零星，再逐步补发。
    local original=player.UserId
    player.UserId=1337
    for _,s in ipairs(story.maps[1].stages) do s.paid=nil s.cleared=nil end
    story.loadRewards()
    assert(guild.wallet.coins==0 and guild.wallet.crystals==0)
    first()
    finish(1,100,0,false)
    assert(story.maps[1].stages[1].cleared and story.receipt.best==0)
    win.Return.Click.fire()
    assert(view.Visible and story.stage==1 and not win.Visible)
    assert(view.Pin1.State.Title=="已通关" and view.Pin1.Star1.Icon:find("Empty.png",1,true))
    assert(view.Pin2.State.Title=="待挑战" and not view.Pin2.Lock.Visible)
    first()
    finish(1,0,0,true)
    win.Return.Click.fire()
    first()
    finish(3,100,10,true)
    win.Return.Click.fire()
    first()
    finish(2,0,0,false)
    assert(story.receipt.best==2)
    for _,wh in ipairs(resolutions) do
        hud.Viewport.Size=Vector2.new(wh[1],wh[2])
        story.reflow()
        assert(result.Size.x*result.Scale.x<=wh[1] and result.Size.y*result.Scale.y<=wh[2])
        assert(math.abs(result.Position.x-wh[1]/2)<1 and math.abs(result.Position.y-wh[2]/2)<1)
    end
    win.Next.Click.fire()
    local job=loading
    win.Next.Click.fire()
    assert(job and loading==job and story.saved.stage==2 and story.stage==2 and not win.Visible)
    finishLoading()
    finish(2,150,5,true)
    win.Next.Click.fire()
    assert(not loading and win.Visible and story.saved.stage==2)
    win.Return.Click.fire()
    assert(view.Visible and story.stage==2 and not story.saved and enemyLineup==defaultEnemies and level==100000)
    local stage2=story.maps[1].stages[2]
    stage2.paid=nil stage2.cleared=nil
    guild.wallet=nil
    story.loadRewards()
    assert(stage2.cleared and stage2.paid==2 and guild.wallet.coins==350 and guild.wallet.crystals==15)
    assert(story.available(story.maps[3]) and firstMap.percent==50 and story.totals[1].earned==3)
    assert(story.badges[4].progress.Title=="50%" and not story.badges[5].lock.Visible)
    tap()
    finishLoading()
    finish(4,150,15,false)
    assert(story.receipt.previous==1 and story.receipt.best==3 and guild.wallet.coins==500 and guild.wallet.crystals==30)
    win.Return.Click.fire()
    first()
    finish(4,100,10,true)
    assert(guild.wallet.coins==600 and guild.wallet.crystals==40)
    win.Return.Click.fire()
    local extra=story.maps[2].stages[1]
    core.failSave=true
    local failed=story.reward(extra,4)
    assert(failed.failed and failed.coins==0 and failed.crystals==0 and extra.paid==0)
    assert(not extra.cleared and story.maps[2].percent==0)
    core.failSave=false
    player.UserId=original
    for _,s in ipairs(story.maps[1].stages) do s.paid=nil end
    story.loadRewards()
    assert(guild.wallet.coins==600 and guild.wallet.crystals==40)
    guild.level=5
    story.syncBack() assert(story.back.Visible) story.back.Click.fire()
    assert(d.root.Visible and d.selected==1)
    clickCard(1)
    frames(40)
    assert(not d.slots[2].lock.Visible and d.selected==2)
    clickCard(2)
    frames(40)
    clickCard(2)
    assert(view.Visible and view.Pin1.Visible)
    touch(point(1),-300,0) assert(not story.fade and not loading)
    assert(story.map==2)
    assert(view.Pin1.Visible and not view.Pin2.Visible and view.Action.Enter.Caption.Title=="开始挑战")
    tap()
    assert(loading and story.saved)
    loadUI.cancel.Click.fire()
    assert(view.Visible and not story.saved and not loading and level==100000)
    story.syncBack() assert(story.back.Visible) story.back.Click.fire()
    assert(d.root.Visible and d.selected==3 and d.focus.gate.Title=='探索度 0%')
    guild.level=15
    frames(1)
    clickCard(3)
    frames(40)
    assert(d.selected==4 and d.focus.face.Icon=="sandboxId://Story/Worlds/View4.png")
    clickCard(2)
    frames(40)
    guild.level=1
    frames(1)
    assert(d.focus.lock.Visible and d.hint.Title=='冒险团 Lv.5 解锁')
    d.back.Click.fire()
    assert(entry.Visible and profile.Visible and not view.Visible and not duel.Visible)
    assert(profile.Rank.Title=="冒险团  Lv.1")
    level,petLineup[1].level=oldLevel,oldPet
end
function actors.testMobs()
    local old=level
    level=sampleLevel
    local seen={}
    mobReport=""
    local function stamp()
        local fields={tick,result.Verdict.Title}
        for _,a in ipairs(party) do
            fields[#fields+1]=a.hp
            fields[#fields+1]=a.energy
        end
        return table.concat(fields,",")
    end
    for _,stage in ipairs(story.maps[1].stages) do
        for _,ids in ipairs({stage.enemies,stage.alternate}) do
            enemyLineup=ids
            equip()
            local function reset()
                randomState=sampleSeed
                enterTest()
                for i=5,8 do
                    local a=party[i]
                    local s=assert(hilichurls[ids[i-4]])
                    seen[s.monster]=true
                    assert(a.monster==s and s[3]=="C" and a.kind=="basic" and not a.skill)
                    assert(not a.cut and not a.ult and not a.sounds.Burst and not a.sounds.Fast)
                    assert(a.pose.index<=2 and a.pose[a.pose.index].Visible and #a.pose==4 and a.body.Scale.x==-1)
                    assert(a.stat.Visible and a.life.Visible and a.stat.HealthTrack.Visible)
                    assert(not a.stat.EnergyTrack.Visible and not a.mana.Visible)
                    local lv1=attributes(s,1)
                    for _,key in ipairs({"max","atk","def"}) do
                        assert(lv1[key]==round(s.base[key]*.8))
                        assert(a[key]==round(lv1[key]*(1+(level-1)*.02)^1.5))
                    end
                    assert(a.sounds.Attack and a.sounds.Hit)
                    for n=1,4 do assert(a.pose[n].Icon=="sandboxId://Battle/Hilichurls/M"..s.monster.."_"..n..".png") end
                end
                petSkills.resonance.apply(-1,100)
            end
            reset()
            local fired,swung={},{}
            for frame=1,60 do
                run.RenderStepped.frame(.05)
                for i=5,8 do
                    local a=party[i]
                    assert(a.charge==0 and a.energy==0 and not a.mana.Visible and not a.stat.EnergyTrack.Visible)
                    assert(not a.motion or a.motion.kind=="basic")
                    if a.pose.index==4 then swung[i]=true end
                    if not a.melee then
                        local t=shots[a.monster.impact.."_"..i]
                        if t and t.shown then fired[i]=true end
                    end
                end
            end
            for i=5,8 do assert(swung[i] and (party[i].melee or fired[i]),party[i].name) end
            if level==1 then
                for i=1,1800 do if not active then break end run.RenderStepped.frame(.05) end
            else combat.skipToEnd() end
            assert(result.Visible and not active)
            local final=stamp()
            mobReport=mobReport..table.concat(ids,"/").." "..final.."\n"
            home()
            reset()
            combat.skipToEnd()
            assert(stamp()==final,"skip differs on "..stage.name)
            for i=5,8 do assert(party[i].energy==0 and not party[i].stat.EnergyTrack.Visible) end
            home()
        end
    end
    for i=1,15 do assert(seen[i],"missing C mob "..i) end
    level,enemyLineup=old,defaultEnemies
    equip()
    for i=5,8 do assert(not party[i].monster and party[i].stat.EnergyTrack.Visible) end
end
actors.testAudio=function()
    randomState=sampleSeed
    testLineup({0,0,0,0})
    requestLoad(false)
    assert(loading.audioCount==40)
    finishLoading()
    local snd=combat.sound
    local first=party[1]
    assert(first.lines.Voice.node.SoundPath=="sandboxId://Battle/Audio/Kaeya_Voice.ogg")
    assert(party[4].lines.Voice.key=="Barbara_Voice" and not party[5].lines)
    assert(first.sounds and snd.bank.Kaeya and not snd.bank.U3)
    local slash=first.sounds.Attack.node
    local slashBefore=slash.starts
    assert(slash.SoundPath=="sandboxId://Battle/Audio/Kaeya_Attack.ogg" and not slash.on)
    for _,v in ipairs(party) do v.progress=-1000000 v.energy=0 v.dodge=0 end
    first.progress=2000
    for j=1,5 do step() end
    assert(not slash.on)
    step()
    assert(slash.on and not first.sounds.Hit.node.on)
    for j=1,2 do step() end
    assert(first.sounds.Hit.node.on and #snd.playing==2)
    local victim=party[5]
    victim.dodge=1
    local shot=party[2].sounds.Hit.node
    local before=shot.starts
    hit(party[2],victim,1)
    assert(not shot.on and shot.starts==before)
    victim.dodge=0
    hit(party[2],victim,1,"rain")
    hit(party[2],victim,1,"rain")
    assert(shot.on and shot.starts==before+1)
    for i=2,3 do
        local a=party[i]
        a.energy=a.cost launch(a)
    end
    combat.openCasts()
    assert(#combat.queue==2 and snd.locked and not slash.on and slash.held)
    local actor=combat.queue[1]
    assert(snd.voice==actor.sounds.Burst and snd.voice.node.on)
    assert(actor.lines.Voice.node.on and snd.voice.node.Volume<actor.lines.Voice.node.Volume)
    local used=snd.voice.node
    local plays=used.starts
    assert(used.on and used.starts==plays and slash.held)
    combat.closeCast()
    assert(actor.lines.Voice.node.on and actor.lines.Voice.node.Volume<.4)
    assert(not used.on and snd.voice==combat.queue[1].sounds.Burst and slash.held)
    combat.closeCast()
    assert(not snd.locked and not snd.voice and slash.on and slash.starts==slashBefore+1)
    for _,a in ipairs(party) do snd.cue(a,"Attack") end
    assert(#snd.playing==6)
    speed.Click.fire()
    assert(rate==2)
    snd.cast(first,rate)
    assert(first.lines.VoiceFast.node.on)
    assert(snd.voice==first.sounds.Fast and snd.voice.node.on)
    home()
    assert(not first.lines.VoiceFast.node.on and not actor.lines.Voice.node.on and #snd.lines==0)
    assert(not first.sounds.Fast.node.on and #snd.playing==0 and not snd.voice)
    requestLoad(false)
    assert(loading.audioCount==40 and loading.audioHits==40 and not loading.audio)
    loadUI.cancel.Click.fire()
    -- 两队镜像角色共用音源，同一时刻不重复叠加同一段声音。
    testLineup({1,2,5,7})
    requestLoad(false)
    assert(loading.audioCount==16 and party[1].sounds==party[5].sounds)
    loadUI.cancel.Click.fire()
    testLineup({3,4,6,7})
    requestLoad(false)
    finishLoading()
    for _,a in ipairs(party) do
        snd.cue(a,"Attack")
        snd.cue(a,"Hit",true)
        snd.cast(a,1)
        assert(snd.voice.node.on and snd.voice==a.sounds.Burst)
        snd.cast(nil,1)
        snd.cast(a,2)
        assert(snd.voice.node.on and snd.voice==a.sounds.Fast)
        snd.cast(nil,1)
    end
    home()
    testLineup({0,0,0,0})
    requestLoad(true)
    assert(not loading.audioCount and not next(snd.bank))
    loadUI.cancel.Click.fire()
    randomState=sampleSeed
end
actors.testPractice=function()
    local g,tm,lab=story.gallery,story.team,story.practice
    local bar=lab.root
    local sync=story.syncRoster
    story.syncRoster=function() end
    local original=table.concat(lineup,",")
    local remote={Name="CoastPracticeV1",OnServerNotify={},OnClientNotify={}}
    local uid=42
    function remote.OnServerNotify:Connect(f) self.fire=f end
    function remote.OnClientNotify:Connect(f)
        local old=self.fire
        self.fire=function(...) if old then old(...) end f(...) end
    end
    function remote:FireClient(user,...) if user==uid then self.OnClientNotify.fire(...) end end
    function remote:FireServer(...) self.OnServerNotify.fire(uid,...) end
    local vault={}
    local fault,delay,held
    local writes=0
    services.MainStorage={FindFirstChild=function(_,key) assert(key==remote.Name) return remote end}
    services.CloudService={
        GetValueAsync=function(_,key,name,cb)
            assert(name=="global")
            if delay then held=cb else cb(true,vault[key]) end
        end,
        SetValueAsync=function(_,key,name,data,cb)
            if fault then cb(false) return end
            writes=writes+1
            vault[key]=data
            cb(true)
        end}
    services.Players.PlayerRemoving={Connect=function(self,cb) self.fire=cb end}
    local ms=1000
    run.CurrentSteadyTimeStampMS=function() return ms end
    do
        local SandboxNode={new=function(kind) assert(kind=="RemoteEvent") return remote end}
        local print=function() end
        -- PRACTICE_SERVER
    end
    local function waitStep() ms=ms+1000 end
    local function open()
        waitStep()
        entry.Fight.Click.fire()
        assert(bar.Visible and not g.root.Visible and #lab.list==39 and not loading)
    end
    local function drag(x,y,x2,y2)
        local a=bar.Drag
        a.TouchBegin.fire(a,0,{x=x,y=y})
        a.TouchMove.fire(a,0,{x=x2,y=y2})
        a.TouchEnd.fire(a,0,{x=x2,y=y2})
        assert(not lab.drag and not bar.Held.Visible)
    end
    local function set(code,i)
        for n=1,15 do
            for _,v in ipairs(lab.pool) do
                if v.row and v.id==code and v.x>0 and v.x<lab.w then
                    local c=lab.cells[i]
                    drag(v.x,lab.railY+50*lab.k,c.x,c.y)
                    return
                end
            end
            local j
            for k,r in ipairs(lab.list) do if r.id==code then j=k end end
            local dir=j>lab.offset+1 and 1 or -1
            drag(lab.w*.5,lab.h-23*lab.k,lab.w*(.5-dir*.39),lab.h-23*lab.k)
        end
        error("unreachable "..code)
    end
    local function remove(i)
        local c=lab.cells[i]
        drag(c.x,c.y,c.x,lab.h-8)
    end
    local function swap(i,j)
        local a,b=lab.cells[i],lab.cells[j]
        drag(a.x,a.y,b.x,b.y)
    end
    local function confirm() waitStep() bar.Confirm.Start.Click.fire() end
    open()
    assert(lab.loaded and not lab.pending and lab.cells[1].id==-1)
    local function tapPet(i)
        local c=lab.cells[i]
        drag(c.x,c.y,c.x,c.y)
    end
    tapPet(10)
    assert(lab.draft[1].pet and lab.draft[-1].pet and lab.cells[10].id==0)
    tapPet(5)
    assert(not lab.draft[1].pet and lab.draft[-1].pet)
    tapPet(10)
    assert(not lab.draft[1].pet and not lab.draft[-1].pet)
    tapPet(5)
    assert(lab.draft[1].pet and not lab.draft[-1].pet)
    swap(1,3)
    assert(lab.cells[1].id==-3 and lab.cells[3].id==-1)
    set(-1,1)
    set(-7,1)
    remove(5)
    assert(not lab.draft[1].pet and petLineup[1])
    set(101,7) set(-7,6)
    set(0,10)
    assert(lab.draft[-1].pet)
    set(0,6)
    assert(lab.cells[6].id==-7)
    remove(9)
    assert(not lab.draft[-1][4])
    confirm()
    local key="coast_test_v1_42"
    assert(writes==1 and vault[key]=="v1,-7,-2,-3,-4,0,-7,101,5,0,1" and not lab.dirty)
    finishLoading()
    combat.skip.Click.fire() home()
    lab.draft[1][1]=-8
    open()
    assert(lab.cells[1].id==-7 and not lab.dirty)
    confirm() finishLoading()
    assert(combat.practice and party[1].name=="温迪" and party[5].name=="温迪" and party[6].monster and party[8].empty)
    assert(not field.PetLeft.Visible and field.PetRight.Visible and not guild.members.owned.Venti)
    combat.skip.Click.fire()
    assert(result.Visible and not story.receipt)
    result.Retry.Click.fire() finishLoading()
    assert(party[6].monster and party[8].empty)
    combat.skip.Click.fire() home()
    assert(not combat.practice and original==table.concat(lineup,",") and not petLineup[-1])
    open()
    set(115,3)
    fault=true confirm()
    assert(bar.Visible and lab.dirty and not loading and writes==1)
    fault=false confirm()
    assert(writes==2 and not lab.dirty)
    finishLoading() combat.skip.Click.fire() home()
    delay=true open()
    lab.update(13)
    assert(not lab.pending and not lab.loaded)
    held(true,vault[key])
    assert(not lab.loaded)
    delay=false confirm()
    set(-5,1)
    confirm() finishLoading() combat.skip.Click.fire() home()
    open() bar.Back.Click.fire()
    for _,invalid in ipairs({"v1,-17,0,0,0,0,1,2,3,4,0","v1,1,1,2,3,0,1,3,4,5,0","v1,0,0,0,0,0,-7,2,3,4,1","v1,116,0,0,0,0,-7,2,3,4,1","v1,1,0,0,0,2,-7,2,3,4,1","v1,-5,0,0,0,1,-7,2,3,4,1,42"}) do
        waitStep() remote:FireServer(88,"save",invalid)
    end
    assert(writes==3)
    uid=91 waitStep()
    local both="v1,-9,-10,-11,-12,0,-13,-14,-15,-16,1"
    remote:FireServer(89,"save",both)
    assert(vault.coast_test_v1_91==both)
    assert(vault.coast_test_v1_91~=vault[key] and writes==4)
    open()
    tapPet(5)
    confirm() finishLoading()
    assert(field.PetLeft.Visible and field.PetRight.Visible)
    assert(vault.coast_test_v1_91=="v1,-9,-10,-11,-12,1,-13,-14,-15,-16,1")
    for _,a in ipairs(party) do
        assert(math.abs(a.charge-attributes(roster[a.id],level).charge-.05)<1e-6)
    end
    combat.skip.Click.fire() home()
    open()
    assert(lab.cells[5].id==0 and lab.cells[10].id==0 and not lab.dirty)
    bar.Back.Click.fire()
    local old=guild.members.owned
    guild.members.owned={Kaeya=true,Amber=true,Lisa=true,Barbara=true}
    local reply
    remote.OnClientNotify:Connect(function(id,k,v) if k=="roster" then reply=v end end)
    remote:FireServer(0,"roster",900001)
    assert(reply==false)
    uid=900001
    g.link.Open.Click.fire()
    story.syncRoster=sync
    story.syncRoster(10)
    assert(reply==true and g.root.Page.Top.Count.Title=="已获取  23 / 23")
    for _,row in ipairs(g.rows) do assert(row.owned and row.stats) end
    g.root.Back.Click.fire()
    tm.link.Open.Click.fire()
    assert(#g.rows==23 and tm.lookup[-8] and tm.lookup[-16] and tm.lookup[7])
    g.root.Back.Click.fire()
    guild.members.owned=old
    services.MainStorage=nil
    g.lastHero="Kaeya"
end
actors.testTeam=function()
        local g,tm=story.gallery,story.team
        local page=g.root.Page
        local function pick(i) page.Formation["Slot"..i].Pick.Click.fire() end
        local function deploy() page.Actions.Deploy.Click.fire() end
        local function move() page.Actions.Move.Click.fire() end
        hud.Viewport.Size=Vector2.new(1280,720)
        run.RenderStepped.frame(.016)
        tm.link.Open.Click.fire()
        assert(g.teamMode and page.Formation.Visible and tm.total==4 and #g.rows==4)
        assert(page.Info.Hero.Title=="凯亚" and page.Info.Status.Title=="已上阵")
        assert(g.root.Back.Position.x==54 and g.root.Back.Size.x==82)
        move() pick(3)
        assert(lineup[1]==-3 and lineup[3]==-1 and party[1].name=="丽莎")
        deploy()
        assert(lineup[3]==false and party[3].empty and tm.total==3)
        deploy() pick(3)
        assert(lineup[3]==-1 and tm.total==4)
        pick(3) deploy()
        pick(5) deploy()
        assert(not petLineup[1] and page.Info.Companion.Visible and not page.Info.Details.Visible)
        g.root.Back.Click.fire()
        assert(tm.link.Visible and not g.root.Visible)
        local plan=buildPlan(false)
        for _,it in ipairs(plan) do
            assert(not it.path:find("Kaeya",1,true) and not it.path:find("Paimon",1,true))
        end
        randomState=sampleSeed
        enterTest()
        assert(not field.Blue and not field.Red and not field.Score and not field.PetLeft.Visible)
        assert(party[3].hp==0 and not party[3].body.Visible and party[3].max==0)
        for j=1,520 do run.RenderStepped.frame(.033) end
        assert(not party[3].body.Visible and not party[3].motion)
        assert(story.back.Visible==not active and not hud.Exit.Visible)
        home()
        run.RenderStepped.frame(.01)
        assert(tm.link.Visible and entry.Visible and not story.back.Visible)
        tm.link.Open.Click.fire()
        pick(5) deploy()
        assert(petLineup[1]==guild.members.pet)
        pick(1) deploy()
        pick(2) deploy()
        pick(4) deploy()
        assert(tm.total==1 and lineup[4]==-4)
        g.root.Back.Click.fire()
        testLineup({0,0,0,0})
        g.lastHero=nil
        randomState=sampleSeed
    end
testGate=function()
    assert(not next(requests) and not active and not loading)
    local idlePath="sandboxId://Battle/Idle/Kaeya_1.png"
    local lastPath="sandboxId://Battle/Combat/BarbaraBody_21.png"
    holdAsset=idlePath
    child(entry,"Fight").Click.fire()
    assert(story.practice.root.Visible and not story.gallery.root.Visible)
    story.practice.root.Confirm.Start.Click.fire()
    local job=loading
    assert(not combat.skip.Visible)
    combat.skip.Click.fire() assert(loading==job and not result.Visible)
    assert(duel.Visible and duel.Sea.Visible and not field.Visible and not hud.Exit.Visible and not hud.Pill)
    assert(not loadUI.root.Card and not loadUI.back.Visible and not loadUI.retry.Visible and not loadUI.fill.Visible)
    local firstHint=loadUI.root.Hint.Title
    assert(#firstHint>0 and loadUI.root.Progress.Title=="正在加载   0%")
    hud.Viewport.Size=Vector2.new(1600,700)
    assert(#job.list==2000,"unexpected full plan "..#job.list)
    child(entry,"Fight").Click.fire()
    assert(loading==job)
    for n=1,145 do
        run.RenderStepped.frame(0.05)
        assert(tick==0 and not active and #job.pending<=16)
    end
    assert(job.done==1999 and loadUI.fill.Size.x==math.floor(1168*1999/2000) and requests[idlePath]==1)
    assert(loadUI.root.Size.x==1600 and loadUI.fill.Position.y==622)
    local panel=loadUI.root
    for _,txt in ipairs({panel.Hint,panel.Progress}) do
        assert(txt.Position.x==panel.Rail.Position.x and txt.Pivot.x==0.5 and txt.TextHAlignment==1)
        assert(txt.IsAutoSize==3 and txt.OutlineEnable and txt.OutlineSize==3 and txt.FontSize>=29)
    end
    assert(panel.Progress.Position.y+panel.Progress.Size.y/2<panel.Size.y)
    assert(panel.Fill.Size.y==15 and panel.Rail.Size.y==64 and not panel.Fill.Gloss and not panel.Fade1 and not panel.Rim)
    assert(panel.Rail.Icon=="sandboxId://Story/Voyage.png" and panel.Fill.Icon=="sandboxId://Story/Flow.png")
    assert(panel.Tip.Icon=="sandboxId://Story/Polaris.png" and panel.Mist.Icon=="sandboxId://Story/Veil.png")
    assert(panel.Retry.Icon=="sandboxId://Story/ArtEnter.png" and panel.Return.Icon=="sandboxId://Story/Royal.png")
    assert(loadUI.root.Progress.Title=="正在加载   99%" and loadUI.root.Hint.Title==firstHint)
    assert(loadUI.root.Tip.Position.x==216+loadUI.fill.Size.x)
    hud.Viewport.Size=Vector2.new(1280,720)
    assert(requests[lastPath]==1 and requests["sandboxId://Battle/Combat/FrostShot_1.png"]==1)
    assert(not requests["sandboxId://Battle/Troops/U4Body_1.png"])
    loadUI.cancel.Click.fire()
    assert(entry.Visible and not loading and not loadUI.root.Visible)
    local stale=callbacks[1]
    requestLoad(false)
    local resumed=loading
    for n=1,20 do run.RenderStepped.frame(0.05) end
    stale(idlePath,1)
    run.RenderStepped.frame(.1)
    assert(resumed.done==1999 and not active,"stale callback bypassed gate")
    callbacks[#callbacks](idlePath,1)
    cache[idlePath]=1 holdAsset=nil
    finishLoading()
    assert(active and tick==0 and not loadUI.root.Visible and field.Visible and not hud.Exit.Visible and not hud.Pill and duel.Sea.RenderIndex==0)
    -- 取消后重新进入，前一轮已经取回但还没绘制的帧仍需预绘。
    assert(#resumed.warm==2071 and resumed.frame==2071)
    assert(resumed.castCount==513 and #resumed.castSteps==24)
    for f,step in ipairs(resumed.castSteps) do
        local seen={}
        for _,it in ipairs(step) do assert(it.step==f and loadUI.castSeen[it.image]) seen[it.image]=true end
        for _,a in ipairs(party) do
            assert(seen[a.ult.body[f]] and (not a.ult.weapon or seen[a.ult.weapon[f]]))
        end
    end
    local paths,unique={},0
    for _,item in ipairs(resumed.warm) do
        assert(not loadUI.undrawn[item.path])
        if paths[item.path] then
            assert(item.image.Name:sub(1,4)=="Wave" and paths[item.path]==1)
        else unique=unique+1 end
        paths[item.path]=(paths[item.path] or 0)+1
    end
    assert(unique==1999)
    for _,suffix in ipairs({"CutIn/Kaeya_3","CutIn/U7_2","CutIn/Cryo_1","CutIn/Anemo_1","Ultimate/KaeyaBody_24","Ultimate/KaeyaWeapon_24","Ultimate/KaeyaFront_9","Ultimate/DownpourFX_9","Ultimate/LanternFX_9","Ultimate/Bolt_1","Auras/Orbit_2","Auras/WardShell_2","Combat/MendHit_10","Combat/FrostShot_8","Pets/PaimonFX_24"}) do
        assert(paths["sandboxId://Battle/"..suffix..".png"],suffix)
    end
    home()
    requestLoad(false)
    local cached=loading
    finishLoading()
    assert(cached.hits==2000 and #cached.warm==0 and not cached.frame and tick==0)
    for path in pairs(paths) do assert(requests[path]==(path==idlePath and 2 or 1),path) end
    home()
    local missing="sandboxId://Battle/Ultimate/KaeyaFront_9.png"
    cache[missing]=nil
    holdAsset=missing
    requestLoad(false)
    local partial=loading
    for i=1,15 do run.RenderStepped.frame(.05) end
    assert(partial.done==1999 and not active and partial.hits==1999 and #partial.warm==1)
    cache[missing]=1 holdAsset=nil
    callbacks[#callbacks](missing,1)
    run.RenderStepped.frame(.05)
    run.RenderStepped.frame(.05)
    assert(partial.frame==1 and party[1].ult.front[9].Visible and not active)
    finishLoading()
    assert(not party[1].ult.front[9].Visible and requests[missing]==2 and tick==0)
    home()
    failAsset=lastPath
    cache[lastPath]=nil
    requestLoad(false)
    for i=1,58 do run.RenderStepped.frame(.05) end
    assert(loading.failed and not active and loadUI.retry.Visible and not loadUI.back.Visible and requests[lastPath]==4)
    failAsset=nil
    assert(loadUI.root.Hint.Title:find("加载失败") and loadUI.root.Progress.Title:find("加载中断"))
    loadUI.again.Click.fire()
    assert(not loadUI.root.Hint.Title:find("加载失败") and not loadUI.back.Visible)
    finishLoading()
    assert(active and requests[lastPath]==5 and tick==0)
    home()
    requestLoad(true)
    assert(#loading.list==433)
    for _,item in ipairs(loading.list) do assert(not item.path:find("Combat/")) end
    finishLoading()
    assert(active and showcase and requests[idlePath]==2)
    home()
    -- 旧接口不返回本地资源状态时，必须核对原图尺寸，拒绝占位图。
    unsupported=true
    requestLoad(true)
    run.RenderStepped.frame(.05)
    assert(#loading.pending==16)
    local first=loading.pending[1]
    first.probe.ResourceSize=Vector2.new(2,2)
    run.RenderStepped.frame(.1)
    assert(loading.done==0)
    first.probe.ResourceSize=Vector2.new(first.w,first.h)
    run.RenderStepped.frame(.1)
    assert(loading.done==1)
    loadUI.cancel.Click.fire()
    unsupported=false
    testLineup({3,6,7,4})
    requestLoad(false)
    local ward=false
    for _,item in ipairs(loading.list) do
      assert(not item.path:find("Kaeya") and not item.path:find("Barbara") and not item.path:find("Amber") and not item.path:find("Lisa"))
      if item.path:find("FrostShot") then ward=true end
    end
    assert(ward)
    loadUI.cancel.Click.fire()
    testLineup({0,0,0,0})
end
 testLineup=function(ids) lineup=ids enemyLineup=defaultEnemies equip() end
testPets=function()
    local initial=petLineup
    -- 双侧对称，tick 0 时发出支援并且恰好结算一次。结束前不得积累攻速、能量和 CD。
    if sampleLevel==1 then
        local function open()
            requestLoad(false)
            finishLoading(true)
            assert(active and tick==0 and combat.opening and not clock.Visible and not clockPlate.Visible)
            assert(combat.skip.Visible and not combat.queue)
        end
        local function frozen()
            assert(tick==0 and clock.Title=="01:00" and not clock.Visible)
            for _,a in ipairs(party) do assert(not a.motion and a.energy==0 and a.progress==0) end
        end
        local pet=initial[1]
        petLineup={[1]=pet,[-1]=pet}
        randomState=sampleSeed
        open()
        assert(#combat.opening==2)
        local base1,base2=party[1].charge,party[5].charge
        for j=1,18 do run.RenderStepped.frame(.05) frozen() end
        assert(field.SupportLeftTitle.Visible and field.SupportRightTitle.Visible)
        assert(field.SupportLeftTitle.Title=="派蒙 · 最佳伙伴" and field.SupportRightTitle.Title=="派蒙 · 最佳伙伴")
        assert(field.PetLeft.Scale.x>1 and field.PetRight.Scale.x< -1)
        assert(field.SupportLeftSpark1_1.Visible and field.SupportRightSpark5_1.Visible)
        assert(party[1].charge==base1 and party[5].charge==base2)
        run.RenderStepped.frame(.05) frozen()
        assert(combat.opening.applied)
        assert(math.abs(party[1].charge-base1-.05)<.00001 and math.abs(party[5].charge-base2-.05)<.00001)
        for j=20,39 do run.RenderStepped.frame(.05) frozen() end
        run.RenderStepped.frame(.05)
        assert(not combat.opening and tick==0 and clock.Visible and clockPlate.Visible)
        assert(field.PetLeft.Scale.x==1 and field.PetRight.Scale.x==-1)
        assert(field.PetLeft.Position.x+field.PetRight.Position.x==1280)
        for key,q in pairs(field) do if key:match("^Support") then assert(not q.Visible,key) end end
        run.RenderStepped.frame(.05)
        assert(tick==1 and party[1].progress==party[1].tempo)
        combat.skipToEnd()
        local normal=testControls.finalState()
        for _,n in ipairs({1,24}) do
            randomState=sampleSeed
            open()
            for j=1,n do run.RenderStepped.frame(.05) end
            combat.skipToEnd()
            assert(not combat.opening and testControls.finalState()==normal,"support skipped incorrectly")
        end
        petLineup={[-1]=pet}
        open()
        speed.Click.fire()
        for j=1,19 do run.RenderStepped.frame(.05) frozen() end
        assert(#combat.opening==1 and combat.opening[1].side==-1 and not field.PetLeft.Visible)
        run.RenderStepped.frame(.05)
        assert(tick==0 and not combat.opening and clock.Visible)
        assert(party[1].charge==base1 and math.abs(party[5].charge-base2-.05)<.00001)
        home()
        petLineup={}
        requestLoad(false) finishLoading(true)
        assert(not combat.opening and tick==0 and clock.Visible)
        home()
        petLineup={[1]={name="样例",rarity="R",level=1,skill="spring"},[-1]=pet}
        open()
        party[1].hp=math.floor(party[1].max*.5)
        local hp=party[1].hp
        for j=1,20 do run.RenderStepped.frame(.05) frozen() end
        assert(party[1].hp==hp+round(party[1].max*.08) and activePets[1].due==160)
        home()
        assert(not combat.opening and not field.SupportLeftTitle.Visible and not field.SupportRightTitle.Visible)
    end
    petLineup={[1]={name="样例",rarity="R",level=1,skill="spring"},[-1]={name="派蒙",rarity="SR",level=51,skill="resonance"}}
    enterTest()
    local left,right=party[1],party[5]
    local function quiet()
        for _,a in ipairs(party) do a.progress=-1000000 a.energy=0 a.charge=0 end
    end
    assert(#party==8 and #activePets==1 and activePets[1].due==160)
    assert(math.abs(right.charge-1.275)<0.00001 and left.charge==.81)
    quiet()
    local hp=math.floor(left.max/2)
    left.hp=hp
    party[2].hp=0
    right.hp=1
    for i=1,159 do step() end
    assert(left.hp==hp and right.hp==1)
    step()
    assert(left.hp==hp+round(left.max*0.08) and right.hp==1 and party[2].hp==0)
    assert(activePets[1].due==320)
    left.hp=left.max
    speed.Click.fire()
    for i=1,80 do run.RenderStepped.frame(0.05) end
    assert(tick==320 and activePets[1].due==320)
    left.hp=hp step()
    assert(left.hp==hp+round(left.max*0.08) and activePets[1].due==481)
    enterTest()
    assert(tick==0 and activePets[1].due==160 and math.abs(right.charge-1.275)<0.00001)
    petLineup={[1]={name="派蒙",rarity="SR",level=1,skill="resonance"},[-1]={name="样例",rarity="R",level=51,skill="spring"}}
    enterTest()
    assert(right.charge==1.20 and math.abs(left.charge-.86)<0.00001)
    quiet()
    right.hp=1
    tick=159 step()
    assert(right.hp==1+round(right.max*0.12))
    petLineup={}
    enterTest()
    assert(#activePets==0 and left.charge==.81 and right.charge==1.20)
    assert(not field.PetLeft.Visible and not field.PetRight.Visible and #buildPlan(false)==1928)
    petLineup={[1]=initial[1],[-1]=initial[1]}
    enterTest()
    assert(field.PetLeft.Visible and field.PetRight.Visible and field.PetRight.Scale.x==-1)
    assert(field.PetLeft.Idle1.Icon==field.PetRight.Idle1.Icon and #buildPlan(false)==2000)
    for j=1,48 do
        for _,prefix in ipairs({"Idle","Stars"}) do
            local key=prefix..(prefix=="Idle" and j or math.ceil(j/2))
            local l,r=field.PetLeft[key],field.PetRight[key]
            assert(l~=r and l.Icon==r.Icon and loadUI.castSeen[l].pet and loadUI.castSeen[r].pet)
        end
    end
    renderPets(0)
    local right=field.PetRight
    local seen=loadUI.castSeen[right.Idle3]
    local sizedBefore=seen.sized
    seen.sized=true
    right.Idle3.ResourceSize=Vector2.new(0,0)
    renderPets(2/24)
    assert(right.Idle1.Visible and right.Stars1.Visible and not right.Idle3.Visible and field.PetLeft.Idle3.Visible)
    right.Idle3.ResourceSize=Vector2.new(256,256)
    renderPets(2/24)
    assert(right.Idle3.Visible and right.Stars2.Visible and not right.Idle1.Visible)
    seen.sized=sizedBefore
    right.Idle3.ResourceSize=nil
    renderPets(0)
    petLineup=initial
    enterTest()
    assert(initial[1].rarity=="SR" and field.PetLeft.Visible and not field.PetRight.Visible)
    assert(initial[1].level==1 and initial[1].name=="派蒙" and petSkills[initial[1].skill].name=="最佳伙伴")
    assert(not initial[-1] and #activePets==0 and field.PetLeft.Visible and not field.PetRight.Visible)
    for _,a in ipairs(party) do
        assert(math.abs(a.charge-attributes(roster[a.id],level).charge-(a.side==1 and .05 or 0))<.00001)
    end
    local view=field.PetLeft
    for f=1,48 do
        renderPets((f-1)/24,false)
        local fx=math.ceil(f/2)
        assert(view["Idle"..f].Size.x==view.Size.x and view["Stars"..fx].Size.y==view.Size.y)
        assert(view["Idle"..f].Visible and view["Idle"..f].Icon=="sandboxId://Battle/Pets/PaimonIdle_"..f..".png")
        assert(view["Stars"..fx].Visible and view["Stars"..fx].Icon=="sandboxId://Battle/Pets/PaimonFX_"..fx..".png")
    end
    renderPets(0)
    assert(view.Stars1.Visible)
    home()
end
testMirrors=function()
    randomState=sampleSeed
    for _,ids in ipairs({{-1,-2,-3,-4},{1,2,4,5},{3,6,7,4}}) do
        lineup,enemyLineup=ids,ids
        equip()
        enterTest()
        local duplicate={}
        for _,a in ipairs(party) do a.progress=-1000000 a.dodge=0 end
        for i=1,4 do
            local l,r=party[i],party[i+4]
            assert(l.body~=r.body and l.body.Scale.x==-r.body.Scale.x and l.body.Scale.y==1)
            assert(l.body.Scale.x==1)
            assert(l.name==r.name and l.stat.Position.y==l.y-96 and r.stat.Position.y==r.y-96)
            if l.basic then
                assert(r.basic.body[1].Icon==l.basic.body[1].Icon and r.basic.body[1]~=l.basic.body[1])
                assert(l.pose[48].Icon==r.pose[48].Icon and r.pose[48].Icon)
                assert(l.basic.fx[21].Icon==r.basic.fx[21].Icon and r.basic.fx[21].Icon)
                if r.aura then
                    assert(r.aura.Scale.x==-1 and math.abs(r.aura.Position.x+l.aura.Position.x-1280)<=1)
                end
            end
            launch(l) launch(r)
        end
        tick=2
        for _,a in ipairs(party) do
            animate(a) layers(a,a.drawX,a.drawY)
            if a.melee then
                assert(a.motion.dash==3 and a.pose.shown and not a.basic.body.shown)
                assert((a.drawX-a.x)*a.side>0)
            end
        end
        tick=3
        for _,a in ipairs(party) do animate(a) layers(a,a.drawX,a.drawY) end
        renderCombat()
        placeMeters()
        for i=1,4 do
            local l,r=party[i],party[i+4]
            if l.basic then
                local frame=l.melee and 1 or 7
                assert(l.basic.body[frame].Visible and r.basic.body[frame].Visible)
                if r.basic.weapon then assert(r.basic.weapon[frame].Visible) end
                if l.melee then
                    assert(l.drawX==576 and r.drawX==704,"meet before swing")
                    assert(l.drawY==r.drawY)
                end
            end
            if not l.melee then
                local key=element(l,"basic")
                local s,t=getShot(key,l),getShot(key,r)
                assert(t~=s and s.shown and t.shown and t[t.index].Icon==s[s.index].Icon)
                assert(math.abs(l.motion.originX+r.motion.originX-1280)<.001)
                assert(math.abs(t[t.index].Rotation)>90 and math.abs(s[s.index].Rotation)<90)
            end
            assert(r.stat.Position.x==r.body.Position.x and r.stat.Position.y<r.body.Position.y)
        end
        tick=7
        for _,a in ipairs(party) do animate(a) layers(a,a.drawX,a.drawY) end
        renderCombat()
        if ids[1]==-1 then
            assert(bursts.Frost[1][1].Scale.x==1 and bursts.Frost[2][1].Scale.x==-1)
        end
        party[2].drawX,party[2].drawY=party[1].drawX,party[1].drawY
        placeMeters()
        assert(math.abs(party[2].stat.Position.y-party[1].stat.Position.y)>=24)
        home()
    end
    lineup,enemyLineup={0,0,0,0},defaultEnemies
    equip()
end

 do
    local function verifyDemo()
        local g=story.gallery
        local p=g.root.Page
        assert(not p.Playback and not p.SSRTrial and not result.Trial)
        local function moveTo(key)
            for j,r in ipairs(g.rows) do
                if r.key==key then
                    g.pick,g.offset,g.w=j,j,nil
                    for i=1,14 do g.update(.05) end
                    assert(g.current==r and g.idle.owner==r and g.idle.group.Visible)
                    return
                end
            end
            error("Not found "..key)
        end
        g.link.Open.Click.fire()
        moveTo("U1")
        assert(not p.Info.Details.Visible)
        for i=1,8 do
            moveTo(artNames[i])
            assert(p.Info.Details.Visible==(i<=4))
            assert(g.idle.row and g.idle.pose.shown)
            local t=g.idle.seconds
            for j=1,36 do g.update(.04) end
            assert(g.idle.seconds~=t and g.idle.group.Visible)
        end
        g.root.Back.Click.fire()
        g.lastHero="Kaeya"
    end

    local function verifySSR()
        if sampleLevel==1 then verifyDemo() end
        local prev=level
        level=sampleLevel
        lineup,enemyLineup={-5,-6,-7,-8},{-5,-6,-7,-8}
        equip()
        enterTest()
        for i,a in ipairs(party) do
            assert(a.ssr and #a.pose==4 and #a.basic.body==4 and #a.ult.body==8 and #a.ult.fx==4)
            assert(a.facing==(i<=4 and 1 or -1) and #a.cut.face==3)
            assert(a.ult.body[8].Icon:find(artNames[a.art].."Body_8.png",1,true))
            a.hp=a.max
            a.energy,a.progress,a.crit,a.dodge=a.cost,0,0,0
        end
        run.RenderStepped.frame(.05)
        assert(combat.queue and #combat.queue==8)
        for j=1,176 do
            assert(tick==1)
            run.RenderStepped.frame(.05)
        end
        assert(not combat.queue)
        for j=1,7 do run.RenderStepped.frame(.05) end
        assert(party[1].infusion==tick+80 and party[2].fieldAt==tick and party[3].eye==party[5])
        assert(party[4].fieldAt==tick and #combat.events==6)
        local function event(k)
            for _,v in ipairs(combat.events) do if v.actor.side==1 and v.kind==k then return v end end
        end
        assert(event("vortex").absorbed=="火" and event("breeze").index==2 and event("sparks").index==2)
        for i=1,85 do run.RenderStepped.frame(.05) end
        assert(not event("vortex") and not event("breeze") and not event("sparks"))
        home()
        -- 独立核对跨路染色、全场同轮命中、阵亡目标转移和单目标不重复受伤。
        lineup,enemyLineup={-5,-6,-7,-8},{-1,-2,-3,-4}
        equip()
        enterTest()
        do
            local v=party[3]
            for _,u in ipairs(party) do u.dodge,u.crit=0,0 end
            impact(v,{kind="vortex",victim=party[5]})
            combat.resolve()
            renderCombat()
            for j=5,8 do
                local foe=party[j]
                assert(foe.max-foe.hp==damage(v,foe,j==5 and .30 or .12,false,false))
                assert(combat.sprites["Cyclone3_"..j].pic.Visible)
            end
            hit(party[1],party[6],1)
            combat.resolve()
            assert(event("vortex").absorbed=="火")
            party[5].hp,party[6].hp,party[7].hp=0,0,0
            local last=party[8]
            local hp=last.hp
            tick=tick+12
            combat.advance() combat.resolve()
            assert(hp-last.hp==damage(v,last,.35,false,false))
        end
        home()
        local function runSSR(skip)
            randomState=sampleSeed
            lineup,enemyLineup={-5,-6,-7,-8},{-1,-2,-3,-4}
            equip()
            enterTest()
            if skip then combat.skip.Click.fire() end
            for j=1,2200 do if result.Visible then break end run.RenderStepped.frame(.05) end
            assert(result.Visible)
            local summary=tostring(tick)
            for _,a in ipairs(party) do summary=summary.."|"..a.hp.."|"..a.energy end
            home()
            return summary
        end
        local function liyue(skip)
            randomState=sampleSeed
            lineup,enemyLineup={-9,-10,-11,-12},{-13,-14,-15,-16}
            equip()
            enterTest()
            for i,a in ipairs(party) do
                assert(a.lines.Voice.key==artNames[a.art].."_Voice")
                assert(a.lines.VoiceFast.key==artNames[a.art].."_VoiceFast")
                assert(a.compact and a.ssr==(i>4) and a.art==8+i)
                assert(#a.pose==4 and #a.basic.body==4 and #a.ult.body==8 and #a.ult.fx==4)
                assert(a.cut and #a.cut.face==3 and a.facing==(i<=4 and 1 or -1))
                a.energy,a.dodge,a.crit=a.cost,0,0
            end
            run.RenderStepped.frame(.05)
            assert(combat.queue and #combat.queue==8)
            if skip then combat.skip.Click.fire() end
            local seen=false
            for j=1,3100 do
                if result.Visible then break end
                run.RenderStepped.frame(.05)
                if tick==8 and not seen then
                    assert(party[1].swordsUntil>tick and party[2].fieldAt and party[7].maskUntil>tick)
                    assert(party[1].stoneUntil>tick and party[4].stoneUntil>tick)
                    for i=1,4 do
                        local a=party[i]
                        assert(a.pose[a.pose.index].Grayed and not a.stat.Grayed and not a.life.Grayed)
                        assert(not party[i+4].pose[party[i+4].pose.index].Grayed)
                    end
                    seen=true
                end
            end
            assert(result.Visible and (skip or seen))
            local digest=tostring(tick)
            for _,a in ipairs(party) do digest=digest.."|"..a.hp.."|"..a.energy end
            home()
            return digest
        end
        do
            lineup,enemyLineup={-9,-10,-11,-12},{-13,-14,-15,-16}
            equip() enterTest()
            for _,a in ipairs(party) do a.crit,a.dodge=0,0 end
            local x,w,n,y,z,h,m,k=party[1],party[2],party[3],party[4],party[5],party[6],party[7],party[8]
            local function cast(a,b,kind)
                impact(a,{victim=b,kind=kind or a.kind})
                combat.resolve()
            end
            cast(x,z)
            cast(w,z,"basic")
            assert(x.rainCharges==5)
            cast(n,z,"basic")
            assert(x.rainCharges==5)
            cast(m,x)
            m.hp=1
            cast(m,x,"basic")
            assert(m.hp==1)
            h.hp=round(h.max*.25)
            local hp=h.hp
            cast(h,x)
            assert(h.hp==hp+2*round(h.max*.07*1.4))
            n.hp=round(n.max*.20)
            hp=n.hp
            cast(y,z)
            assert(n.hp==hp+round(y.max*.07))
            cast(n,z)
            z.hp=0
            local hp2=h.hp
            tick=tick+3
            combat.advance() combat.resolve()
            assert(h.hp<hp2)
            home()
        end
        do
            lineup,enemyLineup={-1,-2,1,-4},{-13,-14,-15,-16}
            equip() enterTest()
            for _,a in ipairs(party) do a.crit,a.dodge=0,0 end
            local attacker,idle,z=party[1],party[3],party[5]
            launch(attacker)
            tick=tick+4
            animate(attacker)
            layers(attacker,attacker.drawX,attacker.drawY)
            impact(z,{victim=attacker,kind="meteor"})
            combat.resolve()
            run.RenderStepped.frame(.05)
            local body=attacker.basic.body[attacker.basic.body.index]
            local weapon=attacker.basic.weapon[attacker.basic.weapon.index]
            local pose,prop=idle.pose[idle.pose.index],idle.prop[idle.prop.index]
            assert(not attacker.basic.fx[attacker.basic.fx.index].Grayed)
            while tick<attacker.stoneUntil do
                for _,pic in ipairs({body,weapon,pose,prop}) do
                    assert(pic.Visible and pic.Grayed,"Stone must hold the exact frame in grayscale")
                end
                run.RenderStepped.frame(.05)
            end
            for _,pic in ipairs({body,weapon,pose,prop}) do assert(not pic.Grayed) end
            impact(z,{victim=attacker,kind="meteor"})
            combat.resolve()
            run.RenderStepped.frame(.05)
            local frozen=idle.pose[idle.pose.index]
            assert(frozen.Grayed)
            home()
            assert(not frozen.Grayed,"Stone leaked into cached roster")
        end
        local played=liyue(false)
        assert(played==liyue(true),"Liyue skip diverged")
        local normal=runSSR(false)
        assert(normal==runSSR(true),"SSR skip diverged")
        if sampleLevel==1 then
            local originalSize=hud.Viewport.Size
            for pass=1,2 do
                local m,l={-5,-6,-7,-8},{-13,-14,-15,-16}
                lineup,enemyLineup=pass==1 and m or l,pass==1 and l or m
                equip() enterTest()
                speed.Click.fire()
                for _,v in ipairs(party) do
                    v.energy,v.progress=v.cost,0
                    for f=1,8 do
                        assert(cache["sandboxId://Battle/Radiance/"..v.kind.."_"..f..".png"]==1)
                        assert(not cache["sandboxId://Battle/Radiance/Bloom"..v.kind.."_"..f..".png"])
                    end
                end
                run.RenderStepped.frame(.025)
                local seen,softened,shaded={},{},{}
                for path in pairs(cache) do
                    assert(not path:match("Radiance/East") and not path:match("Radiance/West") and not path:match("Radiance/Halo"))
                end
                -- 2x 下每 25ms 推进 50ms，八次 1.1 秒时停共 176 次回调。
                for j=1,176 do
                    if j==5 then hud.Viewport.Size=Vector2.new(912,528) end
                    if j==16 then hud.Viewport.Size=Vector2.new(1540,510) end
                    assert(tick==1 and combat.queue and combat.castRate==2)
                    local key=combat.queue[1].kind
                    local filters=0
                    if duel.Sea.FillColor[1]<255 then shaded[key]=true end
                    for _,pic in ipairs(combat.lights) do
                        if pic.BlurFilter then
                            filters=filters+1
                            assert(filters==1 and pic.BlurSigma==4 and cache[pic.Icon]==1)
                            softened[key]=true
                        end
                        assert(pic.Visible and pic.Alpha>0 and pic.Alpha<=1 and pic.RenderIndex<90)
                        local fx=pic.Icon:match("Radiance/(%w+)_%d+")
                        if fx==key then seen[key]=true
                        elseif pic.Icon:match("/Ultimate/") then assert(cache[pic.Icon]==1)
                        else assert(fx=="Ray" or fx=="Star","stale show asset "..pic.Name) end
                    end
                    if pass==2 and j==42 then
                        assert(combat.lens.active and #combat.lights>0)
                        combat.skip.Click.fire()
                        assert(result.Visible)
                        break
                    end
                    run.RenderStepped.frame(.025)
                end
                if pass==1 then
                    for _,a in ipairs(party) do
                        local k=a.kind
                        assert(seen[k] and softened[k] and shaded[k],a.name)
                    end
                end
                assert(not combat.queue)
                if pass==1 then
                    for _,v in ipairs(party) do v.progress,v.charge=-50000,0 end
                    for i=1,280 do run.RenderStepped.frame(.025) end
                end
                assert(not combat.lens.active and combat.lens.zoom==1 and #combat.lights==0,pass.." "..tick.." "..#combat.lights)
                assert(duel.Sea.Scale.x==1 and duel.Sea.FillColor[1]==255)
                assert(field.Position.x==770 and field.Position.y==255 and math.abs(field.Scale.x-510/720)<.0001)
                for k,pic in pairs(field) do
                    if k:match("^Light_") then assert(not pic.Visible,k) end
                end
                home()
            end
            hud.Viewport.Size=originalSize
        end
        level=prev
        testLineup({0,0,0,0})
    end
    testSSR=verifySSR
 end
 testTroopAttack=function(ids)
    randomState=sampleSeed
    testLineup(ids)
    enterTest()
    for _,u in ipairs(party) do u.progress=-1000000 u.dodge=0 end
    for i=1,4 do launch(party[i]) end
    local function check(t,k)
       if not t then return end
       for j=1,#t do assert(t[j].Visible==(k==j),"Wrong layer at "..k.." / "..j) end
    end
    for n=0,20 do
      local time=n<=6 and n/2 or (n<=10 and n-3 or n*7/10)
      tick=math.floor(time)
      remainder=(time-tick)/20
      for i,id in ipairs(ids) do
        local a=party[i]
        local elapsed=a.melee and n<10 and (3+n*.4) or time
        tick=math.floor(elapsed)
        remainder=(elapsed-tick)/20
        layers(a,a.x,a.y)
        check(a.pose,0) check(a.prop,0)
        check(a.basic.body,n+1) check(a.basic.weapon,n+1) check(a.basic.fx,n+1)
        if a.aura then assert(not a.aura.Visible) elseif a.fx then check(a.fx,0) end
        local prefix=id==0 and ("sandboxId://Battle/Combat/"..artNames[i]) or ("sandboxId://Battle/Troops/Basic/U"..id)
        assert(a.basic.body[n+1].Icon==prefix.."Body_"..(n+1)..".png")
        if a.basic.weapon then assert(a.basic.weapon[n+1].Icon==prefix.."Weapon_"..(n+1)..".png") else assert(i==4 and id==0) end
        assert(a.basic.fx[n+1].Icon==prefix.."FX_"..(n+1)..".png")
      end
    end
    remainder=0
    for n=0,14 do
      tick=n
      for i,id in ipairs(ids) do
        local a=party[i]
        animate(a)
        layers(a,a.drawX,a.drawY)
        if n==7 then check(a.basic.body,11) end
        if n==14 then
           check(a.basic.body,0) check(a.basic.weapon,0) check(a.basic.fx,0)
           check(a.pose,1) check(a.prop,1)
        end
      end
      renderCombat()
      for i,id in ipairs(ids) do
        local a=party[i]
        local key=element(a,"basic")
        if not a.melee then
          local t=getShot(key,a)
          assert(t.shown==(n>=3 and n<7),"Flight interval "..key)
          if n==3 then
            check(a.basic.body,7)
            local p=id==0 and heroTips[i] or releaseTips[id]
            assert(a.motion.originX==a.x+p[1]*168/320 and a.motion.originY==a.y+p[2]*168/320)
            assert(t[1].Visible and t[1].Icon=="sandboxId://Battle/Combat/"..key.."Shot_1.png")
            for j=0,7 do
              flight(a,3+j/2)
              check(t,j+1)
            end
          end
        end
        if key and n==7 then
          local v=bursts[key][1]
          check(v,1)
          assert(v[1].Icon=="sandboxId://Battle/Combat/"..key.."Hit_1.png")
        end
        if key and n==14 then check(bursts[key][1],0) end
      end
      if n<7 then assert(party[5].hp==party[5].max) end
      if n==7 then combat.resolve() assert(party[5].hp<party[5].max) end
    end
    enterTest()
    for _,a in ipairs(party) do a.progress=-1000000 a.dodge=0 end
    local caster=party[4]
    if ids[4]==0 then
        party[1].hp=math.floor(party[1].max*.75)
        caster.energy=caster.cost
        launch(caster)
        assert(caster.motion.kind=="heal")
        tick=3 renderCombat()
        assert(not shots.Mend_4 and not shots.Tide_4.shown)
        tick=7 animate(caster) renderCombat()
        assert(bursts.Mend[1].shown and combat.sprites.Song4_1.pic.Visible and combat.sprites.Song4_4.pic.Visible)
        local mage=party[3]
        mage.energy=100 launch(mage)
        tick=14 animate(mage) renderCombat()
        assert(bursts.Volt[1].shown and #combat.events==1 and combat.sprites.Rose3.pic.Visible and combat.sprites.Arc3.pic.Visible)
        combat.resolve()
        local enemy=party[7]
        launch(enemy)
        tick=17 renderCombat()
        assert(shots.Bullet_7.shown and math.abs(shots.Bullet_7[shots.Bullet_7.index].Rotation)>90)
        party[1].dodge=1
        tick=21 animate(enemy) renderCombat()
        assert(not bursts.Bullet[1].shown)
    elseif ids[3]==7 then
        local mage=party[3]
        mage.energy=100 launch(mage)
        tick=3 renderCombat()
        assert(shots.Frost_3.shown)
        tick=7 animate(mage) renderCombat()
        assert(not shots.Frost_3.shown and bursts.Frost[1].shown)
    end
    home()
    for _,t in pairs(shots) do assert(not t.shown) end
    for _,pool in pairs(bursts) do for _,v in ipairs(pool) do assert(not v.shown) end end
 end
 testReserveSkills=function()
    -- 同帧满能时只播放一人，暂停、换人和恢复均不可偷走逻辑时间。
    testLineup({0,0,0,0})
    randomState=sampleSeed
    enterTest()
    do
        local p,q,r=party[1],party[2],party[3]
        p.energy,q.energy=p.cost,q.cost
        p.progress,q.progress=2000-p.tempo,2000-q.tempo
        run.RenderStepped.frame(.05)
        assert(tick==1 and #combat.queue==2)
        local a,b=combat.queue[1],combat.queue[2]
        for _,v in ipairs(party) do
            local marker=combat.sprites["CastTarget"..v.id]
            assert((marker and marker.pic.Visible or false)==combat.inArea(a.kind,a.motion.victim,v),"cast marked wrong target")
        end
        local petFrame=petViews[1].pose.index
        local pose,progress,energy,stamp=r.pose.index,r.progress,r.energy,clock.Title
        assert(a.ult.body.shown and not a.pose.shown and not b.ult.body.shown)
        -- 模拟武器和身体分别晚到。不能提前撤掉旧姿势，也不能错配两个帧号。
        do
            local body,gear=a.ult.body,a.ult.weapon
            local function late(t)
                local path=t[2].Icon
                cache[path]=3
                combat.elapsed=1.1/24 combat.showFrame()
                assert(body[1].Visible and gear[1].Visible and not body[2].Visible and not gear[2].Visible)
                cache[path]=1
                combat.showFrame()
                assert(body[2].Visible and gear[2].Visible and not body[1].Visible and not gear[1].Visible)
                combat.elapsed=0 combat.showFrame()
            end
            late(gear)
            late(body)
            for n=1,24 do
                combat.elapsed=(n-1)*1.1/24 combat.showFrame()
                assert(body[n].Visible and gear[n].Visible and not a.pose.shown)
                local c=a.cut
                assert(c.title.Visible and c.title.Title==a.skill and not field.Stats and c.title.Position.x<560)
                assert(c.title.FontSize==56 and c.slash[1].Size.x>=630)
                local top,low=party[1].barY-12,party[2].y+78
                assert(c.slash[1].Position.y+c.slash[1].Size.y/2<top-25 and low<636)
                assert(c.face[c.face.index].Position.y+c.face[c.face.index].Size.y*c.face[c.face.index].Scale.y/2<top-25)
                assert(c.face.shown and c.face.index==(n<=5 and 1 or n<=18 and 2 or 3))
                assert(c.slash.shown and c.wave.shown and c.wave.index==a.ult.fx.index)
                assert(c.wave[c.wave.index].Icon==a.ult.fx[a.ult.fx.index].Icon)
            end
            combat.elapsed=0 combat.showFrame()
        end
        for i=1,21 do run.RenderStepped.frame(.05) end
        assert(a.ult.body.index==23 and a.ult.weapon.index==23 and a.ult.fx.shown)
        if a.kind=="frost" then
            assert(a.ult.front.shown and a.ult.front.index==a.ult.fx.index)
            assert(a.ult.fx[1].RenderIndex<a.ult.body[1].RenderIndex and a.ult.front[1].RenderIndex>a.ult.body[1].RenderIndex)
        end
        assert(petViews[1].pose.index==petFrame)
        assert(tick==1 and progress==r.progress and energy==r.energy and r.pose.index==pose)
        run.RenderStepped.frame(.05)
        assert(not a.ult.body.shown and b.ult.body.shown and combat.queue[1]==b)
        assert(not a.cut.face.shown and b.cut.face.shown and b.cut.title.Title==b.skill)
        for i=1,22 do run.RenderStepped.frame(.05) end
        assert(p.pose.shown and q.pose.shown and not p.ult.front.shown)
        assert(not combat.queue and not b.ult.body.shown and tick==1 and stamp==clock.Title)
        run.RenderStepped.frame(.05)
        assert(tick==2 and r.progress==progress+r.tempo)
        assert(b.cut.title.Visible and b.cut.face.shown and not combat.sound.locked)
        for i=1,4 do run.RenderStepped.frame(.05) end
        assert(b.cut.title.Visible and b.cut.title.Alpha>0 and b.cut.title.Alpha<1)
        run.RenderStepped.frame(.05)
        assert(not b.cut.title.Visible and not b.cut.face.shown and not b.cut.wave.shown)
        run.RenderStepped.frame(.05)
        assert(p.frostAt==8 and combat.sprites["Blades1_1"].pic.Visible)
        r.energy,r.progress=r.cost,2000-r.tempo
        run.RenderStepped.frame(.05)
        assert(combat.queue[1]==r)
        speed.Click.fire()
        for i=1,21 do run.RenderStepped.frame(.05) end
        assert(combat.queue[1]==r and combat.sound.voice==r.sounds.Burst and r.cut.title.Visible)
        run.RenderStepped.frame(.05)
        assert(not combat.queue and r.cut.title.Visible)
        a.energy,a.progress=a.cost,2000-a.tempo
        run.RenderStepped.frame(.025)
        assert(combat.queue[1]==a and combat.sound.voice==a.sounds.Fast)
        assert(not r.cut.face.shown and a.cut.title.Title==a.skill and a.cut.face.shown)
        home()
        assert(not combat.queue and not r.ult.body.shown and not r.cut.title.Visible and not field.Stats)
        if sampleLevel==1 then
            -- 以相同的战斗状态重放两次，校验不同演出顺序、镜像及八人同帧。
            local first
            for _,seed in ipairs({1,100000}) do
                testLineup({3,4,6,7})
                enterTest()
                combat.showSeed=seed
                for _,v in ipairs(party) do v.energy,v.progress=v.cost,2000-v.tempo end
                run.RenderStepped.frame(.05)
                assert(#combat.queue==8)
                local order,seen="",{}
                for j=1,8 do
                    local v=combat.queue[1]
                    order=order..v.id
                    local c=v.cut
                    assert(c.title.Visible and c.title.Title==v.skill and c.title.Scale.x>0)
                    assert(c.face[1].Visible and c.face[1].Scale.x*v.side>0 and c.slash[1].Scale.x*v.side>0)
                    assert((640-c.title.Position.x)*v.side>80 and not field.Effects)
                    assert(not seen[v] and v.ult.body.shown and v.body.Scale.x==v.side)
                    seen[v]=true
                    for _,unit in ipairs(party) do
                        local cue=combat.sprites["CastTarget"..unit.id]
                        local hit=combat.inArea(v.kind,v.motion.victim,unit)
                        assert((cue and cue.pic.Visible or false)==hit,"cue leaked between casts")
                        if hit and v.kind=="frostgun" then assert(v.ult.fx.shown and unit.side~=v.side) end
                    end
                    for t=1,22 do run.RenderStepped.frame(.05) end
                    assert(not v.ult.body.shown and tick==1)
                end
                if first then assert(first~=order) else first=order end
                assert(not combat.queue)
                home()
            end
        end
    end
    testLineup({1,2,5,7})
    level=sampleLevel
    randomState=sampleSeed
    enterTest()
    local ally,other,gun,mage,foe=party[1],party[2],party[3],party[4],party[5]
    assert(gun.role=="射手" and not gun.melee and mage.role=="护卫" and not mage.melee)
    ally.hp=math.floor(ally.max/3)
    local hp=ally.hp
    gun.energy=100
    launch(gun)
    assert(gun.motion.kind=="pierce" and gun.motion.victim==foe)
    foe.dodge=0
    impact(gun,gun.motion)
    combat.resolve()
    assert(foe.hp<foe.max and ally.hp==hp,"Gun must damage enemy, not heal")
    local main,splash=party[6],party[8]
    mage.crit,main.dodge,splash.dodge=0,0,0
    local amount=round(mage.max*.10)
    local function armor()
        mage.energy=mage.cost
        launch(mage)
        combat.resolve()
        assert(mage.motion.kind=="frostgun" and mage.motion.victim==main and mage.shield==amount)
    end
    armor()
    local initial=foe.hp
    impact(mage,mage.motion)
    combat.resolve()
    assert(main.max-main.hp==damage(mage,main,1.50,false,false))
    assert(splash.max-splash.hp==damage(mage,splash,.70,false,false) and foe.hp==initial)
    assert(ally.shield==0 and ally.hp==hp and mage.shieldUntil==120)
    do
        renderCombat()
        local shell=combat.sprites.Barrier4.pic
        assert(shell.Visible and shell.Position.x==round(mage.drawX) and shell.Size.x>=166)
        assert(not combat.sprites.Barrier1 or not combat.sprites.Barrier1.pic.Visible)
        mage.drawX=mage.drawX+19 renderCombat()
        assert(shell.Position.x==round(mage.drawX))
        mage.drawX=mage.drawX-19
    end
    mage.dodge,foe.crit=0,0
    local dmg=damage(foe,mage,1,false,false)
    hit(foe,mage,1)
    combat.resolve()
    assert(mage.hp==mage.max and mage.shield==amount-dmg and mage.received==0)
    tick=10
    armor()
    assert(mage.shield==amount and mage.shieldUntil==130,"Shield should refresh")
    mage.shield=dmg-3
    hit(foe,mage,1)
    combat.resolve()
    assert(mage.hp==mage.max-3 and mage.shield==0 and mage.received>0,"Only overflow hits HP")
    renderCombat() assert(not combat.sprites.Barrier4.pic.Visible)
    armor()
    for _,u in ipairs(party) do u.progress=-1000000 u.motion=nil end
    tick=129
    step()
    assert(mage.shield==amount)
    renderCombat() assert(combat.sprites.Barrier4.pic.Visible)
    step()
    renderCombat() assert(mage.shield==0 and not combat.sprites.Barrier4.pic.Visible,"Expiry")
    armor()
    enterTest()
    assert(mage.shield==0 and mage.shieldUntil==0,"Restart clears shields")
    home()
-- 用实际战斗脚本比对降速版测算表。固定血量、无宠物和受击回能，排除阵容差异。
local function testSkillTiming()
    local expected={
        {-5,71,80,36,177,363,543,729,909,1095},
        {-6,73,110,38,204,418,638,857,1076},
        {-7,100,120,56,267,538,807,1078},
        {-8,62,95,34,320,640,960},
        {-1,76,85,41,244,504,744,1004},
        {-2,96,90,51,183,366,549,737,924,1112},
        {-3,58,100,31,290,594,904},
        {-4,69,95,35,174,348,522,696,870,1044},
        {1,62,90,32,200,395,595,795,995,1195},
        {2,77,75,42,262,524,786,1046},
        {3,88,75,45,148,303,462,621,780,939,1098},
        {4,101,80,55,211,423,641,859,1077},
        {5,88,95,48,257,530,803,1076},
        {6,90,75,48,198,396,594,792,990,1188},
        {7,56,90,28,222,447,672,897,1115},
    }
    local pets=petLineup
    petLineup={}
    randomState=sampleSeed
    for _,row in ipairs(expected) do
        testLineup({row[1],0,0,0})
        start()
        local actor=party[1]
        assert(actor.tempo==row[2] and actor.cost==row[3])
        local actions,casts=0,0
        for t=1,1200 do
            for _,a in ipairs(party) do
                if a~=actor then a.progress=-1000000 a.charge=0 end
                a.hp=a.max
            end
            step()
            local m=actor.motion
            if m and m.start==t then
                if m.kind=="basic" then
                    actions=actions+1
                    assert(t==math.ceil((actions+casts)*2000/row[2]),actor.name.." cadence")
                else
                    assert(actor.energy==0 and m.kind==actor.kind)
                    casts=casts+1
                    assert(row[4+casts]==t,actor.name.." skill at "..t)
                end
            end
        end
        assert(actions==row[4] and casts==#row-4,actor.name.." 60s")
        home()
    end
    petLineup=pets
end
local function testSkillRules()
    local function reset(ids)
        testLineup(ids)
        enterTest()
        for _,a in ipairs(party) do
            a.dodge,a.crit,a.progress=0,0,-1000000
        end
        tick=1
    end
    local function cast(a,b)
        impact(a,{kind=a.kind,victim=b})
        combat.resolve()
    end
    reset({0,0,0,0})
    local k,a,l,h,x,y,z,w=table.unpack(party)
    do
        combat.clearNotices()
        local function find(title)
            local q
            for key,v in pairs(field) do
                if key:match("^StatusFloat") and v.Visible and v.Title==title then
                    assert(not q,"duplicate notice")
                    q=v
                end
            end
            return q
        end
        x.dodge=1
        hit(k,x,.1,"meteor") combat.resolve() renderCombat()
        assert(not find("石化"))
        x.dodge=0
        hit(k,x,.1,"meteor") hit(l,x,.1,"rose")
        combat.resolve() renderCombat()
        local frozen,broken=find("石化"),find("防御降低")
        assert(frozen and broken and frozen.Position.x==x.barX and frozen.Alpha==1)
        assert(math.abs(frozen.Position.y-broken.Position.y)>=31)
        local y0=frozen.Position.y
        tick=15
        combat.drawNotices(tick)
        assert(frozen.Alpha>0 and frozen.Alpha<1 and frozen.Position.y<y0)
        tick=22
        combat.drawNotices(tick)
        assert(not frozen.Visible and not broken.Visible)
        combat.record(y).armor=true combat.resolve() renderCombat()
        assert(find("防御提升").Position.x==y.barX)
        combat.record(y).armor=true combat.resolve() renderCombat()
        assert(find("防御提升"))
        y.hp=0 renderCombat()
        assert(not find("防御提升"))
        combat.skipping=true combat.notice(k,"石化","bad") combat.skipping=false
        combat.drawNotices(tick)
        assert(not find("石化"))
        reset({0,0,0,0})
    end
    do
        -- 不等待攻速读条，三种能量来源在本步统一判定，已出手普攻只结算一次。
        k.energy=k.cost-.1
        a.energy=a.cost-1
        l.energy=l.cost-1
        launch(a)
        local saved=a.motion
        launch(l)
        l.motion.start=tick-l.motion.half+1
        combat.record(a).damage=math.floor(a.max*.1)
        step()
        for _,u in ipairs({k,a,l}) do assert(u.motion.start==tick and u.motion.kind==u.kind and u.energy==0) end
        assert(a.motion.resume==saved and not l.motion.resume)
        for i=1,14 do step() end
        assert(a.motion==saved and tick-saved.start==1)
        local energy=a.energy
        for i=1,7 do step() end
        assert(math.abs(a.energy-energy-a.charge*(5+7*.25))<.00001)
    end
    reset({0,0,0,0})
    h.energy=h.cost
    launch(h)
    assert(h.energy==0 and h.motion.kind=="heal","full HP auto heal")
    h.energy=h.cost
    k.hp=math.floor(k.max*.6)
    a.hp=math.floor(a.max*.7)
    local hk,ha=k.hp,a.hp
    launch(h)
    assert(h.energy==0 and h.motion.kind=="heal")
    cast(h,k)
    local amount=round(h.max*18.0/100)
    assert(k.hp==hk+amount and a.hp==ha+amount and l.hp==l.max)
    cast(k,x)
    cast(a,y)
    cast(l,x)
    assert(x.shredUntil==81 and x.hp<x.max and y.hp<y.max and z.hp==z.max and w.hp<w.max)
    assert(#combat.events==3 and k.guard==0)
    a.rainAt,a.rainLane=tick,0
    tick=4 renderCombat()
    -- 同一对阵位的前后遮挡随脚底变化，和角色左右朝向无关。
    do
        local back=combat.sprites.Orbit1.pic
        local front=combat.sprites.Orbit1Front.pic
        assert(back.RenderIndex<k.body.RenderIndex and front.RenderIndex>k.body.RenderIndex)
        assert(back.Position.y+back.Size.y/2==front.Position.y-front.Size.y/2 and front.Alpha==back.Alpha)
        assert(front.Position.x==back.Position.x and front.Size.x==back.Size.x)
        local prev=x.drawY
        x.drawY=k.drawY+15 renderCombat()
        assert(front.RenderIndex<x.body.RenderIndex and k.stat.RenderIndex>x.body.RenderIndex+4)
        x.drawY=k.drawY-15 renderCombat()
        assert(x.body.RenderIndex+4<back.RenderIndex)
        x.drawY=prev
        local blade=combat.sprites.Blades1_1.pic
        renderCombat()
        local z=blade.RenderIndex
        combat.spellEffects(k,tick+15)
        assert((z-k.body.RenderIndex)*(blade.RenderIndex-k.body.RenderIndex)<0)
        renderCombat()
    end
    -- 选择优先级只看阵位和战斗状态，绝不依赖渲染顺序。
    do
        local g,hp1,hp2,hp3,hp4=x.guard,x.hp,y.hp,z.hp,w.hp
        x.hp,y.hp,z.hp,w.hp=x.max,y.max,z.max,1
        assert(target(k,false)==x and target(a,false)==y)
        assert(target(k,false,"snipe")==w and target(k,false,"feather")==x)
        x.guard=tick+60
        assert(target(a,false,"snipe")==x and target(a,false,"feather")==x)
        assert(combat.inArea("frost",x,y) and not combat.inArea("frost",x,z))
        assert(combat.inArea("rain",x,z) and not combat.inArea("rain",x,y))
        x.guard,x.hp,y.hp,z.hp,w.hp=g,hp1,hp2,hp3,hp4
    end
    assert(combat.sprites.Orbit1.pic.Size.x>=230 and combat.sprites.Blades1_1.pic.Size.x>=100)
    assert(combat.sprites.Impact1_5.pic.Visible and combat.sprites.Impact1_6.pic.Visible and combat.sprites.Shred5.pic.Visible)
    assert(not combat.sprites.Impact1_7 or not combat.sprites.Impact1_7.pic.Visible)
    assert(combat.sprites.Blades1_1.pic.Visible and combat.sprites.Rose3.pic.Visible and combat.sprites.Rain2_6.pic.Visible)
    local frost,rain,rose=combat.events[1],combat.events[2],combat.events[3]
    for t=2,141 do tick=t combat.advance() combat.resolve() end
    assert(frost.index==9 and rain.index==6 and rose.index==7 and #combat.events==0)
    assert(z.hp<z.max and w.shredUntil>0)
    reset({1,2,3,4})
    cast(k,x)
    assert(k.guard==51 and target(y,false)==k)
    cast(a,y)
    assert(a.armorUntil==81)
    renderCombat()
    assert(combat.sprites.Guard1.pic.Visible and combat.sprites.Armor2.pic.Visible)
    local before=x.hp
    cast(l,x)
    for t=2,9 do tick=t combat.advance() combat.resolve() end
    assert(before-x.hp==damage(l,x,.65,false,false)+damage(l,x,.72,false,false)+damage(l,x,.93,false,false))
    w.hp=math.floor(w.max*.5)
    w.dodge=1
    h.energy=h.cost
    launch(h)
    assert(h.motion.victim==w)
    before=w.hp
    cast(h,w)
    assert(before-w.hp==damage(h,w,2.75,false,false))
    reset({5,6,7,4})
    before=x.hp
    cast(k,x)
    assert(before-x.hp==damage(k,x,3.15,false,false,x.def*.75))
    a.energy=a.cost
    launch(a)
    assert(a.motion.victim==y)
    cast(a,y)
    for t=2,9 do tick=t combat.advance() combat.resolve() end
    assert(y.max-y.hp==damage(a,y,1.05,false,false)+damage(a,y,1.35,false,false))
    -- 同一步旧盾抵伤，新盾下步才生效，治疗可救下致命目标。
    k.hp=1
    local d=damage(x,k,1,false,false)
    hit(x,k,1)
    combat.heal(k,d)
    combat.record(k).shield=round(k.max*.10)
    combat.resolve()
    assert(k.hp==1 and k.shield>0)
    reset({0,0,0,0})
    for _,v in ipairs(party) do v.hp=0 end
    k.hp,x.hp=1,1
    k.progress,x.progress=2000-k.tempo,2000-x.tempo
    for j=1,8 do step() end
    assert(k.hp==0 and x.hp==0 and result.Verdict.Title=="平局","equal time KO")
    home()
end
    if sampleLevel==1 then testSkillTiming() end
    testSkillRules()
end
-- 直接测试同一脚本的计算函数，额外检查技能与暴击不会穿透防御。
local attacker={atk=100,critDmg=2}
local defender={def=100}
assert(damage(attacker,defender,1,false,false)==50,"Equal attack and defense")
assert(damage(attacker,defender,3,true,false)==300,"Skill and crit order")
assert(damage(attacker,defender,1,false,true)==33,"Temporary guard")
assert(damage(attacker,{def=10000},1,false,false)==20,"Defense cap")
assert(damage({atk=1},{def=10000},1,false,false)==1,"Minimum hit")
for role,base in pairs(classStats) do
    local r={"test",role,"R","","","标准"}
    local sr={"test",role,"SR","","","标准"}
    local a,b=attributes(r,1),attributes(sr,1)
    for _,k in ipairs({"max","atk","def"}) do
        assert(a[k]==base[k] and b[k]==math.floor(a[k]*106/100+.5),role.." grade "..k)
    end
    for _,k in ipairs({"speed","crit","critDmg","charge","dodge"}) do
        assert(a[k]==b[k] and b[k]==base[k]/100,role.." secondary "..k)
    end
end
for _,list in ipairs({heroes,soldiers}) do
    for _,s in ipairs(list) do
        local a,b=attributes(s,1),attributes(s,100000)
        for _,k in ipairs({"max","atk","def"}) do
            assert(b[k]==math.floor(a[k]*(1+99999*.02)^1.5+.5),s[1].." growth "..k)
        end
        for _,k in ipairs({"speed","crit","critDmg","charge","dodge"}) do
            assert(a[k]==b[k],s[1].." fixed "..k)
        end
    end
end
specialties.test={speed=900,crit=100,critDmg=600,charge=900,dodge=100}
local caps=attributes({"test","战士","R","","","test"},1)
specialties.test=nil
assert(caps.speed==3 and caps.crit==0.8 and caps.critDmg==3.5 and caps.charge==2.5 and caps.dodge==0.4)
end
local hud=root.CoastHUD
local field=hud.Duel.Field
local result=hud.Duel.Result
local function click(button)
  assert(button.Click and button.Click.fire,"Unbound button")()
  drainLoad()
end
local function begin()
  randomState=sampleSeed
  actors.setTestLevel(sampleLevel)
  testControls.direct() drainLoad()
  for _,k in ipairs({"Stats","Score","Blue","Red","Effects","Pause","Back","Info","Feed"}) do assert(not field[k],k) end
  assert(not hud.Exit.Visible and hud.Duel.Clock.Visible and hud.Duel.Speed.Visible)
  assert(not hud.Duel.Sheet and not hud.Duel.Shade.Visible and hud.Duel.Skip.Visible and not hud.ReturnTarget.Visible)
  local units={"凯亚 · 战士","安柏 · 射手","丽莎 · 法师","芭芭拉 · 辅助",
               "西风骑士 · 护卫","千岩军 · 战士","女警卫 · 射手","冰铳重卫士 · 护卫"}
  for i,unit in ipairs(units) do
    assert(actors[i].name.." · "..actors[i].role==unit,"Actor class "..i)
    assert(not field["State"..i].NameTag and not field["Pop"..i] and not field.Feed and not field.Info)
  end
  local factor=(1+(sampleLevel-1)*0.02)^1.5
  local expected={
    {"SR",1442,94,83,0.76,"8%","160%","86%","3%"},
    {"SR",1018,95,46,0.96,"18%","165%","110%","10%"},
    {"SR",848,141,34,0.58,"12%","175%","94%","4%"},
    {"SR",1039,87,56,0.69,"5%","150%","144%","6%"},
    {"R",1600,68,108,0.62,"4%","150%","120%","2%"},
    {"R",1340,91,76,0.77,"9%","160%","68%","3%"},
    {"R",930,96,42,0.88,"18%","175%","80%","8%"},
    {"R",1540,78,96,0.56,"6%","150%","111%","1%"},
  }
  for i,row in ipairs(expected) do
    assert(actors.getRarity(i)==row[1],"Rarity "..i)
    local a=actors[i]
    local function pct(v) return math.floor(v*100+.5).."%" end
    local values={a.max,a.atk,a.def,a.speed,pct(a.crit),pct(a.critDmg),pct(a.charge),pct(a.dodge)}
    for j=1,8 do
      local v=values[j]
      if j<=3 then assert(tonumber(v)==math.floor(row[j+1]*factor+0.5))
      elseif j==4 then assert(tonumber(v)==row[j+1])
      else assert(v==row[j+1]) end
    end
  end
end
local function frame(n)
  for i=1,n do run.RenderStepped.frame(0.05) end
end
local function snapshot()
  local lines={}
  for i=1,8 do
    local state=field["State"..i]
    local hp,mp=state.HP,state.MP
    local alive=state.Visible
    if i<=4 then
      local acting=false
      for j=1,21 do acting=acting or field["Body"..i]["Basic"..j].Visible end
      assert(field["Aura"..i].Visible==(alive and not acting),"dead FX")
    end
    assert(actors[i].body.Visible==alive,"Body and HP disagree")
    if alive then
      assert(hp.Size.x>=1 and hp.Size.x<=112 and hp.Position.x==2,"HP bounds")
      if mp.Visible then assert(mp.Size.x<=112 and mp.Position.x==2,"MP bounds") end
    end
    lines[i]=table.concat({actors[i].name,alive and hp.Size.x or 0,alive and mp.Visible and mp.Size.x or 0},"|")
  end
  return table.concat(lines,"\n")
end
local function fresh()
  assert(field.PetLeft.Visible and not field.PetRight.Visible)
  assert(hud.Duel.Visible and not hud.Entry.Visible and not result.Visible,"Entry")
  assert(hud.Duel.Clock.Title=="01:00" and hud.Duel.Speed.Caption.Title=="1 倍速","Clock or speed")
  for i=1,8 do
    local s=field["State"..i]
    assert(s.Visible and s.HP.Size.x==112 and not s.MP.Visible,"Initial bars")
  end
end
assert(core.hidden==1 and hud.Entry.Visible and not hud.Duel.Visible,"Home")
for _,n in ipairs({"DefaultUIMain","TouchUIMain","LoadingUIMain"}) do assert(not root[n].Visible,n) end
assert(not hud.Entry.Warm)
testGate()
actors.testTeam()
actors.testPractice()
actors.testAudio()
testSSR()
testPets()
testMirrors()
testStory()
actors.testMobs()
local function only(parent,prefix,n)
  local selected=nil
  for k=1,n do
    if parent[prefix..k].Visible then
      assert(not selected,"Overlapping "..prefix)
      selected=k
    end
  end
  return assert(selected,"Empty "..prefix)
end
click(hud.Entry.Show)
assert(not hud.Duel.Skip.Visible)
hud.Duel.Skip.Click.fire() assert(not result.Visible)
assert(not field.PetLeft.Visible and not field.PetRight.Visible)
for t=0,95 do
    for id=1,4 do
        local b=field["Body"..id]
        assert(b.Visible and b.Scale.x==1.6 and b.Position.y==381 and b.Position.x==640+(id-2.5)*304)
        assert(only(b,"Idle",48)==1+(t+10*(id-1))%48)
    end
    run.RenderStepped.frame(1/24)
end
assert(only(field.Body1,"Idle",48)==1,"2 second loop")
-- At 60 Hz no sequence frame may be skipped, including across the FX cycle.
for t=0,1440 do
    assert(only(field.Body4,"Idle",48)==1+(math.floor(t*24/60)+30)%48)
    run.RenderStepped.frame(1/60)
end
testControls.home()
begin()
for t=0,47 do
  for id=1,4 do
    local body=field["Body"..id]
    local fx=field["Aura"..id]
    local beginAt=math.ceil(2000/actors[id].tempo)
    local elapsed=t-beginAt
    local acting=elapsed>=0 and elapsed<14
    if t>=beginAt then
      local turn=math.floor(t*actors[id].tempo/2000)
      elapsed=t-math.ceil(turn*2000/actors[id].tempo)
      acting=elapsed<14
    end
    if actors[id].melee and elapsed<3 then acting=false end
    assert(body.Scale.x==1)
    if acting then
      local k=only(body,"Basic",21)
      assert(k==(actors[id].melee and elapsed<7 and (1+math.floor((elapsed-3)*2.5)) or elapsed<3 and 1+2*elapsed or (elapsed<7 and 7+elapsed-3 or 1+math.floor(elapsed*10/7+0.5))))
      if id<4 then assert(only(body,"Gear",21)==k) end
      assert(not fx.Visible and only(body,"Trail",21)==k)
    else
      local k=only(body,"Idle",48)
      if t<beginAt then assert(k==1+(math.floor(t*24/20)+(id-1)*10)%48) end
      if id<4 then assert(only(body,"Prop",48)==k) end
      assert(fx.Visible and only(fx,"FX",24)==1+(math.floor(t*({15,20,20,15})[id]/20)+id*3)%24)
    end
  end
  frame(1)
end
testControls.home()
begin()
fresh()
while actors.getTick()<sampleTick and not result.Visible do frame(1) end
local sample=snapshot()
local feed=""
local stamp=hud.Duel.Clock.Title
local screen=result.Visible and "result" or "fighting"
testControls.home()
assert(hud.Entry.Visible and not hud.Duel.Visible,"Back")
begin()
fresh()
frame(40)
local function finish(maxFrames)
  local count=0
  while not result.Visible and count<maxFrames do
    frame(1)
    count=count+1
  end
  assert(result.Visible and hud.Duel.Shade.Visible,"Did not finish")
  return count,journal[#journal]
end
local frames1,one=finish(6000)
local summary=result.Summary.Title
local normalEnd=testControls.finalState()
randomState=sampleSeed
click(result.Retry)
fresh()
click(hud.Duel.Speed)
assert(hud.Duel.Speed.Caption.Title=="2 倍速","Speed")
local frames2,two=finish(3000)
assert(one==two and summary==result.Summary.Title,"Outcome differs")
assert(frames2==math.ceil((frames1+40)/2),"Speed ratio")
assert(testControls.finalState()==normalEnd,"final states differ at double speed")
for _,mode in ipairs(sampleLevel==1 and {"immediate","double","cast"} or {"immediate"}) do
    randomState=sampleSeed
    click(result.Retry)
    fresh()
    assert(hud.Duel.Skip.Visible)
    if mode=="cast" then
        for _=1,1000 do if testControls.inCast() then break end frame(1) end
        assert(testControls.inCast(),"no ultimate to interrupt")
        frame(4)
    elseif mode=="double" then
        click(hud.Duel.Speed)
        frame(63)
    end
    local count=#journal
    hud.Duel.Skip.Click.fire()
    assert(#journal==count+1 and journal[#journal]==one and testControls.finalState()==normalEnd,"skip mismatch "..mode)
    hud.Duel.Skip.Click.fire()
    frame(2)
    assert(#journal==count+1 and testControls.finalState()==normalEnd,"skip settled twice")
end
click(hud.ReturnTarget)
assert(hud.Entry.Visible and not hud.Duel.Visible,"Home after results")
-- No player-facing picker. Exercise the reserve through a fixture-only binding.
assert(not hud.Formation and not hud.Entry.Team and hud.Entry.Show and hud.Entry.Fight)
local specs={
 {"西风骑士","护卫",1600},{"千岩军","战士",1340},{"幕府足轻","战士",1200},
 {"巡林员","射手",960},{"女警卫","射手",930},{"削羽人","战士",1160},{"冰铳重卫士","护卫",1540}
}
local function checkLineup(ids)
  for i,k in ipairs(ids) do
    local data=specs[k]
    assert(actors[i].body.Visible and not field["Body"..i].Visible)
    assert(not field["Aura"..i].Visible and not field["Bolt"..i])
    assert(actors.getRarity(i)=="R")
    assert(actors[i].name==data[1] and actors[i].role==data[2])
    assert(actors[i].max==math.floor(data[3]*(1+0.02*(sampleLevel-1))^1.5+0.5))
  end
end
testTroopAttack({0,0,0,0})
for _,ids in ipairs({{1,2,4,5},{3,6,7,4}}) do
  testTroopAttack(ids)
  testLineup(ids)
  click(hud.Entry.Show)
  for i,k in ipairs(ids) do
    assert(actors[i].body.Visible and actors[i].body.Scale.x==1.6)
    assert(field["Card"..(i-1)].Reserve.Visible and not field["Card"..(i-1)].Text.Visible)
  end
  for t=0,48 do
    for i,k in ipairs(ids) do
      local b=actors[i].body
      local f=1+(t+10*(i-1))%48
      assert(only(b,"Idle",48)==f and only(b,"Prop",48)==f)
      local path="sandboxId://Battle/Troops/U"..k
      assert(b["Idle"..f].Icon==path.."Body_"..f..".png")
      assert(b["Prop"..f].Icon==path.."Weapon_"..f..".png")
      if k==7 then
        local q=only(b,"FX",24)
        local fx=b["FX"..q]
        assert(q==1+math.floor(t/2)%24 and fx.Icon==path.."FX_"..q..".png")
        local troopTips={[7]={{272,136},{273,137},{274,137},{275,138},{275,138},{276,139},{277,140},{277,140},{278,141},{278,142},{279,142},{279,143},{279,143},{280,144},{280,144},{280,144},{280,145},{279,145},{279,145},{279,145},{278,145},{278,145},{278,144},{277,144},{276,144},{276,143},{275,143},{274,142},{274,141},{273,141},{272,140},{272,139},{271,139},{270,138},{270,138},{270,137},{269,137},{269,136},{269,136},{269,135},{269,135},{269,135},{269,135},{270,135},{270,135},{271,135},{271,136},{272,136}}}
        assert(fx.Position.x==math.floor(troopTips[7][f][1]*168/320+.5) and fx.Position.y==math.floor(troopTips[7][f][2]*168/320+.5))
      else assert(not b.FX1) end
    end
    run.RenderStepped.frame(1/24)
  end
  testControls.home()
  randomState=sampleSeed
  testControls.direct() drainLoad()
  fresh()
  checkLineup(ids)
  finish(6000)
  click(result.Retry)
  checkLineup(ids)
  frame(27)
  testControls.home()
end
testReserveSkills()
testLineup({0,0,0,0})
randomState=sampleSeed
testControls.direct() drainLoad()
for id=1,7 do assert(not field["Recruit"..id] and not field["Shot"..id]) end
for i=1,4 do
  assert(field["Body"..i].Visible and field["Aura"..i].Visible)
  assert(actors.getRarity(i)=="SR")
end
testControls.home()
click(hud.Exit)
assert(core.exit,"Exit callback")
return table.concat({one,summary,frames1+40,frames2,stamp,screen,feed,sample},"\n")
