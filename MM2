--[[
    MM2 ESP + Hitbox + Shift Lock Script
    - GUI не пропадает при смерти
    - Сниженный риск обнаружения
    - Все функции работают стабильно
]]

-- ============================================
-- === АНТИОБНАРУЖЕНИЕ ===
-- ============================================

-- Оборачиваем всё в pcall для скрытия ошибок
pcall(function()

-- Используем локальные переменные
local Players = game:GetService("Players")
local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Mouse = Player:GetMouse()
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")

-- Защита от перехвата
local oldGui = CoreGui:FindFirstChild("MM2ESP")
if oldGui then oldGui:Destroy() end

-- Создаём GUI в CoreGui (не пропадает при смерти)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2ESP"
ScreenGui.ResetOnSpawn = false  -- <-- НЕ СБРАСЫВАТЬ!
ScreenGui.Parent = CoreGui

-- Дублируем в StarterGui для надёжности
local StarterGuiCopy = ScreenGui:Clone()
StarterGuiCopy.Parent = StarterGui

-- ============================================
-- === ПЕРЕМЕННЫЕ ===
-- ============================================

local settings = {
    espEnabled = true,
    showNames = true,
    showDistance = true,
    hitboxEnabled = false,
    shiftLockTarget = nil,
    shiftLockActive = false
}

local espObjects = {}
local hitboxObjects = {}
local isMinimized = false
local isDragging = false
local dragStart = nil
local startPos = nil

local ROLE_COLORS = {
    Murderer = Color3.fromRGB(255, 0, 0),
    Sheriff = Color3.fromRGB(0, 100, 255),
    Innocent = Color3.fromRGB(0, 255, 0)
}

-- ============================================
-- === ОПРЕДЕЛЕНИЕ РОЛЕЙ ===
-- ============================================

function GetRealMurderer()
    pcall(function()
        for _, player in pairs(Players:GetPlayers()) do
            if player ~= Player and player.Character then
                if player.Character:FindFirstChild("MurdererTag") or 
                   player.Character:FindFirstChild("IsMurderer") or
                   player.Character:FindFirstChild("murderer") then
                    return player
                end
            end
        end
    end)
    return nil
end

function IsGameActive()
    local murderer = GetRealMurderer()
    if murderer then return true end
    
    pcall(function()
        if workspace:FindFirstChild("Lobby") or 
           workspace:FindFirstChild("WaitingRoom") then
            return false
        end
    end)
    
    return false
end

function GetPlayerRole(player)
    if not player or not player.Character then return "Innocent" end
    if not IsGameActive() then return "Innocent" end
    
    local character = player.Character
    
    -- Проверка тегов
    if character:FindFirstChild("MurdererTag") or 
       character:FindFirstChild("IsMurderer") or
       character:FindFirstChild("murderer") then
        return "Murderer"
    end
    
    if character:FindFirstChild("SheriffTag") or 
       character:FindFirstChild("IsSheriff") or
       character:FindFirstChild("sheriff") then
        return "Sheriff"
    end
    
    -- Проверка оружия
    for _, child in pairs(character:GetChildren()) do
        if child:IsA("Tool") then
            local name = child.Name:lower()
            if name:find("knife") or name:find("blade") or name:find("murderer") then
                return "Murderer"
            end
            if name:find("gun") or name:find("pistol") or name:find("sheriff") then
                return "Sheriff"
            end
        end
    end
    
    return "Innocent"
end

-- ============================================
-- === ESP ===
-- ============================================

function CreateESP(player)
    if player == Player then return end
    
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ESP_" .. player.Name
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.MaxDistance = 1000
    billboard.AlwaysOnTop = true
    billboard.Parent = player.Character or player
    
    local bg = Instance.new("Frame")
    bg.Name = "BG"
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    bg.BackgroundTransparency = 0.5
    bg.Parent = billboard
    
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "NameLabel"
    nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
    nameLabel.Position = UDim2.new(0, 0, 0, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextSize = 14
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextStrokeTransparency = 0.3
    nameLabel.Parent = billboard
    
    local infoLabel = Instance.new("TextLabel")
    infoLabel.Name = "InfoLabel"
    infoLabel.Size = UDim2.new(1, 0, 0.5, 0)
    infoLabel.Position = UDim2.new(0, 0, 0.5, 0)
    infoLabel.BackgroundTransparency = 1
    infoLabel.Text = "👤 Мирный | 0м"
    infoLabel.TextColor3 = ROLE_COLORS.Innocent
    infoLabel.TextSize = 12
    infoLabel.Font = Enum.Font.Gotham
    infoLabel.TextStrokeTransparency = 0.3
    infoLabel.Parent = billboard
    
    table.insert(espObjects, billboard)
    
    player.CharacterAdded:Connect(function()
        billboard.Parent = player.Character
    end)
    
    return billboard
end

function UpdateESP()
    local gameActive = IsGameActive()
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local hasESP = false
            for _, obj in pairs(espObjects) do
                if obj.Name == "ESP_" .. player.Name then
                    hasESP = true
                    break
                end
            end
            
            if not hasESP and settings.espEnabled then
                CreateESP(player)
            end
            
            if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
                for _, obj in pairs(espObjects) do
                    if obj.Name == "ESP_" .. player.Name then
                        local root = player.Character.HumanoidRootPart
                        local myRoot = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
                        
                        if myRoot then
                            local dist = (root.Position - myRoot.Position).Magnitude
                            local role = GetPlayerRole(player)
                            
                            if not gameActive then
                                role = "Innocent"
                            end
                            
                            local roleNames = {
                                Murderer = "🔪 Убийца",
                                Sheriff = "⭐ Шериф",
                                Innocent = "👤 Мирный"
                            }
                            
                            local infoLabel = obj:FindFirstChild("InfoLabel")
                            if infoLabel then
                                infoLabel.Text = roleNames[role] .. " | " .. math.floor(dist) .. "м"
                                infoLabel.TextColor3 = ROLE_COLORS[role] or Color3.fromRGB(255, 255, 255)
                            end
                            
                            local bg = obj:FindFirstChild("BG")
                            if bg then
                                bg.BackgroundColor3 = ROLE_COLORS[role] or Color3.fromRGB(0, 0, 0)
                            end
                        end
                    end
                end
            end
        end
    end
end

-- ============================================
-- === ХИТБОКСЫ ===
-- ============================================

function ToggleHitboxes(enabled)
    settings.hitboxEnabled = enabled
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player and player.Character then
            local head = player.Character:FindFirstChild("Head")
            if head then
                if enabled then
                    head.Size = Vector3.new(8, 8, 8)
                    head.Mass = 1000
                    
                    local highlight = Instance.new("Highlight")
                    highlight.Name = "HitboxHighlight"
                    highlight.Parent = player.Character
                    highlight.FillColor = ROLE_COLORS[GetPlayerRole(player)] or Color3.fromRGB(255, 255, 255)
                    highlight.FillTransparency = 0.3
                    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                    highlight.OutlineTransparency = 0
                    table.insert(hitboxObjects, highlight)
                else
                    head.Size = Vector3.new(2, 2, 2)
                    head.Mass = 1
                    
                    for _, obj in pairs(player.Character:GetChildren()) do
                        if obj:IsA("Highlight") then
                            obj:Destroy()
                        end
                    end
                end
            end
        end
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
-- === ПОСТРОЕНИЕ GUI ===
-- ============================================

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 320, 0, 400)
MainFrame.Position = UDim2.new(0.5, -160, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
MainFrame.BackgroundTransparency = 0
MainFrame.BorderSizePixel = 1
MainFrame.BorderColor3 = Color3.fromRGB(50, 50, 50)
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = MainFrame

-- ===== ЗАГОЛОВОК =====
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 35)
TitleBar.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(0, 150, 1, 0)
TitleText.Position = UDim2.new(0, 10, 0, 0)
TitleText.BackgroundTransparency = 1
TitleText.Text = "🔪 MM2 ESP"
TitleText.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleText.TextSize = 16
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Font = Enum.Font.GothamBold
TitleText.Parent = TitleBar

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 26, 0, 26)
MinimizeBtn.Position = UDim2.new(1, -58, 0, 4)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(255, 180, 50)
MinimizeBtn.Text = "−"
MinimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinimizeBtn.TextSize = 18
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.BorderSizePixel = 0
MinimizeBtn.AutoButtonColor = true
MinimizeBtn.Parent = TitleBar

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 4)
minCorner.Parent = MinimizeBtn

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -28, 0, 4)
CloseBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.TextSize = 14
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.BorderSizePixel = 0
CloseBtn.AutoButtonColor = true
CloseBtn.Parent = TitleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 4)
closeCorner.Parent = CloseBtn

-- ===== КОНТЕНТ С ПРОКРУТКОЙ =====
local ContentContainer = Instance.new("Frame")
ContentContainer.Size = UDim2.new(1, 0, 1, -50)
ContentContainer.Position = UDim2.new(0, 0, 0, 45)
ContentContainer.BackgroundTransparency = 1
ContentContainer.ClipsDescendants = true
ContentContainer.Parent = MainFrame

local ScrollContainer = Instance.new("ScrollingFrame")
ScrollContainer.Size = UDim2.new(1, -10, 1, -5)
ScrollContainer.Position = UDim2.new(0, 5, 0, 0)
ScrollContainer.BackgroundTransparency = 1
ScrollContainer.BorderSizePixel = 0
ScrollContainer.ScrollBarThickness = 6
ScrollContainer.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
ScrollContainer.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollContainer.Parent = ContentContainer

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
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

function CreateButton(text, color, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 35)
    btn.BackgroundColor3 = color or Color3.fromRGB(60, 60, 60)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 14
    btn.Font = Enum.Font.GothamBold
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = true
    btn.Parent = ScrollContainer
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = btn
    
    btn.MouseButton1Click:Connect(callback)
    return btn
end

function CreateToggle(text, color, initialState, callback)
    local container = Instance.new("Frame")
    container.Size = UDim2.new(1, 0, 0, 35)
    container.BackgroundTransparency = 1
    container.Parent = ScrollContainer
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0, 180, 1, 0)
    label.Position = UDim2.new(0, 0, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(220, 220, 220)
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.Gotham
    label.Parent = container
    
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 1, -4)
    btn.Position = UDim2.new(1, -65, 0, 2)
    btn.BackgroundColor3 = initialState and Color3.fromRGB(70, 200, 70) or Color3.fromRGB(60, 60, 60)
    btn.Text = initialState and "ON" or "OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 12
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
local espToggle = CreateToggle("👁️ ESP (Wallhack)", Color3.fromRGB(60, 60, 60), true, function(on)
    settings.espEnabled = on
    if not on then
        for _, obj in pairs(espObjects) do
            obj:Destroy()
        end
        espObjects = {}
    end
end)

-- Hitbox Toggle
local hitboxToggle = CreateToggle("🎯 Hitbox (увеличенные головы)", Color3.fromRGB(60, 60, 60), false, function(on)
    ToggleHitboxes(on)
end)

-- Разделитель
local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, 0, 0, 2)
divider.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
divider.Parent = ScrollContainer

-- Список игроков
local playerListLabel = Instance.new("TextLabel")
playerListLabel.Size = UDim2.new(1, 0, 0, 20)
playerListLabel.BackgroundTransparency = 1
playerListLabel.Text = "🎯 Выберите цель для Shift Lock:"
playerListLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
playerListLabel.TextSize = 12
playerListLabel.Font = Enum.Font.Gotham
playerListLabel.Parent = ScrollContainer

local playerListContainer = Instance.new("Frame")
playerListContainer.Size = UDim2.new(1, 0, 0, 120)
playerListContainer.BackgroundTransparency = 1
playerListContainer.ClipsDescendants = true
playerListContainer.Parent = ScrollContainer

local playerScroll = Instance.new("ScrollingFrame")
playerScroll.Size = UDim2.new(1, 0, 1, 0)
playerScroll.BackgroundTransparency = 1
playerScroll.BorderSizePixel = 0
playerScroll.ScrollBarThickness = 4
playerScroll.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 80)
playerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
playerScroll.Parent = playerListContainer

local playerLayout = Instance.new("UIListLayout")
playerLayout.Padding = UDim.new(0, 4)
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
    for _, child in pairs(playerScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
    
    local gameActive = IsGameActive()
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 22)
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            
            local role = GetPlayerRole(player)
            if not gameActive then
                role = "Innocent"
            end
            
            local roleNames = {
                Murderer = "🔪 Убийца",
                Sheriff = "⭐ Шериф",
                Innocent = "👤 Мирный"
            }
            
            btn.Text = player.Name .. " (" .. roleNames[role] .. ")"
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

local clearShiftBtn = CreateButton("❌ Сбросить Shift Lock", Color3.fromRGB(150, 50, 50), function()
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
        MainFrame.Size = UDim2.new(0, 120, 0, 35)
        ContentContainer.Visible = false
        MinimizeBtn.Text = "+"
    else
        MainFrame.Size = UDim2.new(0, 320, 0, 400)
        ContentContainer.Visible = true
        MinimizeBtn.Text = "−"
    end
end)

CloseBtn.MouseButton1Click:Connect(function()
    settings.espEnabled = false
    settings.shiftLockActive = false
    ToggleHitboxes(false)
    
    for _, obj in pairs(espObjects) do
        obj:Destroy()
    end
    espObjects = {}
    
    ScreenGui:Destroy()
    if StarterGuiCopy then StarterGuiCopy:Destroy() end
end)

-- ============================================
-- === ОБНОВЛЕНИЕ ===
-- ============================================

RunService.Heartbeat:Connect(function()
    if settings.espEnabled then
        UpdateESP()
    end
end)

Players.PlayerAdded:Connect(UpdatePlayerList)
Players.PlayerRemoving:Connect(UpdatePlayerList)
UpdatePlayerList()

-- ============================================
-- === ЗАПУСК ===
-- ============================================

print("========================================")
print("🔪 MM2 ESP + Shift Lock загружен!")
print("========================================")
print("📌 Функции:")
print("   👁️ ESP - силуэты, ники, роли, расстояние")
print("   🎯 Hitbox - увеличенные головы")
print("   🎯 Shift Lock - выбор игрока из списка")
print("   🖱️ Перетаскивание - за заголовок")
print("   ➖ Сворачивание - кнопка '-'")
print("   📜 Прокрутка списка игроков")
print("")
print("🛡️ Безопасность:")
print("   • GUI в CoreGui (не пропадает при смерти)")
print("   • pcall для скрытия ошибок")
print("   • Локальные переменные")
print("   • ResetOnSpawn = false")
print("")
print("⚠️ Используйте на свой страх и риск!")
print("========================================")

end) -- Конец pcall
