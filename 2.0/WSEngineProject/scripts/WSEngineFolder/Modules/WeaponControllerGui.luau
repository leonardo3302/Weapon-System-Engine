local WSEngineFolder = Hidden:WaitChild("WSEngine")
local ConfigModule = require(WSEngineFolder.WSEConfigModule)
local enabledViewModels = ConfigModule.EnabledViewModels

local CenterPoint
local CrosshairSpread = ConfigModule.CrosshairSpread
local CrosshairBaseSpread = ConfigModule.CrosshairBaseSpread
local CrosshairSpeed = ConfigModule.CrosshairSpeed

local WeaponControllerGui = {}
WeaponControllerGui.__index = WeaponControllerGui

function WeaponControllerGui.Enabled(ToolWeapon: Tool)
	local Config = ToolWeapon.Configuration
		
	-- WeaponGui
	local WeaponGui = PlayerGUI.WeaponGui
	local UIView = WeaponGui.UIView
	UIView.NameGun.Text = ToolWeapon.Name
	UIView.FireModeLabel.Text = Config.FireMode.Value
	UIView.ReloadLabel.Visible = false
	UIView.AmmoLabel.Visible = true
	WeaponGui.Visible = true
	
	local self = {
		Weapon = ToolWeapon,
		WeaponGui = WeaponGui,
		Crosshair = WeaponGui.Crosshair,
		Config = Config,
		LastFirstPerson = false,
		InfiniteAmmo = Config.InfiniteAmmo,
	}
	setmetatable(self, WeaponControllerGui)
	return self
end

function WeaponControllerGui:Hitmarker()
	local Hitmarker = self.Crosshair.Hitmarker or nil
	if self.WeaponGui and Hitmarker then
		if Hitmarker.Visible then return end
		Hitmarker.Visible = true
		if Hitmarker:FindChild("HitSound") then
			Hitmarker.HitSound:Play()
		end
		
		local TweenDelay = Tween:NewTween()
		TweenDelay:TweenNumber(0,1, 0.05, function()
		end)
		TweenDelay.Finished:Once(function()
			Hitmarker.Visible = false
		end)
	end
end

function WeaponControllerGui:CrosshairShoot(RecoilValue)
	CrosshairSpread += RecoilValue
end

function WeaponControllerGui:UpdateCrosshair(Crosshair, dt)
	CrosshairSpread += (CrosshairBaseSpread - CrosshairSpread) * math.min(dt * CrosshairSpeed, 1) --0.1

	local Spread = CrosshairSpread
	Crosshair.Top.PositionOffset = Vector2.New(0, -Spread)
	Crosshair.Bottom.PositionOffset = Vector2.New(0, Spread)
	Crosshair.Left.PositionOffset = Vector2.New(-Spread, 0)
	Crosshair.Right.PositionOffset = Vector2.New(Spread, 0)
end

-- Update
function WeaponControllerGui:update(dt: number)	
	local Crosshair = self.Crosshair
	if not Crosshair then return end
		if Input.CursorVisible then
			Input.CursorVisible = false
		end
		if not CenterPoint then
        CenterPoint = Vector2.New(0.5, 0.5)
    end
		self:UpdateCrosshair(Crosshair, dt)
		
		local isFirstPerson = Environment.CurrentCamera.IsFirstPerson
		if isFirstPerson then
			if not self.LastFirstPerson then
				self.LastFirstPerson = true
				Crosshair.PositionRelative = CenterPoint
				Crosshair.PositionOffset = Vector2.Zero
			end
			return
		end
		self.LastFirstPerson = false
		local inputMouse = Input.MousePosition
		Crosshair.PositionRelative = Vector2.Zero
		Crosshair.PositionOffset = Vector2.New(inputMouse.X, inputMouse.Y)
end

function WeaponControllerGui:FireModeChange(FireModeText, Default)
	local WeaponGui = self.WeaponGui
	if not WeaponGui or not WeaponGui.Parent then return end
	if WeaponGui:FindChild("ChangeMode") and Default then
		WeaponGui.ChangeMode:Play()
	end
	WeaponGui.UIView.FireModeLabel.Text = FireModeText
end

function WeaponControllerGui:SetReloading(ReloadBool: boolean)
   local UIView = self.WeaponGui.UIView
   UIView.ReloadLabel.Visible = ReloadBool
   UIView.AmmoLabel.Visible = not ReloadBool
end

function WeaponControllerGui:UpdateAmmo(Bullets, MaxAmmo)
	if self.InfiniteAmmo and not self.InfiniteAmmo.Value then
		local Ammo = self.InfiniteAmmo.Ammo.Value
		self.WeaponGui.UIView.AmmoLabel.Text = Bullets .. "/" .. Ammo
	else
		self.WeaponGui.UIView.AmmoLabel.Text = Bullets .. "/" .. MaxAmmo
	end
end

function WeaponControllerGui:AmmoMax(Bullets, Ammo)
		self.WeaponGui.UIView.AmmoLabel.Text = Bullets .. "/" .. Ammo
end

function WeaponControllerGui:CrosshairEnabled(Bool: boolean, AimPoint)
	local WeaponGui = self.WeaponGui
	if not WeaponGui or not WeaponGui.Parent then return end
	if not Bool then
		CrosshairBaseSpread -= 50
	else
		CrosshairBaseSpread = 350
	end
	
	if self.Crosshair and enabledViewModels and AimPoint then
		self.Crosshair.Visible = Bool
	end
end

function WeaponControllerGui:Disabled()
	CrosshairSpread = ConfigModule.CrosshairSpread
	CrosshairBaseSpread = ConfigModule.CrosshairBaseSpread

	if self.Crosshair then
		self.Crosshair.Visible = true
	end
	Input.CursorVisible = true
	self.WeaponGui.Visible = false
	self.WeaponGui = nil
	self.Crosshair = nil
	self.Config = nil
	self.InfiniteAmmo = nil
end

return WeaponControllerGui
