--[[
    MM2 ESP + Hitbox + Shift Lock Script
    - Обводка Highlight вместо окон
    - Определение ролей по Backpack (Knife/Revolver)
    - Панель с убийцей и шерифом (копирование ника)
    - Хитбокс удара ножа
    - Очистка ролей при респавне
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

-- Проверяем ClipboardService
local hasClipboard = pcall(function()
    return game:GetService("ClipboardService")
end)
local ClipboardService = hasClipboard and game:GetService("ClipboardService") or nil

function CopyToClipboard(text)
    if ClipboardService then
        pcall(function()
            ClipboardService:SetClipboard(text)
            print("📋 Скопировано: " .. text)
        end)
    elseif setclipboard then
        pcall(function()
            setclipboard(text)
            print("📋 Скопировано через setclipboard: " .. text)
        end)
    else
        print("📋 [СКОПИРУЙТЕ ВРУЧНУЮ] " .. text)
    end
end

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

local espObjects = {}  -- Все объекты ESP (обводки + биллборды)
local hitboxObjects = {}
local isMinimized = false
local isDragging = false
local dragStart = nil
local startPos = nil
local guiClosed = false

-- Кеш ролей
local roleCache = {}
local currentMurderer = nil
local currentSheriff = nil

-- Для хитбокса удара
local knifeHitbox = nil
local knifeHitboxConnection = nil

-- Цвета ролей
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

-- Очистка ролей при респавне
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
-- === ESP (ОБВОДКА) ===
-- ============================================

function ClearESP()
    -- Удаляем все объекты ESP
    for _, obj in pairs(espObjects) do
        if obj and obj:IsDescendantOf(game) then
            obj:Destroy()
        end
    end
    espObjects = {}
    
    -- Также удаляем Highlight и Billboard напрямую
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
    
    -- Если ESP выключен - удаляем всё
    if not settings.espEnabled then
        ClearESP()
        return
    end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player ~= Player then
            local character = player.Character
            if not character then 
                -- Если персонажа нет - удаляем старые объекты ESP
                for i, obj in pairs(espObjects) do
                    if obj and obj.Name == "ESP_Highlight_" .. player.Name then
                        obj:Destroy()
                        espObjects[i] = nil
                    end
                end
                continue 
            end
            
            -- Удаляем старую обводку
            local oldHighlight = player:FindFirstChild("ESP_Highlight")
            if oldHighlight then oldHighlight:Destroy() end
            
            -- Удаляем старый биллборд
            local oldBillboard = character:FindFirstChild("ESP_Billboard")
            if oldBillboard then oldBillboard:Destroy() end
            
            -- Создаём обводку
            local highlight = Instance.new("Highlight")
            highlight.Name = "ESP_Highlight"
            highlight.Parent = character
            highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
            highlight.OutlineTransparency = 0
            highlight.FillTransparency = 0.7
            
            local role = GetPlayerRole(player)
            highlight.FillColor = ROLE_COLORS[role] or Color3.fromRGB(255, 255, 255)
            table.insert(espObjects, highlight)
            
            -- Создаём биллборд с именем и ролью
            local billboard = Instance.new("BillboardGui")
            billboard.Name = "ESP_Billboard"
            billboard.Size = UDim2.new(0, 200, 0, 30)
            billboard.StudsOffset = Vector3.new(0, 3.5, 0)
            billboard.MaxDistance = 1000
            billboard.AlwaysOnTop = true
            billboard.Parent = character
            table.insert(espObjects, billboard)
            
            local label = Instance.new("TextLabel")
            label.Name = "InfoLabel"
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
-- === ХИТБОКС УДАРА НОЖА ===
-- ============================================

function CreateKnifeHitbox()
    -- Удаляем старый хитбокс
    if knifeHitbox then
        knifeHitbox:Destroy()
        knifeHitbox = nil
    end
    if knifeHitboxConnection then
        knifeHitboxConnection:Disconnect()
        knifeHitboxConnection = nil
    end
    
    if not settings.hitboxEnabled then return end
    
    -- Ищем убийцу
    local murderer = currentMurderer
    if not murderer or not murderer.Character then return end
    
    -- Ищем нож в руках убийцы
    local knife = nil
    for _, child in pairs(murderer.Character:GetChildren()) do
        if child:IsA("Tool") and (child.Name:lower():find("knife") or child.Name:lower():find("blade")) then
            knife = child
            break
        end
    end
    
    if not knife then return end
    
    -- Создаём хитбокс (сферу вокруг ножа)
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
    
    -- Создаём свечение
    local highlight = Instance.new("Highlight")
    highlight.Name = "HitboxHighlight"
    highlight.Parent = hitbox
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.FillTransparency = 0.3
    highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
    highlight.OutlineTransparency = 0
    
    knifeHitbox = hitbox
    
    -- Обновляем позицию хитбокса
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
        
        -- Меняем размер в зависимости от анимации (если есть)
        if knife:FindFirstChild("AnimationTrack") then
            local anim = knife.AnimationTrack
            if anim.IsPlaying then
                hitbox.Size = Vector3.new(12, 12, 12)
            else
                hitbox.Size = Vector3.new(8, 8, 8)
            end
        end
    end)
end

function ToggleHitboxes(enabled)
    settings.hitboxEnabled = enabled
    
    if enabled then
        CreateKnifeHitbox()
        print("🔪 Хитбокс удара включён")
    else
        if knifeHitbox then
            knifeHitbox:Destroy()
            knifeHitbox = nil
        end
        if knifeHitboxConnection then
            knifeHitboxConnection:Disconnect()
            knifeHitboxConnection = nil
        end
        print("🔪 Хитбокс удара выключен")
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
    infoPanel.Size = UDim2.new(0, 250, 0, 80)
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
    title.Size = UDim2.new(1, 0, 0, 20)
    title.Position = UDim2.new(0, 0, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "🎯 ИНФОРМАЦИЯ О РОЛЯХ"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 12
    title.Font = Enum.Font.GothamBold
    title.Parent = infoPanel
    
    -- Убийца
    local murdererFrame = Instance.new("Frame")
    murdererFrame.Size = UDim2.new(1, 0, 0, 28)
    murdererFrame.Position = UDim2.new(0, 0, 0, 22)
    murdererFrame.BackgroundTransparency = 1
    murdererFrame.Parent = infoPanel
    
    local murdererIcon = Instance.new("TextLabel")
    murdererIcon.Size = UDim2.new(0, 20, 1, 0)
    murdererIcon.Position = UDim2.new(0, 5, 0, 0)
    murdererIcon.BackgroundTransparency = 1
    murdererIcon.Text = "🔪"
    murdererIcon.TextColor3 = Color3.fromRGB(255, 255, 255)
    murdererIcon.TextSize = 16
    murdererIcon.Font = Enum.Font.Gotham
    murdererIcon.Parent = murdererFrame
    
    murdererLabel = Instance.new("TextButton")
    murdererLabel.Size = UDim2.new(0, 180, 1, 0)
    murdererLabel.Position = UDim2.new(0, 30, 0, 0)
    murdererLabel.BackgroundTransparency = 1
    murdererLabel.Text = "Убийца: Неизвестен"
    murdererLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    murdererLabel.TextSize = 13
    murdererLabel.TextXAlignment = Enum.TextXAlignment.Left
    murdererLabel.Font = Enum.Font.GothamBold
    murdererLabel.BorderSizePixel = 0
    murdererLabel.Parent = murdererFrame
    
    local copyMurdererBtn = Instance.new("TextButton")
    copyMurdererBtn.Size = UDim2.new(0, 30, 1, -4)
    copyMurdererBtn.Position = UDim2.new(1, -35, 0, 2)
    copyMurdererBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    copyMurdererBtn.Text = "📋"
    copyMurdererBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    copyMurdererBtn.TextSize = 12
    copyMurdererBtn.Font = Enum.Font.GothamBold
    copyMurdererBtn.BorderSizePixel = 0
    copyMurdererBtn.AutoButtonColor = true
    copyMurdererBtn.Parent = murdererFrame
    
    local copyCorner = Instance.new("UICorner")
    copyCorner.CornerRadius = UDim.new(0, 4)
    copyCorner.Parent = copyMurdererBtn
    
    copyMurdererBtn.MouseButton1Click:Connect(function()
        if currentMurderer then
            CopyToClipboard(currentMurderer.Name)
            copyMurdererBtn.Text = "✅"
            task.wait(0.5)
            copyMurdererBtn.Text = "📋"
        else
            print("❌ Убийца не найден")
        end
    end)
    
    -- Шериф
    local sheriffFrame = Instance.new("Frame")
    sheriffFrame.Size = UDim2.new(1, 0, 0, 28)
    sheriffFrame.Position = UDim2.new(0, 0, 0, 50)
    sheriffFrame.BackgroundTransparency = 1
    sheriffFrame.Parent = infoPanel
    
    local sheriffIcon = Instance.new("TextLabel")
    sheriffIcon.Size = UDim2.new(0, 20, 1, 0)
    sheriffIcon.Position = UDim2.new(0, 5, 0, 0)
    sheriffIcon.BackgroundTransparency = 1
    sheriffIcon.Text = "⭐"
    sheriffIcon.TextColor3 = Color3.fromRGB(255, 255, 255)
    sheriffIcon.TextSize = 16
    sheriffIcon.Font = Enum.Font.Gotham
    sheriffIcon.Parent = sheriffFrame
    
    sheriffLabel = Instance.new("TextButton")
    sheriffLabel.Size = UDim2.new(0, 180, 1, 0)
    sheriffLabel.Position = UDim2.new(0, 30, 0, 0)
    sheriffLabel.BackgroundTransparency = 1
    sheriffLabel.Text = "Шериф: Неизвестен"
    sheriffLabel.TextColor3 = Color3.fromRGB(100, 150, 255)
    sheriffLabel.TextSize = 13
    sheriffLabel.TextXAlignment = Enum.TextXAlignment.Left
    sheriffLabel.Font = Enum.Font.GothamBold
    sheriffLabel.BorderSizePixel = 0
    sheriffLabel.Parent = sheriffFrame
    
    local copySheriffBtn = Instance.new("TextButton")
    copySheriffBtn.Size = UDim2.new(0, 30, 1, -4)
    copySheriffBtn.Position = UDim2.new(1, -35, 0, 2)
    copySheriffBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    copySheriffBtn.Text = "📋"
    copySheriffBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    copySheriffBtn.TextSize = 12
    copySheriffBtn.Font = Enum.Font.GothamBold
    copySheriffBtn.BorderSizePixel = 0
    copySheriffBtn.AutoButtonColor = true
    copySheriffBtn.Parent = sheriffFrame
    
    local copyCorner2 = Instance.new("UICorner")
    copyCorner2.CornerRadius = UDim.new(0, 4)
    copyCorner2.Parent = copySheriffBtn
    
    copySheriffBtn.MouseButton1Click:Connect(function()
        if currentSheriff then
            CopyToClipboard(currentSheriff.Name)
            copySheriffBtn.Text = "✅"
            task.wait(0.5)
            copySheriffBtn.Text = "📋"
        else
            print("❌ Шериф не найден")
        end
    end)
end

function UpdateInfoPanel()
    if not infoPanel then return end
    
    if currentMurderer then
        murdererLabel.Text = "Убийца: " .. currentMurderer.Name
        murdererLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
    else
        murdererLabel.Text = "Убийца: Неизвестен"
        murdererLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
    end
    
    if currentSheriff then
        sheriffLabel.Text = "Шериф: " .. currentSheriff.Name
        sheriffLabel.TextColor3 = Color3.fromRGB(50, 150, 255)
    else
        sheriffLabel.Text = "Шериф: Неизвестен"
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
local espToggle = CreateToggle("👁️ ESP (обводка + имена)", Color3.fromRGB(60, 60, 60), true, function(on)
    settings.espEnabled = on
    if not on then
        ClearESP()
    else
        UpdateESP()
    end
    print("ESP: " .. (on and "ВКЛ" or "ВЫКЛ"))
end)

-- Hitbox Toggle
local hitboxToggle = CreateToggle("🔪 Hitbox (зона удара ножа)", Color3.fromRGB(60, 60, 60), false, function(on)
    ToggleHitboxes(on)
    print("Hitbox: " .. (on and "ВКЛ" or "ВЫКЛ"))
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
    if guiClosed then return end
    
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
clearShiftBtn.Font = Enum.Font.GothamBoldclearShiftBtn.BorderSizePixel = 0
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
-- === СОЗДАНИЕ ИНФО ПАНЕЛИ ===
-- ============================================

CreateInfoPanel()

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

-- ============================================
-- === ЗАКРЫТИЕ ОКНА ===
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
    if StarterGuiCopy then StarterGuiCopy:Destroy() end
    
    print("🔪 MM2 ESP закрыт")
end)

-- ============================================
-- === ОБНОВЛЕНИЕ ===
-- ============================================

-- Обновление ESP
RunService.Heartbeat:Connect(function()
    if guiClosed then return end
    UpdateESP()
end)

-- Обновление ролей
RunService.Stepped:Connect(function()
    if guiClosed then return end
    UpdateRoleCache()
end)

-- При добавлении игрока
Players.PlayerAdded:Connect(function(player)
    if guiClosed then return end
    roleCache[player] = nil
    UpdatePlayerList()
    UpdateRoleCache()
end)

-- При удалении игрока
Players.PlayerRemoving:Connect(function(player)
    if guiClosed then return end
    roleCache[player] = nil
    UpdatePlayerList()
    UpdateRoleCache()
end)

-- Очистка ролей при респавне (CharacterAdded)
for _, player in pairs(Players:GetPlayers()) do
    if player ~= Player then
        player.CharacterAdded:Connect(function()
            ClearPlayerRole(player)
        end)
    end
end

-- Подписываемся на изменения в Backpack
for _, player in pairs(Players:GetPlayers()) do
    if player ~= Player then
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
                -- Очищаем кеш при потере оружия (возможно респавн)
                ClearPlayerRole(player)
            end)
        end
    end
end

-- Обновляем хитбокс при смене убийцы
RunService.Heartbeat:Connect(function()
    if guiClosed then return end
    if settings.hitboxEnabled then
        -- Проверяем, изменился ли убийца
        local newMurderer = currentMurderer
        if newMurderer ~= knifeHitbox and knifeHitbox then
            -- Убийца изменился - пересоздаём хитбокс
            CreateKnifeHitbox()
        end
    end
end)

UpdatePlayerList()
UpdateRoleCache()
UpdateESP()

print("========================================")
print("🔪 MM2 ESP + Shift Lock загружен!")
print("========================================")
print("📌 Функции:")
print("   👁️ ESP - обводка + имена + роли")
print("   🔪 Hitbox - зона удара ножа")
print("   🎯 Shift Lock - выбор игрока из списка")
print("   📋 Копирование ников - кнопка 📋")
print("")
print("🔍 Определение ролей:")
print("   • Убийца = Knife в Backpack")
print("   • Шериф = Revolver в Backpack")
print("   • Роли ОБНОВЛЯЮТСЯ при респавне")
print("")
print("📌 Инфо-панель в левом верхнем углу:")
print("   • Показывает убийцу и шерифа")
print("   • Кнопка 📋 копирует ник")
print("========================================")

end) -- Конец pcall
