local WSEFolder = Environment:WaitChild("WSEFolder")
local WSEngineFolder = Hidden.WSEngine
local Remotes = WSEngineFolder.Network
local Shoot = Remotes.Shoot
local Reload = Remotes.Reload
local ReplicateShoot = Remotes.ReplicateShoot
local CurrentCamera = Environment.CurrentCamera
local SaveFovNormal = CurrentCamera.FOV
local SaveSensitivityMultiplier = CurrentCamera.SensitivityMultiplier

--- Modules
local Scripts = WSEngineFolder.Weapon.Scripts
local ConfigModule = require(WSEngineFolder.WSEConfigModule)
Scripts.WeaponControllerGui.IsEnabled = true
local WeaponControllerGui = require(Scripts.WeaponControllerGui)
Scripts.WeaponControllerViewmodel.IsEnabled = true
local WeaponControllerViewmodel = require(Scripts.WeaponControllerViewmodel)
local ReplicateShot = require(WSEngineFolder.Weapon.ReplicateShot)

--- Configuration
local enabledViewModels = ConfigModule.EnabledViewModels
local enabledShellBullet = ConfigModule.EnabledShellBullet
local enabledAutoReload = ConfigModule.AutoReload
local CameraRecoilEnabled = ConfigModule.CameraRecoilEnabled
local enabledHitmarker = ConfigModule.EnabledHitmarker
local SaveMaxDistanceCamera = CurrentCamera.MaxDistance
local SaveMinDistanceCamera = CurrentCamera.MinDistance
local KeepAimWhileReloading = ConfigModule.KeepAimWhileReloading
local recoil

local FireModes = {
	{ Name = "Semi", Property = "Semi" },
	{ Name = "Burst", Property = "Burst" },
	{ Name = "Auto", Property = "Auto" },
}

local WeaponController = {}
WeaponController.__index = WeaponController

--- Create controller
function WeaponController.new(ToolWeapon: Tool)
	local Configuration = ToolWeapon.Configuration
	local weaponControllerGui = WeaponControllerGui.Enabled(ToolWeapon)
	local weaponControllerViewmodel = (enabledViewModels and WeaponControllerViewmodel.new(ToolWeapon))
	
	local self = {
		Weapon = ToolWeapon,
		WeaponControllerGui = weaponControllerGui,
		WeaponControllerViewmodel = weaponControllerViewmodel,
		Config = Configuration,
		BulletsPerShot = Configuration.BulletsPerShot and Configuration.BulletsPerShot.Value or 1,
		activated = false,
		equipped = false,
		Shooting = false,
		IsReloading = false,
		Bullets = Configuration.Bullets,
		InfiniteAmmo = Configuration:FindChild("InfiniteAmmo"),
		EquipCooldown = Configuration.EquipCooldown and Configuration.EquipCooldown.Value or 0.3,
		EnabledRecoil = Configuration.EnabledRecoil,
		RecoilValue = Configuration.EnabledRecoil.RecoilCrosshair.Value,
		Spread = Configuration.Spread and Configuration.Spread.Value or 1.5,
		IgnoreListed = {
			ToolWeapon,
			ToolWeapon.Parent,
			CurrentCamera,
			WSEFolder,
		},
		Connections = {},
	}
	setmetatable(self, WeaponController)
	self:initialize()

	return self
end

function WeaponController:PlayerVerification(): boolean
	return self.equipped and self.Player ~= nil and self.Player.Character ~= nil and self.Player.Health > 0
end

function WeaponController:canShoot(): boolean
	return self.equipped and self.Bullets.Value > 0 and not self.IsReloading and self:PlayerVerification()
end

function WeaponController:EquipWait(): boolean
	return os.clock() >= self.WaitUntil
end

function WeaponController:canReload(): boolean
	local MaxBullets = self.Bullets.MaxBullets.Value
	if self.InfiniteAmmo and self.InfiniteAmmo.Value == false then
		local Ammo = self.InfiniteAmmo.Ammo.Value
		return self.equipped and self.Bullets.Value < MaxBullets and Ammo >= 1 and not self.IsReloading
	end
	return self.equipped and self.Bullets.Value < MaxBullets and not self.IsReloading
end

function WeaponController:CancelReload()
	if not self.equipped or not self.IsReloading or self.WaitUntil >= os.clock() then
		return
	end
	
	local Message = NetMessage.New()
	Message:AddInstance("Tool", self.Weapon)
	Reload:InvokeServer(Message)

	self.WeaponControllerGui:SetReloading(false)
	self.IsReloading = false
end

function WeaponController:ZoomIn()
	if not self.equipped or not self:EquipWait() then
		return
	end
	if not KeepAimWhileReloading and self.IsReloading then
		return
	end
	
	local EnabledAim = self.Config.EnabledAim
	local AimFov = EnabledAim.AimFov.Value or 66
	local AimFovWait = EnabledAim.AimFovWait.Value or 0.15
	local AimSensitivity = EnabledAim.AimSensitivity.Value or 0.7
	CurrentCamera.MinDistance = 0
	CurrentCamera.MaxDistance = 0

	local TweenAim = Tween:NewTween()
	TweenAim.Transition = Enums.TweenTransition.Quad
	TweenAim:TweenNumber(CurrentCamera.FOV, AimFov, AimFovWait, function(val)
		if self.equipped then
			CurrentCamera.FOV = val
		end
	end)
	TweenAim:TweenNumber(CurrentCamera.SensitivityMultiplier, AimSensitivity, AimFovWait, function(val)
		if self.equipped then
			CurrentCamera.SensitivityMultiplier = val
		end
	end)

	local Viewmodel = self.WeaponControllerViewmodel
	local AimPoint = (Viewmodel and Viewmodel.AimPoint and true) or false
	self.WeaponControllerGui:CrosshairEnabled(false, AimPoint)

	if Viewmodel then
		Viewmodel:ZoomIn()
	end
	TweenAim.Finished:Wait()
	self.AimBool = true
end

function WeaponController:ZoomOut()
	if not self.equipped or not self:EquipWait() then
		return
	end
	if not KeepAimWhileReloading and self.IsReloading then
		return
	end

	local EnabledAim = self.Config.EnabledAim
	local AimFov = EnabledAim.AimFov.Value
	local AimFovWait = EnabledAim.AimFovWait.Value
	CurrentCamera.MaxDistance = SaveMaxDistanceCamera
	CurrentCamera.MinDistance = SaveMinDistanceCamera

	local TweenAim = Tween:NewTween()
	TweenAim.Transition = Enums.TweenTransition.Quad
	TweenAim:TweenNumber(CurrentCamera.FOV, SaveFovNormal, AimFovWait, function(val)
		CurrentCamera.FOV = val
	end)
	TweenAim:TweenNumber(CurrentCamera.SensitivityMultiplier, SaveSensitivityMultiplier, AimFovWait, function(val)
		CurrentCamera.SensitivityMultiplier = val
	end)

	if self.WeaponControllerViewmodel then
		self.WeaponControllerViewmodel:ZoomOut()
	end
	self.WeaponControllerGui:CrosshairEnabled(true, true)
	TweenAim.Finished:Wait()
	self.AimBool = false
end

function WeaponController:Recoil()
	if not CurrentCamera.IsFirstPerson or not CameraRecoilEnabled then return end
	local RecoilMin = self.RecoilMin
	local RecoilMax = self.RecoilMax

	local RecoilX = math.random() * (RecoilMax.X - RecoilMin.X) + RecoilMin.X
	local RecoilY = math.random() * (RecoilMax.Y - RecoilMin.Y) + RecoilMin.Y

	local RecoilAmount = Vector2.New(math.rad(RecoilY), math.rad(RecoilX))
  recoil += RecoilAmount
end

function WeaponController:Shoot(Weapon, raycasting, Explosion)
	local IgnoreListed = self.IgnoreListed
	local Spread = self.Spread or 1.5
	local Config = self.Config
	local RateOfFire = Config.rateOfFire.Value
	local maxDistance = Config.Distance.Value or 9999
	local BulletsPerShot = self.BulletsPerShot
	
	local Viewmodel = self.ViewmodelShotPart
	local ExplosionValue = Config.ExplosionEnabled or nil
	local IsMinigun = Config.FireMode.IsMinigun and Config.FireMode.IsMinigun.Value or false
	local HitDetect = false
	local ShotPart = self.ShotPart
	self:Recoil()

	self.Bullets.Value -= 1
	self.WeaponControllerGui:UpdateAmmo(self.Bullets.Value, self.Bullets.MaxBullets.Value)
		
	local Rocket = self.WeaponControllerViewmodel and self.ViewmodelShotPart.Parent.Rocket or nil
	if Rocket and self.Bullets.Value == 0 then
		Rocket.Color = Color.New(1, 1, 1, 0)
	end

	--- BulletPerShot
	local ViewmodelShotPart = CurrentCamera.IsFirstPerson and Viewmodel
	local origin = (CurrentCamera.IsFirstPerson and Viewmodel and Viewmodel.Position) or ShotPart.Position
	local Direction = (CurrentCamera.IsFirstPerson and CurrentCamera.Forward) or (raycasting - origin)

	if enabledShellBullet then
		ReplicateShot.CreateBulletShell(true, Weapon, ViewmodelShotPart or ShotPart)
	end

	local distance = Direction.Magnitude
	if distance > 0 then
		Direction = Direction * (1 / distance)
	end

	local FirstShot
	local OriginalDirection = Direction
	for i = 1, BulletsPerShot do
		local ShotDirection = OriginalDirection
		local IsCharacter = false
		FirstShot = i == 1

		if Spread > 0 then
			local SpreadN = Spread / 100
			local spreadX = (math.random() * 2 - 1) * SpreadN
			local spreadY = (math.random() * 2 - 1) * SpreadN
			local spreadZ = (math.random() * 2 - 1) * SpreadN

			ShotDirection = Vector3.New(OriginalDirection.X + spreadX, OriginalDirection.Y + spreadY, OriginalDirection.Z + spreadZ)

			local spreadDistance = ShotDirection.Magnitude
			if spreadDistance > 0 then
				ShotDirection = ShotDirection * (1 / spreadDistance)
			end
		end
		local RayDirection = ShotDirection * maxDistance
		if FirstShot then
			if Viewmodel and CurrentCamera.IsFirstPerson then
				self.WeaponControllerViewmodel:Shoot()
				if ShotPart and ShotPart.ShotFire.Playing and IsMinigun then
					ShotPart.ShotFire:Stop()
				end
			else
				if IsMinigun and Viewmodel and Viewmodel.ShotFire.Playing then
					Viewmodel.ShotFire:Stop()
				end
			end
			
			self.WeaponControllerGui:CrosshairShoot(self.RecoilValue)
			ReplicateShot.ShootEffect(ViewmodelShotPart or ShotPart, IsMinigun)
		end

		--- Raycast Hit
		local RayPosition
		local RayInstance
		local RayNormal
		local hit = Environment:Raycast(origin, RayDirection, maxDistance, IgnoreListed)
		local MessageS = NetMessage.New()

		if hit and hit.Instance then
			RayInstance = hit.Instance
			RayPosition = hit.Position
			RayNormal = hit.Normal
			
			if RayInstance:IsA("NPC") or RayInstance:IsA("Player") then
				IsCharacter = true
			elseif RayInstance.Parent and RayInstance.Parent:IsA("Accessory") then
				local AccesoryNPC = RayInstance.Parent.Parent.Parent
				if AccesoryNPC:IsA("NPC") or AccesoryNPC:IsA("Player") then
					IsCharacter = true
				end
			end
			MessageS:AddVector3("RaycastPosition", RayPosition)
			MessageS:AddInstance("RaycastInstance", RayInstance)
			MessageS:AddVector3("RaycastNormal", RayNormal)

			ReplicateShot.RaycastHole(RayPosition, RayNormal, IsCharacter, RayInstance, Explosion, true)
		else
			local finalPosition = origin + RayDirection
			RayPosition = finalPosition
			MessageS:AddVector3("RaycastPosition", finalPosition)
		end
		MessageS:AddNumber("RateOfFireLocal", RateOfFire)
		MessageS:AddNumber("BulletPerShotCount", i)
		MessageS:AddInstance("Tool", Weapon)
		ReplicateShoot:InvokeServer(MessageS)

		ReplicateShot.RaycastTracer(origin, RayPosition, RayNormal, IsCharacter, Explosion, ExplosionValue)
		if enabledHitmarker and IsCharacter and not Explosion and not HitDetect then
			self.WeaponControllerGui:Hitmarker()
			HitDetect = true
		end
	end
end

function WeaponController:StartShoot()
	if self.Shooting or not self:EquipWait() then
		return
	end
	local Config = self.Config
	local IsShotgun = Config.FireMode.IsShotgun and Config.FireMode.IsShotgun.Value or false
	local Reloading

	if IsShotgun or ConfigModule.CancelReloadToShot then
		self:CancelReload()
	end
	Reloading = self.IsReloading

	if not self:canShoot() then
		return
	end
	local Weapon = self.Weapon
	local ShotPart = self.ShotPart
	local FireMode = Config.FireMode.Value
	local rateOfFire = Config.rateOfFire.Value
	local Explosion = Config.ExplosionEnabled and Config.ExplosionEnabled.Value and true or false
	local Viewmodel = self.ViewmodelShotPart

	local IsMinigun = Config.FireMode.IsMinigun and Config.FireMode.IsMinigun.Value and true or false
	local IsMinigunNumber = 0
	if IsMinigun then
		local ShotFire = ShotPart.ShotFire
		IsMinigunNumber = os.clock() + 1

		if ShotFire.Playing then
			ShotFire:Stop()
		end
		if Viewmodel and Viewmodel.ShotFire.Playing then
			Viewmodel.ShotFire:Stop()
		end
		ShotFire.MinigunStop:Stop()
		ShotFire.MinigunStart:Play()

		local MessageMinigun = NetMessage.New()
		MessageMinigun:AddInstance("Tool", Weapon)
		MessageMinigun:AddBool("StartingMinigun", true)
		ReplicateShoot:InvokeServer(MessageMinigun)
	end

	local IgnoreList = self.IgnoreListed
	if FireMode == "Semi" then
		self.Shooting = true
		local raycasting = Input.GetMouseWorldPosition(IgnoreList)
		self:Shoot(Weapon, raycasting, Explosion)
		wait(rateOfFire)
		self.Shooting = false
	elseif FireMode == "Auto" then
		local BarrelRotation = IsMinigun and Vector3.New(0, 0, 10) or nil
		self.Shooting = true
		while self.equipped and self.activated and self:canShoot() and Config.FireMode.Value == "Auto" do
			if IsMinigun and os.clock() < IsMinigunNumber then
				if Viewmodel and Viewmodel.Parent.Barrel and CurrentCamera.IsFirstPerson then
					Viewmodel.Parent.Barrel.Rotation -= BarrelRotation
				end
				wait()
				continue
			end

			local raycasting = Input.GetMouseWorldPosition(IgnoreList)
			self:Shoot(Weapon, raycasting, Explosion)
			wait(rateOfFire)
		end
		self.Shooting = false
	elseif FireMode == "Burst" then
		self.Shooting = true
		for burst = 1, 3 do
			if Config.FireMode.Value ~= "Burst" or not self:canShoot() then
				break
			end
			local raycasting = Input.GetMouseWorldPosition(IgnoreList)
			self:Shoot(Weapon, raycasting, Explosion)
			wait(0.11)
		end
		wait(rateOfFire)
		self.Shooting = false
	end

	-- Minigun
	if IsMinigun then
		local MessageMinigun = NetMessage.New()
		MessageMinigun:AddInstance("Tool", Weapon)
		MessageMinigun:AddBool("StartingMinigun", false)
		ReplicateShoot:InvokeServer(MessageMinigun)
		
		local ShotFire = ShotPart.ShotFire
		if ShotFire.Playing then
			ShotFire:Stop()
		end
		if Viewmodel and Viewmodel.ShotFire.Playing then
			Viewmodel.ShotFire:Stop()
		end
		ShotFire.MinigunStop:Play()
		ShotFire.MinigunStart:Stop()
	end

	-- Auto reload
	if enabledAutoReload and self.Bullets.Value <= 0 then
		self:Reload()
	end
end

function WeaponController:Reload()
	if not self:canReload() or not self:EquipWait() then
		return
	end
	if not KeepAimWhileReloading and self.AimBool then
		self:ZoomOut()
	end
	
	local SaveCooldown = self.WaitUntil
	self.WaitUntil = SaveCooldown
	self.WaitUntil = os.clock() + 1 -- wait for reload cancel
	self.IsReloading = true
	
	local WeaponTool = self.Weapon
	local Message = NetMessage.New()
	Message:AddInstance("Tool", WeaponTool)
	Reload:InvokeServer(Message)

	local Config = self.Config
	local ShotPart = self.ShotPart
	local TimeReload = Config.Reloading.TimeReload.Value
	local IsInfiniteAmmo = self.InfiniteAmmo and self.InfiniteAmmo.Value == true
	local IsShotgun = Config.FireMode:FindChild("IsShotgun") and Config.FireMode.IsShotgun.Value or false
	local ReloadCancelled = false
	local IsReloadingChanged
	local ToolPropertyChanged

	IsReloadingChanged = Config.Reloading.PropertyChanged:Connect(function()
		if not Config.Reloading.Value then
			ReloadCancelled = true
			ShotPart.ReloadSound:Stop()
			ToolPropertyChanged:Disconnect()
			IsReloadingChanged:Disconnect()
			IsReloadingChanged = nil
			ToolPropertyChanged = nil
		end
	end)
	
	ToolPropertyChanged = WeaponTool.PropertyChanged:Connect(function()
		if WeaponTool.Parent ~= self.Player then
			ReloadCancelled = true
			ShotPart.ReloadSound:Stop()
			IsReloadingChanged:Disconnect()
			ToolPropertyChanged:Disconnect()
			IsReloadingChanged = nil
			ToolPropertyChanged = nil
		end
	end)
		
	-- Reload logic (Warning: This logic may cause weapon behavior issues)
	if IsShotgun then
		local ReloadClip = ShotPart.ReloadSound.ReloadClip
		local fakeBullets = self.Bullets.Value
		local fakeAmmo
		if not IsInfiniteAmmo then
			fakeAmmo = self.InfiniteAmmo.Ammo.Value
		end

		while not ReloadCancelled or not self.IsReloading do
			if fakeBullets >= self.Bullets.MaxBullets.Value or (fakeAmmo and fakeAmmo <= 0) then
				break
			end

			wait(TimeReload)
			
			if ReloadCancelled or not	self.IsReloading or fakeBullets >= self.Bullets.MaxBullets.Value or (fakeAmmo and fakeAmmo <= 0) then
				break
			end
			
			ReloadClip:Play()
			fakeBullets += 1

			if fakeAmmo then
				fakeAmmo -= 1
			end
			
			self.WeaponControllerGui:AmmoMax(fakeBullets, fakeAmmo or self.Bullets.MaxBullets.Value)
		end
		wait(TimeReload)
		if IsReloadingChanged then
			IsReloadingChanged:Disconnect()
			IsReloadingChanged = nil
		end
		if ToolPropertyChanged then
			ToolPropertyChanged:Disconnect()
			ToolPropertyChanged = nil
		end
		if not ReloadCancelled then
			ShotPart.ReloadSound:Play()
		end
		self.IsReloading = false
	else
		ShotPart.ReloadSound:Play()
		self.WeaponControllerGui:SetReloading(true)
		if self.WeaponControllerViewmodel then
			self.WeaponControllerViewmodel:Reload()
		end
		wait(TimeReload)
		if ReloadCancelled then return end

		if not IsInfiniteAmmo then
			local Bullets = self.Bullets.Value
			local Ammo = self.InfiniteAmmo.Ammo
			local bulletsNeeded = self.Bullets.MaxBullets.Value - Bullets
			local bulletsToReload = math.min(bulletsNeeded, Ammo.Value)

			Bullets += bulletsToReload
			Ammo.Value -= bulletsToReload
			if ReloadCancelled then return end
			self.WeaponControllerGui:AmmoMax(Bullets, Ammo.Value)
		else
			if ReloadCancelled then return end
			Bullets = self.Bullets.MaxBullets.Value
			self.WeaponControllerGui:AmmoMax(self.Bullets.MaxBullets.Value, self.Bullets.MaxBullets.Value)
		end
		self.WeaponControllerGui:SetReloading(false)

		local Rocket = self.WeaponControllerViewmodel and self.ViewmodelShotPart.Parent.Rocket or nil
		if Rocket then
			Rocket.Color = Color.New(1, 1, 1, 1)
		end

		if IsReloadingChanged then
			IsReloadingChanged:Disconnect()
			IsReloadingChanged = nil
		end
		if ToolPropertyChanged then
			ToolPropertyChanged:Disconnect()
			ToolPropertyChanged = nil
		end
		self.IsReloading = false
	end
end

function WeaponController:FireMode()
	local enabled = self.Config.FireMode.EnabledChange
	local modes = {}

	for _, fireMode in ipairs(FireModes) do
		if enabled[fireMode.Property].Value then
			table.insert(modes, fireMode.Name)
		end
	end
	if #modes <= 1 then
		return
	end
	local index = table.find(modes, self.CurrentMode) or 0
	index = (index % #modes) + 1

	self.CurrentMode = modes[index]
	self.Config.FireMode.Value = self.CurrentMode

	--- Firemode SFX
	local ShotPart = self.ShotPart
	local Default = (ShotPart and ShotPart.Equipped.Firemode and true) or false
	if Default then
		ShotPart.Equipped.Firemode:Play()
	end
	self.WeaponControllerGui:FireModeChange(self.CurrentMode, not Default)
end

function WeaponController:equip()
	if self.equipped then
		return
	end
	self.equipped = true
	self.WeaponControllerGui:AmmoMax(self.Bullets.Value, 
		self.InfiniteAmmo and not self.InfiniteAmmo.Value and self.InfiniteAmmo.Ammo.Value
		or self.Bullets.MaxBullets.Value
	)
	self.CurrentMode = self.Config.FireMode.Value
	self.ShotPart = self.Weapon.Handle.ShotPart
	self.AimBool = false
	self.Player = self.Weapon.Parent
	self.RecoilMax = self.Config.EnabledRecoil.RecoilMax and self.Config.EnabledRecoil.RecoilMax.Value or Vector2.Zero
	self.RecoilMin = self.Config.EnabledRecoil.RecoilMin and self.Config.EnabledRecoil.RecoilMin.Value or Vector2.Zero
	self.ViewmodelShotPart = self.WeaponControllerViewmodel and self.WeaponControllerViewmodel:ShotPartViewmodel() or nil
	self.WaitUntil = 0
	self.WaitUntil = os.clock() + self.EquipCooldown -- wait for equip
end

function WeaponController:Activated()
	if self.activated then
		return
	end
	self.activated = true
	self:StartShoot()
end

function WeaponController:Deactivated()
	if not self.activated then
		return
	end
	self.activated = false
end

function WeaponController:initialize()
	local WeaponControllerGui = self.WeaponControllerGui
	local WeaponControllerViewmodel = self.WeaponControllerViewmodel
	local Vector2Zero = Vector2.Zero
	recoil = Vector2Zero
	
	-- keys
	table.insert(
		self.Connections,
		Input.KeyDown:Connect(function(key, GameInput)
			if not GameInput then
				return
			end
			if
				(key == ConfigModule.KEYBOARD_RELOAD_KEY_CODE or key == ConfigModule.GAMEPAD_RELOAD_KEY_CODE)
				and not self.IsReloading
			then
				self:Reload()
			end
			if
				(key == ConfigModule.KEYBOARD_AIM_KEY_CODE or key == ConfigModule.GAMEPAD_AIM_KEY_CODE)
				and CurrentCamera.IsFirstPerson
			then
				self:ZoomIn()
			end
			if key == ConfigModule.KEYBOARD_FIREMODE_KEY_CODE or key == ConfigModule.GAMEPAD_FIREMODE_KEY_CODE then
				if self.Config.FireMode:FindChild("EnabledChange") and self.Config.FireMode.EnabledChange.Value then
					self:FireMode()
				end
			end
		end)
	)
	table.insert(
		self.Connections,
		Input.KeyUp:Connect(function(key, GameInput)
			if not GameInput then
				return
			end
			if
				(key == ConfigModule.KEYBOARD_AIM_KEY_CODE or key == ConfigModule.GAMEPAD_AIM_KEY_CODE)
				and CurrentCamera.IsFirstPerson
			then
				self:ZoomOut()
			end
		end)
	)

	-- Weapon
	table.insert(
		self.Connections,
		self.Weapon.Deactivated:Connect(function()
			self:Deactivated()
		end)
	)
	table.insert(
		self.Connections,
		self.Weapon.Activated:Connect(function()
			self:Activated()
		end)
	)
	
	-- Hooks update
	table.insert(
		self.Connections,
		Hooks.Updated:Connect(function(dt: number)
			if WeaponControllerGui then
				WeaponControllerGui:update(dt)
			end
			if WeaponControllerViewmodel then
				WeaponControllerViewmodel:update(dt)
			end
			if CurrentCamera.IsFirstPerson and CameraRecoilEnabled then
				recoil = Vector2.Lerp(recoil,Vector2Zero,math.min(dt * 7, 1))
				CurrentCamera.Rotation += Vector3.New(recoil.X * dt * 60 ,recoil.Y * dt * 60, 0)
			end
		end)
	)
		
	self:equip()
end

function WeaponController:destroyWeapon()
	if not self.equipped then
		return
	end
	self.equipped = false
	self.activated = false
	self.Shooting = false
	for _, connection in self.Connections do
		connection:Disconnect()
		connection = nil
	end
	table.clear(self.Connections)
	table.clear(self.IgnoreListed)

	if self.WeaponControllerViewmodel then
		self.ViewmodelShotPart = nil
		self.WeaponControllerViewmodel:destroy()
		self.WeaponControllerViewmodel = nil
	end

	self.IsReloading = false
	self.AimBool = false
	CurrentCamera.FOV = SaveFovNormal
	CurrentCamera.MaxDistance = SaveMaxDistanceCamera
	CurrentCamera.MinDistance = SaveMinDistanceCamera
	CurrentCamera.SensitivityMultiplier = SaveSensitivityMultiplier

	if self.Weapon then
		local ShotPart = self.ShotPart
		if ShotPart.ShotFire.Playing then
			ShotPart.ShotFire:Stop()
		end
		ShotPart = nil
	end
	self.ShotPart = nil
	self.Weapon = nil
	self.CurrentMode = nil
	RecoilMin = nil
	RecoilMax = nil
	self.InfiniteAmmo = nil
	self.WeaponControllerGui:Disabled()
	self.WeaponControllerGui = nil
	self.Config = nil
	self.Player = nil
end

return WeaponController
