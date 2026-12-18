local WSEngineFolder = Hidden:WaitChild("WSEngine")
local ConfigModule = require(WSEngineFolder.WSEConfigModule)
local Scripts = WSEngineFolder.Weapon.Scripts
local ViewmodelFolder = WSEngineFolder.Misc.Viewmodel
local CurrentCamera = Environment.CurrentCamera
local Player = Players.LocalPlayer

local EnabledMeshAnimationViewmodel = ConfigModule.EnabledMeshAnimationViewmodel
local MeshAnimationReloadName = ConfigModule.MeshAnimationViewmodelReloadName
local MeshAnimationShootName = ConfigModule.MeshAnimationViewmodelShootName

local DestroyViewModel = ConfigModule.DestroyViewModel
local EnabledViewModels = ConfigModule.EnabledViewModels
local ViewmodelArmsColor = ConfigModule.ViewmodelArmsColor
local ViewmodelBaseOffset = ConfigModule.ViewmodelBaseOffset
local EnabledShellBullet = ConfigModule.EnabledShellBullet
local SmoothAimSpeed = ConfigModule.ViewmodelSmoothAimSpeed

local IsLoadedViewmodel = false
local recoil = 0
local recoilTarget = 0
local idleTime = 0
local bobTime = 0
local sway = Vector3.Zero

local lastRotation = CurrentCamera.Rotation

-- Create LoadedViewmodel Folder 
-- (Note: A folder will be created to store the viewmodels so they can be reused.)
if EnabledViewModels and not DestroyViewModel then
	local FolderSaved = Instance.New("Folder")
	FolderSaved.Name = "LoadedViewmodel"
	FolderSaved.Parent = ViewmodelFolder
end

local WeaponControllerViewmodel = {}
WeaponControllerViewmodel.__index = WeaponControllerViewmodel

-- Create viewmodel
function WeaponControllerViewmodel.new(ToolWeapon: Tool)
	local Configuration = ToolWeapon.Configuration
	local ViewmodelValue = Configuration.Viewmodel
	local ViewmodelCloned
	
	if EnabledViewModels and not DestroyViewModel then
    ViewmodelCloned = ViewmodelFolder.LoadedViewmodel:FindChild(ViewmodelValue.Value.Name)
    if not ViewmodelCloned then
        ViewmodelCloned = ViewmodelValue.Value:Clone()
      --  ViewmodelCloned.Parent = ViewmodelFolder.LoadedViewmodel
    end
	else
    ViewmodelCloned = not DestroyViewModel and ViewmodelValue.Value or ViewmodelValue.Value:Clone()
	end

	local self = {
		Weapon = ToolWeapon,
		Viewmodel = ViewmodelCloned,
		Config = ToolWeapon.Configuration,
		ModelFPS = ViewmodelCloned.ModelFPS,
		AimPoint = ViewmodelCloned:FindChild("AimPoint") or nil,
		RecoilVisualWeapon = Configuration.Viewmodel.RecoilVisualWeapon
				and Configuration.Viewmodel.RecoilVisualWeapon.Value
			or 1.3,
		AimEnabled = false,
		Connections = {},
		SaveTransparencyNoFPS = {},
		CachedWeaponParts = {},
	}
	setmetatable(self, WeaponControllerViewmodel)
	self:initialize()

	return self
end

--- Sway
local function NormalizeAngle(angle)
	angle = (angle + 180) % 360 - 180
	return angle
end

local function GetSway(dt)
	local currentRotation = CurrentCamera.Rotation

	local delta = Vector3.New(
		NormalizeAngle(currentRotation.X - lastRotation.X),
		NormalizeAngle(currentRotation.Y - lastRotation.Y),
		0
	)
	lastRotation = currentRotation

	local target = Vector3.New(-delta.Y * 0.01, delta.X * 0.01, 0)
	local alpha = math.min(dt * 5, 1)

	sway = sway:Lerp(target, alpha)
	return sway
end

-- idle and bobbing
local function GetIdleMovement(aim, dt)
	idleTime += dt * 0.5
	local idleX = aim and math.sin(idleTime) * 0.0005 or math.sin(idleTime) * 0.01
	local idleY = aim and math.cos(idleTime * 2) * 0.0001 or math.cos(idleTime * 2) * 0.01
	
	return Vector3.New(idleX, idleY, 0)
end

local function GetBobbing(Velocity, aim, dt)
	bobTime += dt * 9
	local speedMultiplier = math.clamp(Velocity / 25, 0, 1)
	local TimerMove = aim and 0.002 * speedMultiplier or 0.015 * speedMultiplier

	local bobX = math.sin(bobTime) * TimerMove
	local bobY = math.abs(math.cos(bobTime)) * TimerMove

	return Vector3.New(bobX, bobY, 0)
end

-- Cache Visible
local function BuildCache(Weapon, self)
	for _, obj in ipairs(Weapon:GetDescendants()) do
		if obj.ClassName == "Mesh" or obj.ClassName == "Part" then
			table.insert(self.CachedWeaponParts, obj)
		end
	end
end

local function ToolWeaponVisible(self, Bool)
	for _, Weapons in self.CachedWeaponParts do
		if Weapons.ClassName == "Mesh" then
			Weapons.UsePartColor = not Bool
		end
	
		local WeaponColor = Weapons.Color
    local Transparency = Bool and self.SaveTransparencyNoFPS[Weapons] or 0
		
    Weapons.Color = Color.New(WeaponColor.R,WeaponColor.G,WeaponColor.B, Transparency)
	end
end

local function ViewmodelImagen3D(Viewmodel, Bool)
	for _, Image3DS in ipairs(Viewmodel:GetDescendants()) do
		if Image3DS.ClassName == "Image3D" then
			Image3DS.Visible = Bool
		end
	end
end

-- Zoom
function WeaponControllerViewmodel:ZoomIn()
	if self.Viewmodel then
		self.AimEnabled = true
	end
end
function WeaponControllerViewmodel:ZoomOut()
	if self.Viewmodel then
		self.AimEnabled = false
	end
end

-- Mesh Animation
function MeshStopAnimation(ModelFPS)
	if not EnabledMeshAnimationViewmodel then return end
	for _, Meshs in (ModelFPS:GetDescendants()) do
		if Meshs.ClassName == "Mesh" and Meshs.IsAnimationPlaying then
			Meshs:StopAnimation()
		end
	end
end

function MeshPlayAnimation(ModelFPS, Name, Time, Loop)
	if not EnabledMeshAnimationViewmodel or Name == nil then return end
	for _, Meshs in (ModelFPS:GetDescendants()) do
		if Meshs.ClassName == "Mesh" then
			Meshs:PlayAnimation(Name, Time, Loop)
		end
	end
end

-- Reload
function WeaponControllerViewmodel:Reload()
	local ModelFPS = self.ModelFPS
	for _, TableName in ipairs(MeshAnimationReloadName) do
		if TableName then
			MeshPlayAnimation(ModelFPS, TableName, 1, false)
		end
	end
end

-- Update
function WeaponControllerViewmodel:update(dt: number)
	local Viewmodel = self.Viewmodel
	if not Viewmodel or not Viewmodel.Parent or not CurrentCamera.IsFirstPerson or not IsLoadedViewmodel then
		return
	end

	-- Weapon recoil
	local speedRecoil = math.min(dt * 20, 1)
	recoil += (recoilTarget - recoil) * speedRecoil --0.3
	recoilTarget += (0 - recoilTarget) * speedRecoil

	local swayOffset = GetSway(dt)
	local moveOffset
	local velocity = Player.Velocity.Magnitude

	local Aim = self.AimPoint and self.AimEnabled
	if velocity > 0.1 then
		moveOffset = GetBobbing(velocity, Aim, dt)
	else
		moveOffset = GetIdleMovement(Aim, dt)
	end

	-- Offsets
	local offsetX = (swayOffset.X + moveOffset.X)
	local offsetY = (swayOffset.Y + moveOffset.Y)

	-- Camera Position
	local CameraPosition = CurrentCamera.Position
	local CameraForward = CurrentCamera.Forward
	local RecoilForward = CameraForward * -math.clamp(recoil, 0, 0.01)
	local CameraRight = CurrentCamera.Right
	local CameraUP = CurrentCamera.Up

	local alpha = 1 - math.exp(-dt / SmoothAimSpeed)
	local targetPosition

	if Aim then
		local difference = CameraPosition - self.AimPoint.Position

		targetPosition = Viewmodel.Position
			+ difference
			+ CameraRight * offsetX
			+ CameraUP * offsetY
			+ RecoilForward
	else
		local normalPosition = CameraPosition
			+ (CameraForward * ViewmodelBaseOffset.Z)
			+ (CameraRight * ViewmodelBaseOffset.X)
			+ CameraRight * offsetX 
			+ (CameraUP * ViewmodelBaseOffset.Y)
			+ CameraUP * offsetY
			+ RecoilForward
		targetPosition = normalPosition
	end

	Viewmodel.Position = Viewmodel.Position:Lerp(targetPosition, alpha)

	--- Camera Rotation
	local CamRotation = CurrentCamera.Rotation
	local targetRotation = Vector3.New(
		CamRotation.X + swayOffset.Y * 5 + recoil,
		CamRotation.Y,
		CamRotation.Z - swayOffset.X * 5
	)

	Viewmodel.Rotation  = targetRotation
end

function WeaponControllerViewmodel:ShotPartViewmodel(): InstanceValue
	return self.Viewmodel and self.ModelFPS.ShotPart
end

-- Shoot
function WeaponControllerViewmodel:Shoot()
	recoilTarget += self.RecoilVisualWeapon
		
	local ModelFPS = self.ModelFPS
	MeshStopAnimation(ModelFPS)
	for _, TableName in ipairs(MeshAnimationShootName) do
		if TableName then
			MeshPlayAnimation(ModelFPS, TableName, 1, false)
		end
	end
end

-- Update Viewmodel Camera
local function UpdateViewmodel(self, Viewmodel, UpVector, ViewmodelBaseOffset)
	if CurrentCamera.IsFirstPerson then
		Viewmodel.Position = CurrentCamera.Position + ViewmodelBaseOffset
		Viewmodel.Rotation = CurrentCamera.Rotation
		ToolWeaponVisible(self, false)
		ViewmodelImagen3D(Viewmodel, true)
	else
		Viewmodel.Position += UpVector
		ToolWeaponVisible(self, true)
		ViewmodelImagen3D(Viewmodel, false)
	end
end

-- Equip
function WeaponControllerViewmodel:initialize()
	local Viewmodel = self.Viewmodel
	local ShotPart = self.ModelFPS.ShotPart
	local ShotFire = ShotPart.ShotFire
	local ShellSound = ShotPart.ShellSound

	local Weapon = self.Weapon
	local WeaponShotPart = Weapon.Handle.ShotPart
	ShotFire.Audio = WeaponShotPart.ShotFire.Audio
	ShotFire.Volume = WeaponShotPart.ShotFire.Volume
	ShellSound.Audio = WeaponShotPart.ShellSound.Audio
	ShellSound.Volume = WeaponShotPart.ShellSound.Volume
	
	local Rocket = self.ModelFPS.Rocket
	if Rocket and self.Config.Bullets.Value == 0 then
			Rocket.Color = Color.New(1, 1, 1, 0)
	end

	--- Viewmodel arms color
	if ViewmodelArmsColor then
		local RightArm = Viewmodel.RightArm or nil
		local LeftArm = Viewmodel.LeftArm or nil

		if RightArm then
			RightArm.Color = Player.Character.RightArmColor
		end
		if LeftArm then
			LeftArm.Color = Player.Character.LeftArmColor
		end
	end

	--- Save Transparency Tool
	for _, WeaponM in ipairs(Weapon:GetDescendants()) do
		if (WeaponM.ClassName == "Mesh" or WeaponM.ClassName == "Part") then
			self.SaveTransparencyNoFPS[WeaponM] = WeaponM.Color.A
		end
	end
	BuildCache(Weapon, self)
	IsLoadedViewmodel = true

	--- Current camera
	local UpVector = Vector3.New(0, 100, 0)
	UpdateViewmodel(self, Viewmodel, UpVector, ViewmodelBaseOffset)
	
	Viewmodel.Parent = CurrentCamera
	
	table.insert(
		self.Connections,
		CurrentCamera.FirstPersonEntered:Connect(function()
			UpdateViewmodel(self, Viewmodel, UpVector, ViewmodelBaseOffset)
		end)
	)
	table.insert(
		self.Connections,
		CurrentCamera.FirstPersonExited:Connect(function()
			UpdateViewmodel(self, Viewmodel, UpVector, ViewmodelBaseOffset)
		end)
	)
end

-- Destroy
function WeaponControllerViewmodel:destroy()
	local Viewmodel = self.Viewmodel
	for _, connection in self.Connections do
		connection:Disconnect()
	end
	ToolWeaponVisible(self, true)
	table.clear(self.SaveTransparencyNoFPS)
	table.clear(self.CachedWeaponParts)
	self.AimEnabled = false
	IsLoadedViewmodel = false

	if Viewmodel then
		ViewmodelImagen3D(Viewmodel, false)
		local ShotPart = self.ModelFPS.ShotPart
		if ShotPart.ShotFire.Playing then
			ShotPart.ShotFire:Stop()
		end
		if ShotPart:FindChild("ShellSound") then
			ShotPart.ShellSound:Stop()
		end
		
		MeshStopAnimation(self.ModelFPS)
		if EnabledViewModels and not DestroyViewModel then
        Viewmodel.Parent = ViewmodelFolder.LoadedViewmodel
    elseif not DestroyViewModel then
        Viewmodel.Parent = ViewmodelFolder
    else
        Viewmodel:Destroy()
    end
		
		self.Viewmodel = nil
		Viewmodel = nil
	end
	idleTime = 0
	bobTime = 0
	recoil = 0
	recoilTarget = 0

	self.Config = nil
	self.ModelFPS = nil
	self.AimPoint = nil
	self.RecoilVisualWeapon = nil
end

return WeaponControllerViewmodel
