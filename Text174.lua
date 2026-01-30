-- ===============================
-- LIGHT AIMBOT + FOV (TOGGLE)
-- ===============================

if not game:IsLoaded() then game.Loaded:Wait() end

-- ===== TOGGLE GLOBAL =====
_G.LightAimbot = not _G.LightAimbot

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ===== LIMPIAR SI SE APAGA =====
if not _G.LightAimbot then
    if _G.AimbotConn then
        _G.AimbotConn:Disconnect()
        _G.AimbotConn = nil
    end

    if _G.FOVCircle then
        _G.FOVCircle:Remove()
        _G.FOVCircle = nil
    end

    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if pg and pg:FindFirstChild("AimbotFOVGui") then
        pg.AimbotFOVGui:Destroy()
    end

    return
end

-- ===== CONFIG =====
local FOV = 150
local SMOOTH = 0.08
local incluirNPCs = true

-- ===== GUI =====
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AimbotFOVGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local box = Instance.new("TextBox")
box.Parent = ScreenGui
box.Size = UDim2.new(0,120,0,35)
box.Position = UDim2.new(0.02,0,0.15,0)
box.BackgroundColor3 = Color3.fromRGB(30,30,30)
box.BorderSizePixel = 0
box.TextColor3 = Color3.new(1,1,1)
box.Font = Enum.Font.SourceSansBold
box.TextSize = 18
box.Text = tostring(FOV)
box.ClearTextOnFocus = false
box.PlaceholderText = "FOV"

box.FocusLost:Connect(function()
    local val = tonumber(box.Text)
    if val then
        FOV = math.clamp(val,30,600)
        box.Text = tostring(FOV)
    end
end)

-- ===== CÍRCULO FOV =====
local circle = Drawing.new("Circle")
circle.Thickness = 2
circle.NumSides = 64
circle.Color = Color3.new(1,1,1)
circle.Filled = false
circle.Visible = true
_G.FOVCircle = circle

RunService.RenderStepped:Connect(function()
    if not _G.LightAimbot then return end
    circle.Radius = FOV
    circle.Position = Vector2.new(
        Camera.ViewportSize.X/2,
        Camera.ViewportSize.Y/2
    )
end)

-- ===== ENEMIGOS =====
local function getEnemies()
    local list = {}

    -- Players
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            local head = plr.Character:FindFirstChild("Head")
            if hum and hum.Health > 0 and head then
                table.insert(list, head)
            end
        end
    end

    -- NPCs
    if incluirNPCs then
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Model")
            and obj:FindFirstChild("Humanoid")
            and obj:FindFirstChild("Head")
            and not Players:GetPlayerFromCharacter(obj) then
                if obj.Humanoid.Health > 0 then
                    table.insert(list, obj.Head)
                end
            end
        end
    end

    return list
end

-- ===== VISIBILIDAD REAL (NO PAREDES) =====
local function visible(part)
    local origin = Camera.CFrame.Position
    local dir = part.Position - origin

    local params = RaycastParams.new()
    params.FilterDescendantsInstances = {LocalPlayer.Character}
    params.FilterType = Enum.RaycastFilterType.Blacklist

    local ray = workspace:Raycast(origin, dir, params)
    return ray and ray.Instance:IsDescendantOf(part.Parent)
end

-- ===== DENTRO DEL FOV =====
local function inFOV(pos)
    local screen, onScreen = Camera:WorldToViewportPoint(pos)
    if not onScreen then return false end

    local center = Vector2.new(
        Camera.ViewportSize.X/2,
        Camera.ViewportSize.Y/2
    )

    return (Vector2.new(screen.X, screen.Y) - center).Magnitude <= FOV
end

-- ===== MEJOR OBJETIVO =====
local function getTarget()
    local best
    local shortest = math.huge

    for _, head in ipairs(getEnemies()) do
        if visible(head) and inFOV(head.Position) then
            local dist = (head.Position - Camera.CFrame.Position).Magnitude
            if dist < shortest then
                shortest = dist
                best = head
            end
        end
    end

    return best
end

-- ===== AIMBOT (LIGERO Y CONTINUO) =====
_G.AimbotConn = RunService.RenderStepped:Connect(function()
    if not _G.LightAimbot then return end

    local target = getTarget()
    if target then
        Camera.CFrame = Camera.CFrame:Lerp(
            CFrame.lookAt(Camera.CFrame.Position, target.Position),
            SMOOTH
        )
    end
end)
