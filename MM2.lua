--[[
    MM2 ESP + Hitbox + Shift Lock Script
    - Обводка Highlight
    - Определение ролей по Backpack
    - Панель с убийцей и шерифом
    - Хитбокс удара ножа
]]

pcall(function()

local Players = game:GetService("Players")
local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Mouse = Player:GetMouse()
local CoreGui = game:GetService("CoreGui")

-- Удаляем старый GUI
local oldGui = CoreGui:FindFirstChild("MM2ESP")
if oldGui then oldGui:Destroy() end

-- Создаём GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2ESP"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

-- ============================================
-- === ПЕРЕМЕННЫЕ ===
-- ============================================

local settings = {
    espEnabled = true,
    hitboxEnabled = false,
    shiftLockTarget = nil,
    shiftLockActive = false
}

local espObjects = {}
local isMinimized = false
local isDragging = false
local dragStart = nil
local startPos = nil
local guiClosed = false

local roleCache = {}
local currentMurderer = nil
local currentSheriff = nil

local knifeHitbox = nil
local knifeHitboxConnection = nil

local ROLE_COLORS = {
    Murderer = Color3.fromRGB(255, 0, 0),
    Sheriff = Color3.fromRGB(0, 100, 255),
    Innocent = Color3.fromRGB(0, 255, 0)
}

-- ============================================
-- === ОПРЕДЕЛЕНИЕ РОЛЕЙ ===
-- ============================================

function CheckBackpackForRole(player)
    if not player then return "Innocent" end
    
    local backpack = player:FindFirstChild("Backpack")
    if backpack then
        for _, item in pairs(backpack:GetChildren()) do
            if item:IsA("Tool") then
                local name = item.Name:lower()
                if name:find("knife") or name:find("blade") then
                    return "Murderer"
                end
                if name:find("revolver") or name:find("gun") or name:find("pistol") then
                    return "Sheriff"
                end
            end
        end
    end
    
    local character = player.Character
    if character then
        for _, child in pairs(character:GetChildren()) do
            if child:IsA("Tool") then
                local name = child.Name:lower()
                if name:find("knife") or name:find("blade") then
                    return "Murderer"
                end
                if name:find("revolver") or name:find("gun") or name:find("pistol") then
                    return "Sheriff"
                end
            end
        end
    end
    
    return "Innocent"
end

function GetPlayerRole(player)
    if not player then return "Innocent" end
    if roleCache[player] then return roleCache[player] end
    
    local role = CheckBackpackForRole(player)
    if role ~= "Innocent" then
        roleCache[player] = role
    end
    return role
end

function ClearPlayerRole(player)
    if player then
        roleCache[player] = nil
    end
    UpdateRoleCache()
    UpdateESP()
end

function UpdateRoleCache()
    currentMurderer = nil
    currentSheriff = nil
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local role = GetPlayerRole(player)
            if role == "Murderer" then
                currentMurderer = player
            elseif role == "Sheriff" then
                currentSheriff = player
            end
        end
    end
    
    UpdateInfoPanel()
end

-- ============================================
-- === ESP ===
-- ============================================

function ClearESP()
    for _, obj in pairs(espObjects) do
        if obj and obj:IsDescendantOf(game) then
            obj:Destroy()
        end
    end
    espObjects = {}
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local highlight = player:FindFirstChild("ESP_Highlight")
            if highlight then highlight:Destroy() end
            if player.Character then
                local billboard = player.Character:FindFirstChild("ESP_Billboard")
                if billboard then billboard:Destroy() end
            end
        end
    end
end

function UpdateESP()
    if guiClosed then return end
    
    if not settings.espEnabled then
        ClearESP()
        return
    end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local character = player.Character
            if not character then continue end
            
            local oldHighlight = player:FindFirstChild("ESP_Highlight")
            if oldHighlight then oldHighlight:Destroy() end
            
            local oldBillboard = character:FindFirstChild("ESP_Billboard")
            if oldBillboard then oldBillboard:Destroy() end
            
            local highlight = Instance.new("Highlight")
            highlight.Name = "ESP_Highlight"
            highlight.Parent = character
            highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
            highlight.OutlineTransparency = 0
            highlight.FillTransparency = 0.7
            
            local role = GetPlayerRole(player)
            highlight.FillColor = ROLE_COLORS[role] or Color3.fromRGB(255, 255, 255)
            table.insert(espObjects, highlight)
            
            local billboard = Instance.new("BillboardGui")
            billboard.Name = "ESP_Billboard"
            billboard.Size = UDim2.new(0, 200, 0, 30)
            billboard.StudsOffset = Vector3.new(0, 3.5, 0)
            billboard.MaxDistance = 1000
            billboard.AlwaysOnTop = true
            billboard.Parent = character
            table.insert(espObjects, billboard)
            
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 1, 0)
            label.BackgroundTransparency = 1
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextSize = 14
            label.Font = Enum.Font.GothamBold
            label.TextStrokeTransparency = 0.2
            label.Parent = billboard
            
            local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            local targetRoot = character:FindFirstChild("HumanoidRootPart")
            local dist = ""
            if myRoot and targetRoot then
                dist = " | " .. math.floor((targetRoot.Position - myRoot.Position).Magnitude) .. "м"
            end
            
            local roleNames = {
                Murderer = "🔪 Убийца",
                Sheriff = "⭐ Шериф",
                Innocent = "👤 Мирный"
            }
            label.Text = player.Name .. " " .. roleNames[role] .. dist
            label.TextColor3 = ROLE_COLORS[role] or Color3.fromRGB(255, 255, 255)
        end
    end
end

-- ============================================
-- === ХИТБОКС УДАРА ===
-- ============================================

function CreateKnifeHitbox()
    if knifeHitbox then
        knifeHitbox:Destroy()
        knifeHitbox = nil
    end
    if knifeHitboxConnection then
        knifeHitboxConnection:Disconnect()
        knifeHitboxConnection = nil
    end
    
    if not settings.hitboxEnabled then return end
    
    local murderer = currentMurderer
    if not murderer or not murderer.Character then return end
    
    local knife = nil
    for _, child in pairs(murderer.Character:GetChildren()) do
        if child:IsA("Tool") and (child.Name:lower():find("knife") or child.Name:lower():find("blade")) then
            knife = child
            break
        end
    end
    
    if not knife then return end
    
    local hitbox = Instance.new("Part")
    hitbox.Name = "KnifeHitbox"
    hitbox.Size = Vector3.new(8, 8, 8)
    hitbox.Shape = Enum.PartType.Ball
    hitbox.Material = Enum.Material.Neon
    hitbox.BrickColor = BrickColor.new("Bright red")
    hitbox.Transparency = 0.5
    hitbox.Anchored = false
    hitbox.CanCollide = false
    hitbox.Parent = workspace
    
    local highlight = Instance.new("Highlight")
    highlight.Parent = hitbox
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.FillTransparency = 0.3
    highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
    highlight.OutlineTransparency = 0
    
    knifeHitbox = hitbox
    
    knifeHitboxConnection = RunService.Heartbeat:Connect(function()
        if not settings.hitboxEnabled or not knife or not knife.Parent then
            if knifeHitbox then
                knifeHitbox:Destroy()
                knifeHitbox = nil
            end
            if knifeHitboxConnection then
                knifeHitboxConnection:Disconnect()
                knifeHitboxConnection = nil
            end
            return
        end
        
        local handle = knife:FindFirstChild("Handle")
        if handle then
            hitbox.CFrame = handle.CFrame
        else
            hitbox.CFrame = knife.CFrame
        end
    end)
end

function ToggleHitboxes(enabled)
    settings.hitboxEnabled = enabled
    
    if enabled then
        CreateKnifeHitbox()
    else
        if knifeHitbox then
            knifeHitbox:Destroy()
            knifeHitbox = nil
        end
        if knifeHitboxConnection then
            knifeHitboxConnection:Disconnect()
            knifeHitboxConnection = nil
        end
    end
end

-- ============================================
-- === ИНФО ПАНЕЛЬ ===
-- ============================================

local infoPanel = nil
local murdererLabel = nil
local sheriffLabel = nil

function CreateInfoPanel()
    infoPanel = Instance.new("Frame")
    infoPanel.Name = "InfoPanel"
    infoPanel.Size = UDim2.new(0, 200, 0, 60)
    infoPanel.Position = UDim2.new(0, 10, 0, 50)
    infoPanel.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    infoPanel.BackgroundTransparency = 0.15
    infoPanel.BorderSizePixel = 1
    infoPanel.BorderColor3 = Color3.fromRGB(50, 50, 50)
    infoPanel.Parent = ScreenGui
    
    local panelCorner = Instance.new("UICorner")
    panelCorner.CornerRadius = UDim.new(0, 6)
    panelCorner.Parent = infoPanel
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 18)
    title.Position = UDim2.new(0, 0, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "🎯 РОЛИ"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 12
    title.Font = Enum.Font.GothamBold
    title.Parent = infoPanel
    
    murdererLabel = Instance.new("TextLabel")
    murdererLabel.Size = UDim2.new(1, 0, 0, 20)
    murdererLabel.Position = UDim2.new(0, 5, 0, 20)
    murdererLabel.BackgroundTransparency = 1
    murdererLabel.Text = "🔪 Убийца: Неизвестен"
    murdererLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    murdererLabel.TextSize = 13
    murdererLabel.TextXAlignment = Enum.TextXAlignment.Left
    murdererLabel.Font = Enum.Font.Gotham
    murdererLabel.Parent = infoPanel
    
    sheriffLabel = Instance.new("TextLabel")
    sheriffLabel.Size = UDim2.new(1, 0, 0, 20)
    sheriffLabel.Position = UDim2.new(0, 5, 0, 40)
    sheriffLabel.BackgroundTransparency = 1
    sheriffLabel.Text = "⭐ Шериф: Неизвестен"
    sheriffLabel.TextColor3 = Color3.fromRGB(100, 150, 255)
    sheriffLabel.TextSize = 13
    sheriffLabel.TextXAlignment = Enum.TextXAlignment.Left
    sheriffLabel.Font = Enum.Font.Gotham
    sheriffLabel.Parent = infoPanel
end

function UpdateInfoPanel()
    if not infoPanel then return end
    
    if currentMurderer then
        murdererLabel.Text = "🔪 Убийца: " .. currentMurderer.Name
        murdererLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
    else
        murdererLabel.Text = "🔪 Убийца: Неизвестен"
        murdererLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    end
    
    if currentSheriff then
        sheriffLabel.Text = "⭐ Шериф: " .. currentSheriff.Name
        sheriffLabel.TextColor3 = Color3.fromRGB(50, 150, 255)
    else
        sheriffLabel.Text = "⭐ Шериф: Неизвестен"
        sheriffLabel.TextColor3 = Color3.fromRGB(100, 150, 255)
    end
end

-- ============================================
-- === SHIFT LOCK ===
-- ============================================

function SetShiftLockTarget(player)
    settings.shiftLockTarget = player
    settings.shiftLockActive = true
    
    if player then
        print("🎯 Shift Lock на: " .. player.Name)
    else
        print("🎯 Shift Lock отключён")
        settings.shiftLockActive = false
    end
end

RunService.RenderStepped:Connect(function()
    if guiClosed then return end
    if not settings.shiftLockActive or not settings.shiftLockTarget then return end
    if not Player.Character then return end
    
    local target = settings.shiftLockTarget
    if not target.Character or not target.Character:FindFirstChild("HumanoidRootPart") then
        SetShiftLockTarget(nil)
        return
    end
    
    local myRoot = Player.Character:FindFirstChild("HumanoidRootPart")
    local targetRoot = target.Character:FindFirstChild("HumanoidRootPart")
    
    if myRoot and targetRoot then
        myRoot.CFrame = CFrame.new(myRoot.Position, targetRoot.Position)
        Camera.CFrame = CFrame.new(Camera.CFrame.Position, targetRoot.Position)
    end
end)

-- ============================================
-- === ПОСТРОЕНИЕ ГЛАВНОГО ОКНА ===
-- ============================================

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 280, 0, 300)
MainFrame.Position = UDim2.new(0.5, -140, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
MainFrame.BackgroundTransparency = 0
MainFrame.BorderSizePixel = 1
MainFrame.BorderColor3 = Color3.fromRGB(50, 50, 50)
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = MainFrame

-- Заголовок
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 30)
TitleBar.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(0, 120, 1, 0)
TitleText.Position = UDim2.new(0, 10, 0, 0)
TitleText.BackgroundTransparency = 1
TitleText.Text = "🔪 MM2 ESP"
TitleText.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleText.TextSize = 15
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Font = Enum.Font.GothamBold
TitleText.Parent = TitleBar

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 22, 0, 22)
MinimizeBtn.Position = UDim2.new(1, -50, 0, 4)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(255, 180, 50)
MinimizeBtn.Text = "−"
MinimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinimizeBtn.TextSize = 16
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.BorderSizePixel = 0
MinimizeBtn.AutoButtonColor = true
MinimizeBtn.Parent = TitleBar

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 4)
minCorner.Parent = MinimizeBtn

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 22, 0, 22)
CloseBtn.Position = UDim2.new(1, -26, 0, 4)
CloseBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.TextSize = 13
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.BorderSizePixel = 0
CloseBtn.AutoButtonColor = true
CloseBtn.Parent = TitleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 4)
closeCorner.Parent = CloseBtn

-- Контент
local ContentContainer = Instance.new("Frame")
ContentContainer.Size = UDim2.new(1, -10, 1, -40)
ContentContainer.Position = UDim2.new(0, 5, 0, 35)
ContentContainer.BackgroundTransparency = 1
ContentContainer.ClipsDescendants = true
ContentContainer.Parent = MainFrame

local ScrollContainer = Instance.new("ScrollingFrame")
ScrollContainer.Size = UDim2.new(1, 0, 1, 0)
ScrollContainer.BackgroundTransparency = 1
ScrollContainer.BorderSizePixel = 0
ScrollContainer.ScrollBarThickness = 4
ScrollContainer.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
ScrollContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollContainer.Parent = ContentContainer

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = ScrollContainer

local function updateCanvas()
    ScrollContainer.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
end
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
ScrollContainer.ChildAdded:Connect(updateCanvas)
ScrollContainer.ChildRemoved:Connect(updateCanvas)
task.wait(0.1)
updateCanvas()

-- ============================================
-- === ФУНКЦИИ СОЗДАНИЯ ===
-- ============================================

function CreateToggle(text, initialState, callback)
    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, 0, 0, 30)
    container.BackgroundTransparency = 1
    container.Parent = ScrollContainer
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0, 160, 1, 0)
    label.Position = UDim2.new(0, 0, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(220, 220, 220)
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.Gotham
    label.Parent = container
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 55, 1, -4)
    btn.Position = UDim2.new(1, -60, 0, 2)
    btn.BackgroundColor3 = initialState and Color3.fromRGB(70, 200, 70) or Color3.fromRGB(60, 60, 60)
    btn.Text = initialState and "ON" or "OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = true
    btn.Parent = container
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = btn
    
    local state = initialState
    
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(70, 200, 70) or Color3.fromRGB(60, 60, 60)
        btn.Text = state and "ON" or "OFF"
        if callback then callback(state) end
    end)
    
    return {
        btn = btn,
        setState = function(s)
            state = s
            btn.BackgroundColor3 = state and Color3.fromRGB(70, 200, 70) or Color3.fromRGB(60, 60, 60)
            btn.Text = state and "ON" or "OFF"
        end,
        getState = function() return state end
    }
end

-- ============================================
-- === СОЗДАНИЕ GUI ===
-- ============================================

-- ESP Toggle
CreateToggle("👁️ ESP (обводка + имена)", true, function(on)
    settings.espEnabled = on
    if not on then
        ClearESP()
    else
        UpdateESP()
    end
end)

-- Hitbox Toggle
CreateToggle("🔪 Hitbox (зона удара)", false, function(on)
    ToggleHitboxes(on)
end)

-- Разделитель
local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, 0, 0, 2)
divider.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
divider.Parent = ScrollContainer

-- Список игроков
local playerListLabel = Instance.new("TextLabel")
playerListLabel.Size = UDim2.new(1, 0, 0, 18)
playerListLabel.BackgroundTransparency = 1
playerListLabel.Text = "🎯 Shift Lock цель:"
playerListLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
playerListLabel.TextSize = 11
playerListLabel.Font = Enum.Font.Gotham
playerListLabel.Parent = ScrollContainer

local playerListContainer = Instance.new("Frame")
playerListContainer.Size = UDim2.new(1, 0, 0, 80)
playerListContainer.BackgroundTransparency = 1
playerListContainer.ClipsDescendants = true
playerListContainer.Parent = ScrollContainer

local playerScroll = Instance.new("ScrollingFrame")
playerScroll.Size = UDim2.new(1, 0, 1, 0)
playerScroll.BackgroundTransparency = 1
playerScroll.BorderSizePixel = 0
playerScroll.ScrollBarThickness = 3
playerScroll.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
playerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
playerScroll.Parent = playerListContainer

local playerLayout = Instance.new("UIListLayout")
playerLayout.Padding = UDim.new(0, 3)
playerLayout.SortOrder = Enum.SortOrder.LayoutOrder
playerLayout.Parent = playerScroll

local function updatePlayerCanvas()
    playerScroll.CanvasSize = UDim2.new(0, 0, 0, playerLayout.AbsoluteContentSize.Y + 10)
end
playerLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updatePlayerCanvas)
playerScroll.ChildAdded:Connect(updatePlayerCanvas)
playerScroll.ChildRemoved:Connect(updatePlayerCanvas)
task.wait(0.1)
updatePlayerCanvas()

function UpdatePlayerList()
    if guiClosed then return end
    
    for _, child in pairs(playerScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 20)
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            
            local role = GetPlayerRole(player)
            local roleNames = {
                Murderer = "🔪",
                Sheriff = "⭐",
                Innocent = "👤"
            }
            
            btn.Text = player.Name .. " " .. roleNames[role]
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            btn.TextSize = 11
            btn.Font = Enum.Font.Gotham
            btn.BorderSizePixel = 0
            btn.AutoButtonColor = true
            btn.Parent = playerScroll
            
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 3)
            corner.Parent = btn
            
            btn.MouseButton1Click:Connect(function()
                if settings.shiftLockTarget == player then
                    SetShiftLockTarget(nil)
                    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
                else
                    SetShiftLockTarget(player)
                    for _, child in pairs(playerScroll:GetChildren()) do
                        if child:IsA("TextButton") then
                            child.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
                        end
                    end
                    btn.BackgroundColor3 = Color3.fromRGB(70, 130, 200)
                end
            end)
        end
    end
end

local clearShiftBtn = Instance.new("TextButton")
clearShiftBtn.Size = UDim2.new(1, 0, 0, 25)
clearShiftBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
clearShiftBtn.Text = "❌ Сбросить Shift Lock"
clearShiftBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clearShiftBtn.TextSize = 12
clearShiftBtn.Font = Enum.Font.GothamBold
clearShiftBtn.BorderSizePixel = 0
clearShiftBtn.AutoButtonColor = true
clearShiftBtn.Parent = ScrollContainer

local clearCorner = Instance.new("UICorner")
clearCorner.CornerRadius = UDim.new(0, 4)
clearCorner.Parent = clearShiftBtn

clearShiftBtn.MouseButton1Click:Connect(function()
    SetShiftLockTarget(nil)
    for _, child in pairs(playerScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        end
    end
end)

-- ============================================
-- === УПРАВЛЕНИЕ ОКНОМ ===
-- ============================================

TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isDragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
    end
end)

TitleBar.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        isDragging = false
    end
end)

Mouse.Move:Connect(function()
    if isDragging then
        local delta = Mouse.X - dragStart.X
        local deltaY = Mouse.Y - dragStart.Y
        MainFrame.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta,
            startPos.Y.Scale,
            startPos.Y.Offset + deltaY
        )
    end
end)

MinimizeBtn.MouseButton1Click:Connect(function()
    isMinimized = not isMinimized
    if isMinimized then
        MainFrame.Size = UDim2.new(0, 100, 0, 30)
        ContentContainer.Visible = false
        MinimizeBtn.Text = "+"
    else
        MainFrame.Size = UDim2.new(0, 280, 0, 300)
        ContentContainer.Visible = true
        MinimizeBtn.Text = "−"
    end
end)

-- ============================================
-- === ЗАКРЫТИЕ ===
-- ============================================

CloseBtn.MouseButton1Click:Connect(function()
    guiClosed = true
    settings.espEnabled = false
    settings.shiftLockActive = false
    ToggleHitboxes(false)
    ClearESP()
    
    roleCache = {}
    currentMurderer = nil
    currentSheriff = nil
    
    ScreenGui:Destroy()
    print("🔪 MM2 ESP закрыт")
end)

-- ============================================
-- === ОБНОВЛЕНИЕ ===
-- ============================================

CreateInfoPanel()

RunService.Heartbeat:Connect(function()
    if guiClosed then return end
    UpdateESP()
end)

RunService.Stepped:Connect(function()
    if guiClosed then return end
    UpdateRoleCache()
end)

Players.PlayerAdded:Connect(function(player)
    if guiClosed then return end
    roleCache[player] = nil
    UpdatePlayerList()
    UpdateRoleCache()
end)

Players.PlayerRemoving:Connect(function(player)
    if guiClosed then return end
    roleCache[player] = nil
    UpdatePlayerList()
    UpdateRoleCache()
end)

for _, player in pairs(Players:GetPlayers()) do
    if player ~= Player then
        player.CharacterAdded:Connect(function()
            ClearPlayerRole(player)
        end)
        
        local backpack = player:FindFirstChild("Backpack")
        if backpack then
            backpack.ChildAdded:Connect(function(child)
                if guiClosed then return end
                if child:IsA("Tool") then
                    local name = child.Name:lower()
                    if name:find("knife") or name:find("blade") then
                        roleCache[player] = "Murderer"
                        UpdateRoleCache()
                        UpdateESP()
                    elseif name:find("revolver") or name:find("gun") or name:find("pistol") then
                        roleCache[player] = "Sheriff"
                        UpdateRoleCache()
                        UpdateESP()
                    end
                end
            end)
            
            backpack.ChildRemoved:Connect(function()
                ClearPlayerRole(player)
            end)
        end
    end
end

RunService.Heartbeat:Connect(function()
    if guiClosed then return end
    if settings.hitboxEnabled then
        local newMurderer = currentMurderer
        if newMurderer ~= knifeHitbox and knifeHitbox then
            CreateKnifeHitbox()
        end
    end
end)

UpdatePlayerList()
UpdateRoleCache()
UpdateESP()

print("========================================")
print("🔪 MM2 ESP загружен!")
print("========================================")
print("📌 Функции:")
print("   👁️ ESP - обводка + имена + роли")
print("   🔪 Hitbox - зона удара ножа")
print("   🎯 Shift Lock - выбор игрока")
print("")
print("🔍 Роли определяются по Backpack:")
print("   • Убийца = Knife")
print("   • Шериф = Revolver")
print("   • Роли обновляются при респавне")
print("========================================")

end)
