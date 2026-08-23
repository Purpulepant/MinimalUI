--[[
    MM2 ESP + Hitbox + Shift Lock Script
    - Highlight обводка вместо окон
    - Определение ролей по Backpack
]]

pcall(function()

local Players = game:GetService("Players")
local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Mouse = Player:GetMouse()
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")

-- Удаляем старый GUI
local oldGui = CoreGui:FindFirstChild("MM2ESP")
if oldGui then oldGui:Destroy() end

-- Создаём GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MM2ESP"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

local StarterGuiCopy = ScreenGui:Clone()
StarterGuiCopy.Parent = StarterGui

-- ============================================
-- === ПЕРЕМЕННЫЕ ===
-- ============================================

local settings = {
    espEnabled = true,
    hitboxEnabled = false,
    shiftLockTarget = nil,
    shiftLockActive = false
}

local espHighlights = {}  -- Для обводок
local hitboxObjects = {}
local isMinimized = false
local isDragging = false
local dragStart = nil
local startPos = nil

-- Цвета ролей
local ROLE_COLORS = {
    Murderer = Color3.fromRGB(255, 0, 0),    -- Красный
    Sheriff = Color3.fromRGB(0, 100, 255),   -- Синий
    Innocent = Color3.fromRGB(0, 255, 0)     -- Зелёный
}

-- ============================================
-- === НОВАЯ ЛОГИКА ОПРЕДЕЛЕНИЯ РОЛЕЙ ===
-- ============================================

-- Следим за Backpack'ами игроков
local roleCache = {}  -- Кеш ролей { [Player] = "Murderer" или "Sheriff" }

-- Функция проверки Backpack
function CheckBackpackForRole(player)
    if not player then return "Innocent" end
    
    -- Проверяем Backpack
    local backpack = player:FindFirstChild("Backpack")
    if backpack then
        for _, item in pairs(backpack:GetChildren()) do
            if item:IsA("Tool") then
                local name = item.Name:lower()
                -- Убийца: Knife
                if name:find("knife") or name:find("blade") then
                    return "Murderer"
                end
                -- Шериф: Revolver или Gun
                if name:find("revolver") or name:find("gun") or name:find("pistol") then
                    return "Sheriff"
                end
            end
        end
    end
    
    -- Также проверяем руки (если оружие в руках)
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

-- Функция получения роли с кешированием
function GetPlayerRole(player)
    if not player then return "Innocent" end
    
    -- Если есть в кеше - возвращаем
    if roleCache[player] then
        return roleCache[player]
    end
    
    -- Проверяем Backpack
    local role = CheckBackpackForRole(player)
    
    -- Если нашли роль - сохраняем в кеш
    if role ~= "Innocent" then
        roleCache[player] = role
        
        -- Подписываемся на изменения в Backpack
        local backpack = player:FindFirstChild("Backpack")
        if backpack then
            backpack.ChildAdded:Connect(function(child)
                if child:IsA("Tool") then
                    local name = child.Name:lower()
                    if name:find("knife") or name:find("blade") then
                        roleCache[player] = "Murderer"
                        UpdateESP()
                    elseif name:find("revolver") or name:find("gun") or name:find("pistol") then
                        roleCache[player] = "Sheriff"
                        UpdateESP()
                    end
                end
            end)
            
            backpack.ChildRemoved:Connect(function(child)
                -- Если забрали оружие - очищаем кеш
                roleCache[player] = nil
                UpdateESP()
            end)
        end
    end
    
    return role
end

-- ============================================
-- === ESP (ОБВОДКА HIGHLIGHT) ===
-- ============================================

function UpdateESP()
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local character = player.Character
            
            -- Удаляем старые обводки
            local oldHighlight = player:FindFirstChild("ESP_Highlight")
            if oldHighlight then oldHighlight:Destroy() end
            
            if settings.espEnabled and character then
                -- Создаём обводку
                local highlight = Instance.new("Highlight")
                highlight.Name = "ESP_Highlight"
                highlight.Parent = character
                highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                highlight.OutlineTransparency = 0
                highlight.FillTransparency = 0.7
                
                -- Цвет зависит от роли
                local role = GetPlayerRole(player)
                highlight.FillColor = ROLE_COLORS[role] or Color3.fromRGB(255, 255, 255)
                
                -- Добавляем Billboard для имени и расстояния
                local billboard = character:FindFirstChild("ESP_Billboard")
                if not billboard then
                    billboard = Instance.new("BillboardGui")
                    billboard.Name = "ESP_Billboard"
                    billboard.Size = UDim2.new(0, 200, 0, 30)
                    billboard.StudsOffset = Vector3.new(0, 3.5, 0)
                    billboard.MaxDistance = 1000
                    billboard.AlwaysOnTop = true
                    billboard.Parent = character
                    
                    local label = Instance.new("TextLabel")
                    label.Name = "InfoLabel"
                    label.Size = UDim2.new(1, 0, 1, 0)
                    label.BackgroundTransparency = 1
                    label.TextColor3 = Color3.fromRGB(255, 255, 255)
                    label.TextSize = 14
                    label.Font = Enum.Font.GothamBold
                    label.TextStrokeTransparency = 0.2
                    label.Parent = billboard
                end
                
                -- Обновляем информацию
                local label = billboard:FindFirstChild("InfoLabel")
                if label then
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
                else
                    head.Size = Vector3.new(2, 2, 2)
                    head.Mass = 1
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
MainFrame.Size = UDim2.new(0, 320, 0, 350)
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

-- Заголовок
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

-- Контент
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
local espToggle = CreateToggle("👁️ ESP (обводка)", Color3.fromRGB(60, 60, 60), true, function(on)
    settings.espEnabled = on
    if not on then
        for _, player in pairs(Players:GetPlayers()) do
            if player ~= Player then
                local highlight = player:FindFirstChild("ESP_Highlight")
                if highlight then highlight:Destroy() end
                local billboard = player.Character and player.Character:FindFirstChild("ESP_Billboard")
                if billboard then billboard:Destroy() end
            end
        end
    end
    UpdateESP()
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
playerListContainer.Size = UDim2.new(1, 0, 0, 100)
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
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 22)
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
            
            local role = GetPlayerRole(player)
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

local clearShiftBtn = Instance.new("TextButton")
clearShiftBtn.Size = UDim2.new(1, 0, 0, 30)
clearShiftBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
clearShiftBtn.Text = "❌ Сбросить Shift Lock"
clearShiftBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clearShiftBtn.TextSize = 13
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
        MainFrame.Size = UDim2.new(0, 120, 0, 35)
        ContentContainer.Visible = false
        MinimizeBtn.Text = "+"
    else
        MainFrame.Size = UDim2.new(0, 320, 0, 350)
        ContentContainer.Visible = true
        MinimizeBtn.Text = "−"
    end
end)

CloseBtn.MouseButton1Click:Connect(function()
    settings.espEnabled = false
    settings.shiftLockActive = false
    ToggleHitboxes(false)
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local highlight = player:FindFirstChild("ESP_Highlight")
            if highlight then highlight:Destroy() end
            local billboard = player.Character and player.Character:FindFirstChild("ESP_Billboard")
            if billboard then billboard:Destroy() end
        end
    end
    
    ScreenGui:Destroy()
    if StarterGuiCopy then StarterGuiCopy:Destroy() end
end)

-- ============================================
-- === ОБНОВЛЕНИЕ ===
-- ============================================

-- Обновляем ESP постоянно
RunService.Heartbeat:Connect(function()
    if settings.espEnabled then
        UpdateESP()
    end
end)

-- Обновляем при добавлении/удалении игроков
Players.PlayerAdded:Connect(function(player)
    -- Очищаем кеш роли
    roleCache[player] = nil
    UpdatePlayerList()
    UpdateESP()
end)

Players.PlayerRemoving:Connect(function(player)
    roleCache[player] = nil
    UpdatePlayerList()
end)

-- Подписываемся на изменения в Backpack у всех игроков
for _, player in pairs(Players:GetPlayers()) do
    if player ~= Player then
        local backpack = player:FindFirstChild("Backpack")
        if backpack then
            backpack.ChildAdded:Connect(function(child)
                if child:IsA("Tool") then
                    local name = child.Name:lower()
                    if name:find("knife") or name:find("blade") then
                        roleCache[player] = "Murderer"
                        UpdateESP()
                    elseif name:find("revolver") or name:find("gun") or name:find("pistol") then
                        roleCache[player] = "Sheriff"
                        UpdateESP()
                    end
                end
            end)
        end
    end
end

UpdatePlayerList()
UpdateESP()

-- ============================================
-- === ЗАПУСК ===
-- ============================================

print("========================================")
print("🔪 MM2 ESP + Shift Lock загружен!")
print("========================================")
print("📌 Функции:")
print("   👁️ ESP - обводка игроков + имена + роли")
print("   🎯 Hitbox - увеличенные головы")
print("   🎯 Shift Lock - выбор игрока из списка")
print("")
print("🔍 Новая логика ролей:")
print("   • Убийца = Knife в Backpack")
print("   • Шериф = Revolver в Backpack")
print("   • Роль определяется ПОСТОЯННО")
print("========================================")

end) -- Конец pcall
