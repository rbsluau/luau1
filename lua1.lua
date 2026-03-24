local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local flying = false
local flySpeed = 90

local character
local humanoid
local hrp

local bodyVelocity
local bodyGyro
local flyConnection
local noclipConnection
local flyParticles

local keys = {
	W = false,
	A = false,
	S = false,
	D = false
}

local function getCharacter()
	character = player.Character or player.CharacterAdded:Wait()
	humanoid = character:WaitForChild("Humanoid")
	hrp = character:WaitForChild("HumanoidRootPart")
end

getCharacter()

local gui = Instance.new("ScreenGui")
gui.Name = "FlyFireGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local flyButton = Instance.new("TextButton")
flyButton.Name = "FlyButton"
flyButton.Size = UDim2.new(0, 160, 0, 50)
flyButton.Position = UDim2.new(0, 20, 0.5, -60)
flyButton.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
flyButton.BorderSizePixel = 0
flyButton.TextColor3 = Color3.fromRGB(255, 255, 255)
flyButton.Font = Enum.Font.GothamBold
flyButton.TextSize = 20
flyButton.Text = "FLY: OFF"
flyButton.Parent = gui

local flyCorner = Instance.new("UICorner")
flyCorner.CornerRadius = UDim.new(0, 12)
flyCorner.Parent = flyButton

local flyStroke = Instance.new("UIStroke")
flyStroke.Thickness = 2
flyStroke.Color = Color3.fromRGB(80, 80, 80)
flyStroke.Parent = flyButton

local fireButton = Instance.new("TextButton")
fireButton.Name = "FireButton"
fireButton.Size = UDim2.new(0, 160, 0, 50)
fireButton.Position = UDim2.new(0, 20, 0.5, 10)
fireButton.BackgroundColor3 = Color3.fromRGB(120, 50, 20)
fireButton.BorderSizePixel = 0
fireButton.TextColor3 = Color3.fromRGB(255, 255, 255)
fireButton.Font = Enum.Font.GothamBold
fireButton.TextSize = 20
fireButton.Text = "FIRE"
fireButton.Parent = gui

local fireCorner = Instance.new("UICorner")
fireCorner.CornerRadius = UDim.new(0, 12)
fireCorner.Parent = fireButton

local fireStroke = Instance.new("UIStroke")
fireStroke.Thickness = 2
fireStroke.Color = Color3.fromRGB(255, 140, 60)
fireStroke.Parent = fireButton

local function setFlyButton(state)
	if state then
		flyButton.Text = "FLY: ON"
		flyButton.BackgroundColor3 = Color3.fromRGB(25, 85, 35)
		flyStroke.Color = Color3.fromRGB(120, 255, 140)
	else
		flyButton.Text = "FLY: OFF"
		flyButton.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
		flyStroke.Color = Color3.fromRGB(80, 80, 80)
	end
end

local function setNoclip(state)
	if not character then return end
	for _, v in ipairs(character:GetDescendants()) do
		if v:IsA("BasePart") then
			v.CanCollide = not state
		end
	end
end

local function createParticles()
	if flyParticles or not hrp then return end
	flyParticles = Instance.new("ParticleEmitter")
	flyParticles.Name = "FlyParticles"
	flyParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	flyParticles.Rate = 120
	flyParticles.Lifetime = NumberRange.new(0.3, 0.7)
	flyParticles.Speed = NumberRange.new(1, 4)
	flyParticles.SpreadAngle = Vector2.new(180, 180)
	flyParticles.Rotation = NumberRange.new(0, 360)
	flyParticles.RotSpeed = NumberRange.new(-120, 120)
	flyParticles.LightEmission = 1
	flyParticles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(1, 0)
	})
	flyParticles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1)
	})
	flyParticles.Color = ColorSequence.new(Color3.fromRGB(120, 220, 255), Color3.fromRGB(255, 255, 255))
	flyParticles.Parent = hrp
end

local function removeParticles()
	if flyParticles then
		flyParticles:Destroy()
		flyParticles = nil
	end
end

local function stopFly()
	flying = false
	setFlyButton(false)

	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end

	if noclipConnection then
		noclipConnection:Disconnect()
		noclipConnection = nil
	end

	if bodyVelocity then
		bodyVelocity:Destroy()
		bodyVelocity = nil
	end

	if bodyGyro then
		bodyGyro:Destroy()
		bodyGyro = nil
	end

	if humanoid then
		humanoid.PlatformStand = false
		humanoid.AutoRotate = true
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end

	setNoclip(false)
	removeParticles()
end

local function startFly()
	getCharacter()

	if bodyVelocity then bodyVelocity:Destroy() end
	if bodyGyro then bodyGyro:Destroy() end

	flying = true
	setFlyButton(true)

	humanoid.PlatformStand = true
	humanoid.AutoRotate = false
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	bodyVelocity = Instance.new("BodyVelocity")
	bodyVelocity.Name = "FlyVelocity"
	bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
	bodyVelocity.P = 100000
	bodyVelocity.Velocity = Vector3.zero
	bodyVelocity.Parent = hrp

	bodyGyro = Instance.new("BodyGyro")
	bodyGyro.Name = "FlyGyro"
	bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
	bodyGyro.P = 100000
	bodyGyro.D = 1000
	bodyGyro.CFrame = hrp.CFrame
	bodyGyro.Parent = hrp

	createParticles()

	noclipConnection = RunService.Stepped:Connect(function()
		if flying then
			setNoclip(true)
		end
	end)

	flyConnection = RunService.RenderStepped:Connect(function()
		if not flying then return end
		if not character or not character.Parent or not hrp or not hrp.Parent or not humanoid or humanoid.Health <= 0 then
			stopFly()
			return
		end

		local camCF = camera.CFrame
		local look = camCF.LookVector
		local right = camCF.RightVector

		local moveDir = Vector3.zero

		if keys.W then
			moveDir += look
		end
		if keys.S then
			moveDir -= look
		end
		if keys.A then
			moveDir -= right
		end
		if keys.D then
			moveDir += right
		end

		if moveDir.Magnitude > 0 then
			moveDir = moveDir.Unit * flySpeed
		end

		bodyVelocity.Velocity = moveDir
		bodyGyro.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + look)
	end)
end

local function toggleFly()
	if flying then
		stopFly()
	else
		startFly()
	end
end

local function spawnFire()
	getCharacter()

	local firePart = Instance.new("Part")
	firePart.Name = "SpawnedFire"
	firePart.Size = Vector3.new(4, 1, 4)
	firePart.Anchored = true
	firePart.CanCollide = false
	firePart.Material = Enum.Material.Neon
	firePart.Color = Color3.fromRGB(255, 120, 0)
	firePart.CFrame = hrp.CFrame * CFrame.new(3, -2, 0)
	firePart.Parent = workspace

	local fire = Instance.new("Fire")
	fire.Heat = 12
	fire.Size = 10
	fire.Color = Color3.fromRGB(255, 140, 0)
	fire.SecondaryColor = Color3.fromRGB(255, 255, 0)
	fire.Parent = firePart

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 0)
	light.Brightness = 3
	light.Range = 14
	light.Parent = firePart

	Debris:AddItem(firePart, 10)
end

flyButton.MouseButton1Click:Connect(toggleFly)
fireButton.MouseButton1Click:Connect(spawnFire)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.W then
		keys.W = true
	elseif input.KeyCode == Enum.KeyCode.A then
		keys.A = true
	elseif input.KeyCode == Enum.KeyCode.S then
		keys.S = true
	elseif input.KeyCode == Enum.KeyCode.D then
		keys.D = true
	elseif input.KeyCode == Enum.KeyCode.F then
		toggleFly()
	end
end)

UserInputService.InputEnded:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.W then
		keys.W = false
	elseif input.KeyCode == Enum.KeyCode.A then
		keys.A = false
	elseif input.KeyCode == Enum.KeyCode.S then
		keys.S = false
	elseif input.KeyCode == Enum.KeyCode.D then
		keys.D = false
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.2)
	getCharacter()
	for k in pairs(keys) do
		keys[k] = false
	end
	if flying then
		stopFly()
	end
end)
