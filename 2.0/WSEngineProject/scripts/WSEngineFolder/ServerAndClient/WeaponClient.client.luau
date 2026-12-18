local WSEngineFolder = Hidden:WaitChild("WSEngine")
local Remotes = WSEngineFolder:WaitChild("Network")
local WSEFolder = Environment:WaitChild("WSEFolder")

local ModuleReplicateShot = WSEngineFolder.Weapon.ReplicateShot
ModuleReplicateShot.IsEnabled = true

local ReplicateShot = require(ModuleReplicateShot)
local ConfigModule = require(WSEngineFolder.WSEConfigModule)
local CurrentCamera = Environment.CurrentCamera
local EnabledShellBullet = ConfigModule.EnabledShellBullet
local EnabledShowAllBullet = ConfigModule.EnabledShowAllShellBullet
local ShellDistanceEnabled = ConfigModule.ShellBulletDistancePlayersEnabled
local ShellDistance = ConfigModule.ShellBulletDistance

local Shoot = Remotes.Shoot
local Reload = Remotes.Reload
local ReplicateShoot = Remotes.ReplicateShoot

-- NO REMOVE!
local ShellFolder = Instance.New("Folder")
ShellFolder.Name = "ShellFolder"
ShellFolder.Parent = WSEFolder

local function CheckDistanceShell(Tool)
	if not ShellDistanceEnabled then
		return true
	end
	local Distance = math.floor((Tool.Position - CurrentCamera.Position).Magnitude)
	if Distance > ShellDistance then
		return false
	end
	return true
end

-- Shoot
Shoot.InvokedClient:Connect(function(message)
	local Tool = message:GetInstance("Tool")
	if not Tool then
		return
	end
	local ShotPart = Tool.Handle.ShotPart
	local ShotFire = ShotPart.ShotFire
		
	if message:GetBool("StartingMinigun") ~= nil then
		if ShotFire.Playing then ShotFire:Stop() end
		if message:GetBool("StartingMinigun") then
			ShotFire.MinigunStart:Play()
			ShotFire.MinigunStop:Stop()
		else
			ShotFire.MinigunStart:Stop()
			ShotFire.MinigunStop:Play()
		end
		return
	end

	local ShellSound = ShotPart:FindChild("ShellSound")
	local MuzzleEffect = ShotPart:FindChild("MuzzleEffect")
	local LightShot = ShotPart:FindChild("LightShot")
	local IsMinigun = message:GetBool("IsMinigun")
	
	if not IsMinigun or not ShotPart.ShotFire.Playing then
		ShotPart.ShotFire:Play()
	end
	
	-- ShellSound
	if ShellSound then
		ShellSound:Play()
	end

	if MuzzleEffect then
		MuzzleEffect:Emit(1)
	end

	if LightShot and not LightShot.Enabled then
		LightShot.Enabled = true
		wait(0.018)
		LightShot.Enabled = false
	end

	-- Bulletshell
	if EnabledShellBullet and EnabledShowAllBullet then
		if not CheckDistanceShell(Tool) then return end
		ReplicateShot.CreateBulletShell(Tool, ShotPart)
	end
end)

--- Reload
Reload.InvokedClient:Connect(function(message)
	local Tool = message:GetInstance("Tool")
	local UnequippedTool = message:GetBool("Unequiped") or false
	local IsShotgun = message:GetBool("IsShotgun") or false
	if not Tool then
		return
	end
	local ReloadSound = Tool.Handle.ShotPart.ReloadSound

	if UnequippedTool then
		ReloadSound:Stop()
		return
	end
	if IsShotgun then
		ReloadSound.ReloadClip:Play()
		return
	end
	ReloadSound:Play()
end)

--- ReplicateShoot
ReplicateShoot.InvokedClient:Connect(function(message)
	local Tool = message:GetInstance("Tool")
	if not Tool then return end
	
	local RaycastPosition = message:GetVector3("RaycastPosition")
	local RaycastInstance = message:GetInstance("RaycastInstance")
	local RaycastNormal = message:GetVector3("RaycastNormal")
	local ExplosionBool = message:GetBool("ExplosionBool") or false
	local IsCharacter = message:GetBool("IsCharacter") or false
	local Misil = message:GetInstance("Misil")

	ReplicateShot.RaycastTracer(Tool.Handle.ShotPart.Position, RaycastPosition, RaycastNormal, IsCharacter, ExplosionBool, Misil)
	if RaycastInstance then
		wait(.05)
		ReplicateShot.RaycastHole(RaycastPosition, RaycastNormal, IsCharacter, RaycastInstance, ExplosionBool)
	end
end)
