-- ServerScriptService / CoastPractice。只允许存取测试偏好，不处理奖励、等级或正式队伍。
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
local cloud=game:GetService("CloudService")
local players=game:GetService("Players")
local storage=game:GetService("MainStorage")
local run=game:GetService("RunService")
local channel=SandboxNode.new("RemoteEvent")
channel.Name="CoastPracticeV1"
local locks,last={},{}
local function clock()
    local ok,ms=pcall(function() return run:CurrentSteadyTimeStampMS() end)
    if ok and type(ms)=="number" and ms>0 then return ms/1000,true end
    if os and os.time then return os.time(),false end
    return 0,false
end
players.PlayerRemoving:Connect(function(p)
    locks[p.UserId],last[p.UserId]=nil,nil
end)
local function reply(uid,id,state,value)
    pcall(function() channel:FireClient(uid,id,state,value or "") end)
end
-- 本服指定账号默认持有全部可编队角色。始终使用由引擎传入的 uid。
local fullRoster={}
channel.OnServerNotify:Connect(function(uid,id,action,data)
    if id==0 and action=="roster" and type(uid)=="number" and uid>0 then
        channel:FireClient(uid,0,"roster",fullRoster[uid]==true)
        return
    end
    if type(uid)~="number" or uid<=0 or type(id)~="number" or id%1~=0 or id<1 or id>2147483647 then return end
    if action~="read" and action~="save" then return end
    local now,precise=clock()
    if (locks[uid] and now-locks[uid].start<12) or (precise and last[uid] and now-last[uid]<.25) then
        reply(uid,id,"busy")
        return
    end
    last[uid]=now
    if action=="save" and not decodeSquads(data) then reply(uid,id,"invalid") return end
    local key="coast_test_v1_"..tostring(uid)
    local req={start=now}
    locks[uid]=req
    local function finish(state,value)
        if locks[uid]~=req then return end
        locks[uid]=nil
        reply(uid,id,state,value)
    end
    local function readBack(ok,value)
        if locks[uid]~=req then return end
        if ok~=true and ok~=0 and not (action=="read" and ok==2) then finish("failed")
        elseif action=="save" then
            if value==data then finish("saved",value) else finish("failed") end
        elseif value==nil or value=="" then finish("empty")
        elseif decodeSquads(value) then finish("loaded",value)
        else finish("invalid") end
    end
    local function read()
        if not pcall(function() cloud:GetValueAsync(key,"global",readBack) end) then finish("failed") end
    end
    if action=="read" then read() return end
    local ok=pcall(function()
        cloud:SetValueAsync(key,"global",data,function(written)
            if locks[uid]~=req then return end
            if written==true or written==0 then read() else finish("failed") end
        end)
    end)
    if not ok then finish("failed") end
end)
channel.Parent=storage
print("[Practice] server ready v41")
