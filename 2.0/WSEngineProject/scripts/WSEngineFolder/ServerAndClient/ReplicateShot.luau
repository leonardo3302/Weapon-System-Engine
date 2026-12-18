local WSEngineFolder = Hidden:WaitChild("WSEngine")
local WSEFolder = Environment:WaitChild("WSEFolder")

local ConfigModule = require(WSEngineFolder.WSEConfigModule)
local CurrentCamera = Environment.CurrentCamera

local Misc = WSEngineFolder.Misc
local HolesFolder
if not WSEFolder:FindChild("HolesFolder") then
	HolesFolder = Instance.New("Folder")
	HolesFolder.Name = "HolesFolder"
	HolesFolder.Parent = WSEFolder
else
	HolesFolder = WSEFolder.HolesFolder
end

local ShellFolder
if not WSEFolder:FindChild("ShellFolder") then
	ShellFolder = Instance.New("Folder")
	ShellFolder.Name = "ShellFolder"
	ShellFolder.Parent = WSEFolder
else
	ShellFolder = WSEFolder.ShellFolder
end

local HoleMaterials = Misc.HoleMaterials
local ModuleMaterialTable = HoleMaterials.MaterialTable
ModuleMaterialTable.IsEnabled = true
local MaterialTable = require(ModuleMaterialTable)
local CharacterTable = MaterialTable["Character"]

local HoleEnabled = ConfigModule.HoleEnabled
local HoleParticlesEnabled = ConfigModule.HoleParticlesEnabled
local EnabledHoleMaterials = ConfigModule.EnabledHoleMaterials
local HoleDistanceEnabled = ConfigModule.HoleDistanceEnabled
local HoleDistance = ConfigModule.HoleDistance
local HoleTime = ConfigModule.HoleTime

local ReplicateShot = {}

-- Play SFX
local function PlaySound(Part, IDSOUND)
	if not IDSOUND then return end
	local SFX = Part.SFX
	SFX.SoundID = IDSOUND
	SFX:Play()
end

-- Clone Particles
local function ParticleClones(IsShooter, Part, Folder, ParticleColor, RaycastInstance)
	if not HoleParticlesEnabled or not Folder or not Part then        
	 if not Part.Visible then Part.Visible = true end
	 return 
	end
	local ParticlesEmit = {}
	local Colors
	
	if ParticleColor and RaycastInstance and RaycastInstance.Color then
			local ColorHit = RaycastInstance.Color			
			Colors = ColorSeries.New()
			Colors:Clear() -- Remove all Colors
			Colors:AddPoint(0, Color.New(ColorHit.R, ColorHit.G, ColorHit.B, 1))
			Colors:AddPoint(1, Color.New(ColorHit.R, ColorHit.G, ColorHit.B, 0))
	end
	
	local PartPosition = Part.Position
	local PartRotation = Part.Rotation
	for _, ParticlesEffect in ipairs(Folder:GetChildren()) do
		if ParticlesEffect.ClassName == "Particles" then
			local CloneParticle = ParticlesEffect:Clone()
			CloneParticle.Position = PartPosition
			CloneParticle.Rotation = PartRotation
			CloneParticle.Parent = Part
			if Colors and not CloneParticle:HasTag("IgnoreColor") then 
				CloneParticle.Color = Colors 
			end
			table.insert(ParticlesEmit, CloneParticle)
		end
	end
	
	-- This line was added because Particle:Emit() can cause performance issues on the client when cloning the effects.
	if IsShooter then -- Checks if the shooter is the local player.
	  spawn(function()
       wait(.1)
       if not Part.Visible then Part.Visible = true end
       for _, Particle in ipairs(ParticlesEmit) do
           Particle:Emit(1)
       end
    end)
	else
		wait(.1)
		if not Part.Visible then Part.Visible = true end
		for _, Particle in ipairs(ParticlesEmit) do
       Particle:Emit(1)
    end
	end
end

-- Create Bullet shell 
function ReplicateShot.CreateBulletShell(IsShooter,Tool, ShotPart)
	local Configuration = Tool.Configuration
	if Configuration and Configuration:FindChild("ShellEnabled") then
		local ShellEnabled = Configuration.ShellEnabled
		if ShellEnabled.Value == true then
			local ShellSound = ShotPart.ShellSound
			local ShellCanCollide = ShellEnabled.ShellCanCollide.Value or false
			local ShellDestroy = ShellEnabled.ShellDestroy.Value or 1
			local ShellInstance = ShellEnabled.ShellInstance.Value
				or WSEngineFolder.Weapon.BulletShell.BulletShellDefault

			local CreateShell = ShellInstance:Clone()
			CreateShell.Anchored = false
			CreateShell.Parent = ShellFolder or Environment
			CreateShell.CanCollide = false
			CreateShell.Position = ShellSound.Position
			CreateShell.Rotation = ShellSound.Rotation

			local Random = math.random(-360,360)
			CreateShell.AngularVelocity = Vector3.New(
				Random, 
				Random, 
				Random 
			)	

			CreateShell.Velocity = 
				ShellSound.Right * 3 - 
				ShellSound.Up * 7
			
			if ShellCanCollide then
				if IsShooter then -- Checks if the shooter is the local player.
					spawn(function()
						wait(0.15)
						CreateShell.CanCollide = ShellCanCollide
						CreateShell:Destroy(ShellDestroy)
					end)
				else
						wait(0.1)
						CreateShell.CanCollide = ShellCanCollide
						CreateShell:Destroy(ShellDestroy)
				end
			else
				CreateShell:Destroy(ShellDestroy)
			end
		end
	end
end

-- Shoot Effect
function ReplicateShot.ShootEffect(ShotPart, IsMinigun)
	local LightShot = ShotPart:FindChild("LightShot")
	local ShellSound = ShotPart:FindChild("ShellSound")
	local MuzzleEffect = ShotPart:FindChild("MuzzleEffect")

	if not IsMinigun or not ShotPart.ShotFire.Playing then
		ShotPart.ShotFire:Play()
	end

	if ShellSound then
		ShellSound:Play()
	end

	if MuzzleEffect then
		MuzzleEffect:Emit(1)
	end

	if LightShot and not LightShot.Enabled then
		LightShot.Enabled = true
		wait(.018)
		LightShot.Enabled = false
	end
end

-- Create Explosion
local function ExplosionType(RayOrigin, RayPosition, RayNormal, IsCharacter, Misil)
	local ExplosionSpeed = Misil.ExplosionSpeed and Misil.ExplosionSpeed.Value or 400
	local distance = (RayPosition - RayOrigin).Magnitude
	local delay = distance / ExplosionSpeed
	
	local MissileTypeClone = Misil.MissileType.Value:Clone()
	MissileTypeClone.Anchored = true
	MissileTypeClone.Position = RayOrigin
	MissileTypeClone:LookAt(RayPosition)
	MissileTypeClone.Parent = WSEFolder
	
	MissileTypeClone.RocketSound:Play()
					
	if MissileTypeClone:FindChild("Particles") then
		MissileTypeClone.Particles.Playing = true
	end

	local Missile = Tween:NewTween()
	Missile:TweenVector3(MissileTypeClone.Position, RayPosition, delay, function(Val)
		if MissileTypeClone then
				MissileTypeClone.Position = Val
		end
	end)
	Missile.Finished:Once(function()
		if MissileTypeClone then 
			MissileTypeClone:Destroy() 
		end
		
		if not IsCharacter and RayNormal and HoleEnabled then
			local CloneS = HoleMaterials.HolePart3D:Clone()
			CloneS.ImageID = 94964
			CloneS.Position = RayPosition + RayNormal * 0.02
			CloneS:LookAt(CloneS.Position - RayNormal)
			CloneS.Size = Vector3.New(8, 8, 0.5)
			CloneS.Parent = HolesFolder
			CloneS.Visible = true
			CloneS:Destroy(HoleTime)
		end
	end)
end

-- Create Hole before Distance max
local function CheckDistanceHole(RayPosition)
	if not HoleDistanceEnabled then
		return true
	end
	local Distance = math.floor((RayPosition - CurrentCamera.Position).Magnitude)
	if Distance > HoleDistance then
		return false
	end
	return true
end

-- Create Hole and Tracer
function ReplicateShot.RaycastHole(RayPosition, RayNormal, IsCharacter, RaycastInstance, Explosion, IsShooter)
	if not RayNormal or Explosion or not HoleEnabled or not CheckDistanceHole(RayPosition) then return end
	local CloneS = HoleMaterials.HolePart3D:Clone()
	if IsCharacter then
		CloneS.Color = Color.FromHex("ffffff00")
		CloneS.Position = RayPosition
		CloneS:LookAt(CloneS.Position - RayNormal)
		CloneS.Size = Vector3.New(0.2, 0.2, 0.5)
		CloneS.Parent = HolesFolder 
				
		if #CharacterTable.Sounds > 0 then
			local SoundID = CharacterTable.Sounds[math.random(1, #CharacterTable.Sounds)]
			PlaySound(CloneS, SoundID)
		end
				
		ParticleClones(IsShooter,CloneS, HoleMaterials.Character)
		CloneS:Destroy(HoleTime)
	elseif RaycastInstance and RaycastInstance.Material and MaterialTable[tostring(RaycastInstance.Material):sub(18)] and EnabledHoleMaterials then
		local MaterialName = tostring(RaycastInstance.Material):sub(18)
		local Material = MaterialTable[MaterialName]
		local HoleColor = Material.HoleColor
		local ParticleColor = Material.ParticlesColor
		if not HoleParticlesEnabled then CloneS.Visible = true end
		if HoleColor and RaycastInstance and RaycastInstance.Color then CloneS.Color = RaycastInstance.Color end
		if #Material.Textures > 0 then 
			local Texture = Material.Textures[math.random(1, #Material.Textures)] 
			CloneS.ImageID = Texture
		end		
		CloneS.Position = RayPosition + RayNormal * 0.02
		CloneS:LookAt(CloneS.Position - RayNormal)
		CloneS.Size = Material.HoleSize or Vector3.New(0.2, 0.2, 0.5)
		CloneS.Parent = HolesFolder
				
		if #Material.Sounds > 0 then
			local SoundID = Material.Sounds[math.random(1, #Material.Sounds)]
			PlaySound(CloneS, SoundID)
		end
		
		ParticleClones(IsShooter, CloneS, HoleMaterials[MaterialName] or HoleMaterials.SmoothPlastic, ParticleColor, RaycastInstance)
		CloneS:Destroy(HoleTime)
	else
		local Material = MaterialTable["SmoothPlastic"]
		local HoleColor = Material.HoleColor
		local ParticleColor = Material.ParticlesColor
		if not HoleParticlesEnabled then CloneS.Visible = true end
		if HoleColor and RaycastInstance and RaycastInstance.Color then CloneS.Color = RaycastInstance.Color end		
		if #Material.Textures > 0 then 
			local Texture = Material.Textures[math.random(1, #Material.Textures)] 
			CloneS.ImageID = Texture
		end		
		CloneS.Position = RayPosition + RayNormal * 0.02
		CloneS:LookAt(CloneS.Position - RayNormal)
		CloneS.Size = Material.HoleSize or Vector3.New(0.2, 0.2, 0.5)
	  CloneS.Parent = HolesFolder
		
		if #Material.Sounds > 0 then
			local SoundID = Material.Sounds[math.random(1, #Material.Sounds)]
			PlaySound(CloneS, SoundID)
		end
				
		ParticleClones(IsShooter, CloneS, HoleMaterials.SmoothPlastic, ParticleColor, RaycastInstance)
		CloneS:Destroy(HoleTime)
	end
end

function ReplicateShot.RaycastTracer(RayOrigin, RayPosition, RayNormal, IsCharacter, Explosion, Misil)
 if not RayOrigin then return end
	 if Explosion and Misil.MissileType and Misil.MissileType.Value then
			ExplosionType(RayOrigin, RayPosition, RayNormal, IsCharacter, Misil)
			return
	 end
	
	 local BeamPart = Instance.New("Part")
	 BeamPart.Anchored = true
	 BeamPart.CanCollide = false
	 BeamPart.CastShadows = false
	 BeamPart.Color = Color.FromHex("ffff00")
	 BeamPart.Material = Enums.PartMaterial.Neon
		
	 local fakeDir = RayPosition - RayOrigin
	 local fakeDist = fakeDir.Magnitude

   BeamPart.Size = Vector3.New(0.05, 0.05, fakeDist)
	 BeamPart.Position = RayOrigin + fakeDir / 2
	 BeamPart:LookAt(RayPosition)
   
	 BeamPart.Parent = WSEFolder
	 BeamPart:Destroy(.025)
end

return ReplicateShot