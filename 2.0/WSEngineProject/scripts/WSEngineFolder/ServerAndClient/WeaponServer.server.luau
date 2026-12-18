--[[
	WSE | Weapon System Engine [License: MIT]
	Version: 1.6.1 (Beta)
	Created by: @leonardo3302
	
	Official place: https://polytoria.com/places/131033
	Open Source: https://github.com/leonardo3302/Weapon-System-Engine
]]

local WSEngineFolder = Hidden:WaitChild("WSEngine")
local Remotes = WSEngineFolder:WaitChild("Network")
local ConfigModule = require(WSEngineFolder.WSEConfigModule)

warn("WSE | Weapon System Engine - v1.6.1") --- Optional: can be removed

-- NO REMOVE!
local WSEFolder = Instance.New("Folder")
WSEFolder.Name = "WSEFolder"
WSEFolder.Parent = Environment

if not ConfigModule.EnabledViewModels and ConfigModule.RemoveViewmodelFolder then
	 local ViewmodelFolder = WSEngineFolder.Misc:FindChild("Viewmodel")
	 if ViewmodelFolder then ViewmodelFolder:Destroy() end
end

local Shoot = Remotes.Shoot
local Reload = Remotes.Reload
local ReplicateShoot = Remotes.ReplicateShoot
local TeamKill = ConfigModule.TeamKill
local NeutralTeamKill = ConfigModule.NeutralTeamKill

---- Can damage
local function CanDamage(Shooter, Target)
	if not Shooter or not Target then
		return false
	elseif Shooter == Target then
		return false
	end

	if TeamKill then
		return true
	end
	
	if Shooter.Team == nil and Target.Team == nil then
		return NeutralTeamKill
	end

	return Shooter.Team ~= Target.Team
end

---- Create explosion
local AffectNoAnchored = true
local function CreateExplosion(Position, Normal)
	local UpVector = Vector3.New(0, 450, 0)
	local explosion = Explosion.New()
	explosion.AffectAnchored = false
	explosion.AffectWelds = true
	explosion.Radius = 16
	explosion.Force = 4000
	explosion.Damage = 0
	explosion.Position = Position + Normal * 0.02
	explosion:LookAt(explosion.Position - Normal)
	explosion.AffectPredicate = function(hit)
		if hit:IsA("Player") or hit:IsA("NPC") then
			if hit.Health > 0 then
				local direction = (hit.Position - Position)
				local distance = direction.Magnitude
				if distance > 0 then
					direction = direction * (5 / distance)
				end
				hit.Velocity = direction * 95 + Normal * 40 + UpVector
				hit.Health = 0
			end
			return true
		end
		return not hit.Anchored and AffectNoAnchored
	end
	explosion.Parent = Environment
end

---- Reload
Reload.InvokedServer:Connect(function(sender, message)
	local tool = message:GetInstance("Tool")
	if not tool or tool.ClassName ~= "Tool" then
		return
	end

	local Config = tool:FindChild("Configuration")
	if not Config then
		return
	end

	-- Reload cancel
	if Config.Reloading.Value then
		Config.Reloading.Value = false
		local CancelMessage = NetMessage.New()
		CancelMessage:AddInstance("Tool", tool)
		CancelMessage:AddBool("Unequiped", true)
		for _, PlayerS in Players:GetPlayers() do
			if PlayerS ~= sender then
				Reload:InvokeClient(CancelMessage, PlayerS)
			end
		end
		return
	end

	local Reloading = Config.Reloading
	local TimeReload = Reloading.TimeReload
	local Bullets = Config:FindChild("Bullets")
	local InfiniteAmmo = Config:FindChild("InfiniteAmmo")
	local FireMode = Config:FindChild("FireMode")
	local MaxBullets = Bullets:FindChild("MaxBullets")

	if not Reloading or not Bullets or not FireMode then
		return
	end
	local IsShotgunObject = FireMode:FindChild("IsShotgun")
	local IsShotgun = IsShotgunObject and IsShotgunObject.Value or false

	local reloadCancel = false
	local IsReloadingChanged
	local ToolPropertyChanged
	Reloading.Value = true

	local ReloadMessage = NetMessage.New()
	ReloadMessage:AddInstance("Tool", tool)

	IsReloadingChanged = Reloading.PropertyChanged:Connect(function()
		if not Reloading.Value then
			reloadCancel = true
			ToolPropertyChanged:Disconnect()
			IsReloadingChanged:Disconnect()
			ToolPropertyChanged = nil
			IsReloadingChanged = nil
			local CancelMessage = NetMessage.New()
			CancelMessage:AddInstance("Tool", tool)
			CancelMessage:AddBool("Unequiped", true)
			for _, PlayerS in Players:GetPlayers() do
				if PlayerS ~= sender then
					Reload:InvokeClient(CancelMessage, PlayerS)
				end
			end
		end
	end)

	ToolPropertyChanged = tool.PropertyChanged:Connect(function()
		if tool.Parent ~= sender then
			reloadCancel = true
			IsReloadingChanged:Disconnect()
			IsReloadingChanged = nil
			Reloading.Value = false

			local CancelMessage = NetMessage.New()
			CancelMessage:AddInstance("Tool", tool)
			CancelMessage:AddBool("Unequiped", true)
			for _, PlayerS in Players:GetPlayers() do
				if PlayerS ~= sender then
					Reload:InvokeClient(CancelMessage, PlayerS)
				end
			end

			ToolPropertyChanged:Disconnect()
			ToolPropertyChanged = nil
		end
	end)

	-- Reload logic (Warning: This logic may cause weapon behavior issues)
	spawn(function()
		if IsShotgun then
			local function CanReload()
				return not reloadCancel and Bullets.Value < MaxBullets.Value
			end

			local Ammo = InfiniteAmmo:FindChild("Ammo")
			while CanReload() do
				wait(TimeReload.Value)
				if not CanReload() then
					break
				end

				--- Play Sound
				local ShotgunMessage = NetMessage.New()
				ShotgunMessage:AddInstance("Tool", tool)
				ShotgunMessage:AddBool("IsShotgun", true)

				for _, PlayerS in Players:GetPlayers() do
					if PlayerS ~= sender then
						Reload:InvokeClient(ShotgunMessage, PlayerS)
					end
				end

				if InfiniteAmmo and InfiniteAmmo.Value == false then
					if not Ammo or Ammo.Value <= 0 then
						break
					end
					
					Bullets.Value += 1
					Ammo.Value -= 1
				else
					Bullets.Value += 1
				end
			end

			if reloadCancel then return end
			wait(TimeReload.Value)
			if reloadCancel then return end
			
			if IsReloadingChanged then
				IsReloadingChanged:Disconnect()
				IsReloadingChanged = nil
			end
			Reloading.Value = false
			ToolPropertyChanged:Disconnect()
			ToolPropertyChanged = nil

			local FinishMessage = NetMessage.New()
			FinishMessage:AddInstance("Tool", tool)

			for _, PlayerS in Players:GetPlayers() do
				if PlayerS ~= sender then
					Reload:InvokeClient(FinishMessage, PlayerS)
				end
			end
		else
			for _, PlayerS in Players:GetPlayers() do
				if PlayerS ~= sender then
					Reload:InvokeClient(ReloadMessage, PlayerS)
				end
			end

			if reloadCancel then
				return
			end
			wait(TimeReload.Value)
			if reloadCancel then
				return
			end

			-- Infinite Ammo
			if InfiniteAmmo and InfiniteAmmo.Value == false then
				local Ammo = InfiniteAmmo:FindChild("Ammo")

				if not Ammo then
					if IsReloadingChanged then
						IsReloadingChanged:Disconnect()
						IsReloadingChanged = nil
					end
					if ToolPropertyChanged then
						ToolPropertyChanged:Disconnect()
						ToolPropertyChanged = nil
					end
					Reloading.Value = false
					return
				end

				local BulletsNeeded = MaxBullets.Value - Bullets.Value
				local BulletsToReload = math.min(BulletsNeeded, Ammo.Value)

				if BulletsToReload > 0 then
					Bullets.Value += BulletsToReload
					Ammo.Value -= BulletsToReload
				end
			else
				Bullets.Value = MaxBullets.Value
			end
			if IsReloadingChanged then
				IsReloadingChanged:Disconnect()
				IsReloadingChanged = nil
			end
			if ToolPropertyChanged then
				ToolPropertyChanged:Disconnect()
				ToolPropertyChanged = nil
			end
			Reloading.Value = false
		end
	end)
end)

---- Replicate Shoot
Remotes.ReplicateShoot.InvokedServer:Connect(function(sender, message)
	local tool = message:GetInstance("Tool")
	if not tool or tool.ClassName ~= "Tool" then
		return
	end

	if message:GetBool("StartingMinigun") ~= nil then
		local Messagess = NetMessage.New()
		Messagess:AddInstance("Tool", tool)
		Messagess:AddBool("StartingMinigun", message:GetBool("StartingMinigun"))
		for _, otherPlayer in Players:GetPlayers() do
			if otherPlayer ~= sender then
				Shoot:InvokeClient(Messagess, otherPlayer)
			end
		end
		return
	end

	local Config = tool.Configuration
	local Bullets = Config.Bullets
	local RateOfFireLocal = message:GetNumber("RateOfFireLocal")
	local RateOfFire = Config.rateOfFire.Value
	local BulletPerShotClient = message:GetNumber("BulletPerShotCount")
	local BulletPerShot = Config.BulletsPerShot and Config.BulletsPerShot.Value or 1

	-- mini Anti-exploit :)
	if BulletPerShotClient > BulletPerShot or Bullets.Value < 0 or sender.Health <= 0 or Config.Reloading.Value then
		return
	elseif RateOfFire ~= RateOfFireLocal then
		sender:Kick("Exploit detected: Abnormal weapon fire rate.")
		return
	end
	
	-- First Shoot
	if BulletPerShotClient == 1 then
		local IsMinigun = Config.FireMode.IsMinigun and Config.FireMode.IsMinigun.Value or false
		if Bullets.Value > 0 then
			Bullets.Value -= 1
		end

		local Messagess = NetMessage.New()
		Messagess:AddInstance("Tool", tool)
		Messagess:AddBool("IsMinigun", IsMinigun)
		for _, otherPlayer in Players:GetPlayers() do
			if otherPlayer ~= sender then
				Shoot:InvokeClient(Messagess, otherPlayer)
			end
		end
	end

	local RaycastPosition = message:GetVector3("RaycastPosition") or Vector3.Zero
	local RaycastInstance = message:GetInstance("RaycastInstance") or nil
	local RaycastNormal = message:GetVector3("RaycastNormal") or Vector3.Zero
	local ServerDamage = Config.Damage and Config.Damage.Value or 0
	local IsCharacter = false
	local Messages = NetMessage.New()

	if RaycastInstance then
		local ExplosionEnabled = Config.ExplosionEnabled and Config.ExplosionEnabled.Value and true or false
		if ExplosionEnabled then
			local ExplosionSpeed = Config.ExplosionEnabled.ExplosionSpeed and Config.ExplosionEnabled.ExplosionSpeed.Value or 400
			local distance = (RaycastPosition - tool.Handle.ShotPart.Position).Magnitude
			local delay = distance / ExplosionSpeed
			local ExplosionDistance = coroutine.create(function()
				wait(delay)
				CreateExplosion(RaycastPosition, RaycastNormal)
			end)
			coroutine.resume(ExplosionDistance)
			Messages:AddBool("ExplosionBool", true)
			Messages:AddInstance("Misil", Config.ExplosionEnabled)
		else
			local parent = RaycastInstance.Parent
			if parent and parent:IsA("Accessory") then
				local AccesoryNPC = parent.Parent.Parent
				if (AccesoryNPC:IsA("Player") or AccesoryNPC:IsA("NPC")) then
						IsCharacter = true
						if AccesoryNPC.Health > 0 then
							if AccesoryNPC:IsA("Player") then
									if CanDamage(sender, AccesoryNPC) then
										AccesoryNPC:TakeDamage(ServerDamage)
									end
							elseif not AccesoryNPC:HasTag("NoDamageWeapon") then
								AccesoryNPC:TakeDamage(ServerDamage)
							end
						end
				end
			elseif RaycastInstance:IsA("NPC") or RaycastInstance:IsA("Player") then
				local CharacterTagged = RaycastInstance
				IsCharacter = true
				if CharacterTagged.Health > 0 then
					if CharacterTagged:IsA("Player") then
						if CanDamage(sender, CharacterTagged) then
							CharacterTagged:TakeDamage(ServerDamage)
						end
					elseif not CharacterTagged:HasTag("NoDamageWeapon") then
						CharacterTagged:TakeDamage(ServerDamage)
					end
				end
			end
		end
		
		Messages:AddInstance("RaycastInstance", RaycastInstance)
	end
	-- NetMessage local
	Messages:AddInstance("Tool", tool)
	Messages:AddVector3("RaycastPosition", RaycastPosition)
	Messages:AddVector3("RaycastNormal", RaycastNormal)
	Messages:AddBool("IsCharacter", IsCharacter)
	for _, otherPlayer in Players:GetPlayers() do
		if otherPlayer ~= sender then
			ReplicateShoot:InvokeClient(Messages, otherPlayer)
		end
	end
end)
