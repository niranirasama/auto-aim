-- 初期ロード
if not game:IsLoaded() then
    game.Loaded:Wait()
end

local player = game.Players.LocalPlayer
local camera = workspace.CurrentCamera
local runService = game:GetService("RunService")

local aimEnabled = false
local strength = 1000 -- 1〜2000
local fovSize = 220

-- UI
local gui = Instance.new("ScreenGui", game.CoreGui)

local toggle = Instance.new("TextButton", gui)
toggle.Size = UDim2.new(0,120,0,40)
toggle.Position = UDim2.new(0,10,0,10)
toggle.Text = "AIM: OFF"
toggle.BackgroundColor3 = Color3.fromRGB(30,30,30)
toggle.TextColor3 = Color3.new(1,1,1)

local strengthBox = Instance.new("TextBox", gui)
strengthBox.Size = UDim2.new(0,120,0,35)
strengthBox.Position = UDim2.new(0,10,0,60)
strengthBox.Text = tostring(strength)
strengthBox.PlaceholderText = "1-2000"
strengthBox.BackgroundColor3 = Color3.fromRGB(30,30,30)
strengthBox.TextColor3 = Color3.new(1,1,1)
strengthBox.TextScaled = true

strengthBox.FocusLost:Connect(function()
    local val = tonumber(strengthBox.Text)
    if val and val >= 1 and val <= 2000 then
        strength = val
    else
        strengthBox.Text = tostring(strength)
    end
end)

toggle.MouseButton1Click:Connect(function()
    aimEnabled = not aimEnabled
    toggle.Text = aimEnabled and "AIM: ON" or "AIM: OFF"
end)

-- FOV（枠のみ）
local fov = Instance.new("Frame", gui)
fov.Size = UDim2.new(0, fovSize*2, 0, fovSize*2)
fov.Position = UDim2.new(0.5, -fovSize, 0.5, -fovSize)
fov.BackgroundTransparency = 1

local corner = Instance.new("UICorner", fov)
corner.CornerRadius = UDim.new(1,0)

local stroke = Instance.new("UIStroke", fov)
stroke.Color = Color3.new(1,1,1)
stroke.Thickness = 2

-- 🔥 一番近い敵（壁無視）
local function getClosestTarget()
    local closest = nil
    local shortest = math.huge

    for _, v in pairs(game.Players:GetPlayers()) do
        if v ~= player and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
            if v.Team == player.Team or v.TeamColor == player.TeamColor then
                continue
            end

            local root = v.Character.HumanoidRootPart
            local dist = (camera.CFrame.Position - root.Position).Magnitude

            if dist < shortest then
                shortest = dist
                closest = v
            end
        end
    end

    return closest
end

-- 🔥 ガタガタ防止
local currentLook = camera.CFrame.LookVector

-- メイン
runService.RenderStepped:Connect(function()

    fov.Position = UDim2.new(0.5, -fovSize, 0.5, -fovSize)

    if not aimEnabled then return end

    -- 🔥 毎フレーム一番近い敵取得（←これが重要）
    local target = getClosestTarget()

    if target and target.Character then
        local root = target.Character:FindFirstChild("HumanoidRootPart")
        local head = target.Character:FindFirstChild("Head")

        if root then
            -- 🎯 ヘッド率20%
            local aimPart = (math.random(1,100) <= 20 and head) and head or root

            local velocity = root.Velocity

            -- 🔥 予測（強め）
            local predicted = aimPart.Position + (velocity * 0.13)

            -- 🔥 微ズレ（超弱くして安定）
            predicted = predicted + Vector3.new(
                math.random(-1,1)/300,
                math.random(-1,1)/300,
                math.random(-1,1)/300
            )

            local direction = (predicted - camera.CFrame.Position).Unit

            -- 🔥 距離で自然な吸い付き
            local distance = (camera.CFrame.Position - root.Position).Magnitude
            local smooth = math.clamp(strength / 3000, 0.06, 0.25)
            smooth = smooth * math.clamp(300 / distance, 0.5, 1)

            -- 🔥 超重要：ブレ防止
            currentLook = currentLook:Lerp(direction, smooth)

            camera.CFrame = CFrame.new(
                camera.CFrame.Position,
                camera.CFrame.Position + currentLook
            )
        end
    end
end)
