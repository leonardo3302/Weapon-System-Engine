-- Note: Only require the WeaponController when this weapon belongs to the local player.
-- This prevents other clients from unnecessarily creating/loading a controller
-- for weapons equipped by other players.

local ToolWeapon = script.Parent
local ToolEquipSound = ToolWeapon.Handle.ShotPart:FindChild("Equipped") or nil
local ToolUnequippedSound = ToolEquipSound and ToolEquipSound:FindChild("Unequipped") or nil
local WSEngineFolder = Hidden.WSEngine
local Player = Players.LocalPlayer
local WeaponController
local Controller

-- Load the weapon module only once.
local function WeaponControllerModule()
	if not WeaponController then
		WeaponController = require(WSEngineFolder.Weapon.Scripts.WeaponController)
	end
end

local function DestroyController()
	if ToolUnequippedSound then ToolUnequippedSound:Play() end
	if not Controller then
		return
	end
	Controller:destroyWeapon()
	Controller = nil
end

local function CreateController()
	if ToolEquipSound then ToolEquipSound:Play() end
	if ToolWeapon.Parent ~= Player or Controller then
		return
	end
	WeaponControllerModule()
	Controller = WeaponController.new(ToolWeapon)

	-- Cleanup if destroyed
	ToolWeapon.Destroying:Once(DestroyController)
end

ToolWeapon.Equipped:Connect(CreateController) -- Tool equipped
ToolWeapon.Unequipped:Connect(DestroyController) -- Tool unequipped