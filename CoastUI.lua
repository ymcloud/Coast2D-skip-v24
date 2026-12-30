-- 迷你原 · 1.14.16 客户端。仅保留右上角的原生退出动作。
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local core = game:GetService("CoreUI")
local exitButton = gui:WaitForChild("CoastHUD"):WaitForChild("Exit")

-- 客户端按钮反馈共用两条短音轨，独立于战斗时钟、预加载和时停。
local feedback={voices={},active={},targets={},points={},voice=0}
do
    for i=1,2 do
        pcall(function()
            local v=SandboxNode.new("Sound",game:GetService("WorkSpace"))
            v.Name="MenuTap"..i
            v.IsLoop,v.PlayOnRemove=false,false
            v.Volume=.34
            v.SoundPath="sandboxId://Story/Tap.ogg"
            feedback.voices[i]=v
        end)
    end
    local function scale(q,t,k)
        local last=q.Scale
        if last and t.applied and (math.abs(last.x-t.applied.x)>.001 or math.abs(last.y-t.applied.y)>.001) then
            t.base=last
        end
        t.applied=Vector2.new(t.base.x*k,t.base.y*k)
        q.Scale=t.applied
    end
    local function pulse(btn,down)
        for _,q in ipairs(feedback.targets[btn] or {btn}) do
            local t=feedback.active[q] or {base=q.Scale or Vector2.new(1,1)}
            t.age,t.down=0,down
            feedback.active[q]=t
            scale(q,t,.93)
        end
    end
    feedback.press=pulse
    function feedback.tap(btn,p)
        pulse(btn,false)
        feedback.voice=1-feedback.voice
        local v=feedback.voices[feedback.voice+1]
        if v then pcall(function() v:StopSound() v:PlaySound() end) end
        local star=feedback.star
        if p and star then
            star.Position=Vector2.new(p.x,p.y)
            feedback.flash=0
            star.Visible=true
        end
    end
    function feedback.bind(btn,fn,visual)
        if visual then feedback.targets[btn]={visual} end
        btn.TouchBegin:Connect(function(_,key,p)
            if key==0 then feedback.points[btn]=p pulse(btn,true) end
        end)
        btn.TouchEnd:Connect(function(_,key,p)
            if key==0 then feedback.points[btn]=p pulse(btn,false) end
        end)
        btn.Click:Connect(function(...)
            feedback.tap(btn,feedback.points[btn])
            feedback.points[btn]=nil
            return fn(...)
        end)
    end
    function feedback.update(dt)
        for q,t in pairs(feedback.active) do
            t.age=t.age+dt
            if t.down and t.age>.65 then t.down,t.age=false,0 end
            local f=math.min(1,t.age/.19)
            scale(q,t,t.down and .93 or 1-.07*(1-f)^2*math.cos(6*f))
            if not t.down and f>=1 then feedback.active[q]=nil end
        end
        if feedback.flash then
            local f=math.min(1,feedback.flash+dt/.22)
            local size=feedback.size*(.54+.83*f)
            local q=feedback.star
            q.Size,q.Alpha,q.Visible=Vector2.new(size,size),1-f,f<1
            feedback.flash=f<1 and f or nil
        end
    end
end

feedback.bind(exitButton,function()
    if not exitButton.Visible then return end
    core:ExitGame()
    print("[Coast2D] CoreUI:ExitGame()")
end)

-- 关闭引擎自动显示的入口，同时隐藏默认触控层。
core:HideCoreUi(Enum.CoreUiComponent.All)
for _, name in ipairs({"DefaultUIMain", "TouchUIMain", "LoadingUIMain"}) do
    local layer = gui:FindFirstChild(name)
    if layer then layer.Visible = false end
end
print("[Coast2D] ready")
