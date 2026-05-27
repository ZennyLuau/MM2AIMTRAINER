local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local player = Players.LocalPlayer

-- ==========================================
-- [SETTINGS] 
-- ==========================================
local PREDICTION_FACTOR = 0.15 
local SOUND_ID = "rbxassetid://3294823185"

-- ==========================================
-- 1. Create the Main GUI Container
-- ==========================================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AutoAimGunGui"
screenGui.ResetOnSpawn = false

local success = pcall(function()
    screenGui.Parent = game:GetService("CoreGui")
end)
if not success then
    screenGui.Parent = player:WaitForChild("PlayerGui")
end

-- ==========================================
-- 2. Loading Screen Setup
-- ==========================================
local loadingFrame = Instance.new("Frame")
loadingFrame.Size = UDim2.new(1, 0, 1, 0)
loadingFrame.Position = UDim2.new(0, 0, 0, 0)
loadingFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
loadingFrame.ZIndex = 10
loadingFrame.Parent = screenGui

local loadingText = Instance.new("TextLabel")
loadingText.Size = UDim2.new(0, 300, 0, 50)
loadingText.Position = UDim2.new(0.5, -150, 0.5, -25)
loadingText.BackgroundTransparency = 1
loadingText.TextColor3 = Color3.fromRGB(255, 255, 255)
loadingText.Font = Enum.Font.GothamBold
loadingText.TextSize = 30
loadingText.Text = "Loading Script..."
loadingText.ZIndex = 11
loadingText.Parent = loadingFrame

-- ==========================================
-- 3. Circular Shoot Button Setup
-- ==========================================
local shootButton = Instance.new("TextButton")
shootButton.Name = "ShootButton"
shootButton.Size = UDim2.new(0, 90, 0, 90)
shootButton.Position = UDim2.new(0.5, -45, 0.7, 0)
shootButton.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
shootButton.TextColor3 = Color3.fromRGB(255, 255, 255)
shootButton.Font = Enum.Font.GothamBold
shootButton.Text = "🔫"
shootButton.TextSize = 35
shootButton.Visible = false
shootButton.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = shootButton

local pingLabel = Instance.new("TextLabel")
pingLabel.Size = UDim2.new(1, 0, 0, 20)
pingLabel.Position = UDim2.new(0, 0, 0.7, 0)
pingLabel.BackgroundTransparency = 1
pingLabel.TextColor3 = Color3.fromRGB(0, 255, 100)
pingLabel.Font = Enum.Font.GothamBold
pingLabel.TextSize = 12
pingLabel.Text = "Ping: --"
pingLabel.Parent = shootButton

local stroke = Instance.new("UIStroke")
stroke.Thickness = 3
stroke.Color = Color3.fromRGB(200, 0, 0)
stroke.Parent = shootButton

-- ==========================================
-- 4. Play Audio & Loading Animation
-- ==========================================
task.spawn(function()
    local loadSound = Instance.new("Sound")
    loadSound.SoundId = SOUND_ID
    loadSound.Volume = 1
    loadSound.Parent = SoundService
    loadSound:Play()
    
    task.wait(2.5)
    
    local tweenInfo = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local fadeFrame = TweenService:Create(loadingFrame, tweenInfo, {BackgroundTransparency = 1})
    local fadeText = TweenService:Create(loadingText, tweenInfo, {TextTransparency = 1})
    
    fadeFrame:Play()
    fadeText:Play()
    
    shootButton.Visible = true
    
    fadeFrame.Completed:Wait()
    loadingFrame:Destroy()
    loadSound:Destroy()
end)

-- ==========================================
-- 5. Dragging Logic
-- ==========================================
local dragging, dragInput, dragStart, startPos

shootButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = shootButton.Position
        
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

shootButton.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        shootButton.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

-- ==========================================
-- 6. Auto Ping Detection
-- ==========================================
task.spawn(function()
    while task.wait(1) do
        pcall(function()
            local ping = math.floor(player:GetNetworkPing() * 1000)
            pingLabel.Text = ping .. " ms"
            
            if ping < 100 then
                pingLabel.TextColor3 = Color3.fromRGB(0, 255, 100)
            elseif ping < 200 then
                pingLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
            else
                pingLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
            end
        end)
    end
end)

-- ==========================================
-- 7. Target Acquisition Logic
-- ==========================================
local function getClosestTarget()
    -- Priority 1: The Rigs Murderer
    local rigs = Workspace:FindFirstChild("Rigs")
    local murderer = rigs and rigs:FindFirstChild("Murderer")
    if murderer and murderer:FindFirstChild("HumanoidRootPart") then
        local hum = murderer:FindFirstChild("Humanoid")
        if hum and hum.Health > 0 then
            return murderer.HumanoidRootPart
        end
    end

    -- Priority 2: Closest Player (excluding yourself)
    local closestPart = nil
    local shortestDistance = math.huge
    local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")

    if myRoot then
        for _, otherPlayer in ipairs(Players:GetPlayers()) do
            -- Ensure it's not you, and they have a valid character
            if otherPlayer ~= player and otherPlayer.Character and otherPlayer.Character:FindFirstChild("HumanoidRootPart") then
                local hum = otherPlayer.Character:FindFirstChild("Humanoid")
                -- Ensure they are alive
                if hum and hum.Health > 0 then
                    local distance = (myRoot.Position - otherPlayer.Character.HumanoidRootPart.Position).Magnitude
                    if distance < shortestDistance then
                        shortestDistance = distance
                        closestPart = otherPlayer.Character.HumanoidRootPart
                    end
                end
            end
        end
    end
    
    return closestPart
end

-- ==========================================
-- 8. Accurate Shooting & Auto-Pull Logic
-- ==========================================
shootButton.MouseButton1Click:Connect(function()
    local character = player.Character or player.CharacterAdded:Wait()
    local gun = character:FindFirstChild("Gun")
    
    if not gun then
        pcall(function()
            player.Lock:FireServer()
        end)
        
        local timeout = tick()
        repeat
            task.wait(0.05)
            gun = character:FindFirstChild("Gun")
        until gun or (tick() - timeout) > 1.5
    end
    
    if gun and gun:FindFirstChild("GunServer") then
        local targetRoot = getClosestTarget()
        
        if targetRoot then
            local velocity = targetRoot.AssemblyLinearVelocity
            local predictedPosition = targetRoot.Position + (velocity * PREDICTION_FACTOR)
            
            pcall(function()
                gun.GunServer.ShootStart:FireServer(predictedPosition)
            end)
        else
            warn("No valid targets (Murderer or Players) found nearby!")
        end
    else
        warn("Failed to equip gun or GunServer is missing!")
    end
end)

