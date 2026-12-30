-- 迷你原 · 1.14.16 客户端。仅保留右上角的原生退出动作。
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local core = game:GetService("CoreUI")
local exitButton = gui:WaitForChild("CoastHUD"):WaitForChild("Exit")

exitButton.Click:Connect(function()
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
