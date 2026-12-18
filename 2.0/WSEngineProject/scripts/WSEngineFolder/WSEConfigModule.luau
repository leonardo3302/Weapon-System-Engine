 -- WSE | Weapon System Engine - Configuration
local Config = {
	--- ViewModels
	EnabledViewModels = true, -- Enable Viewmodels
	RemoveViewmodelFolder = true, -- Removes the Viewmodel folder when [EnabledViewmodels] is disabled
	ViewmodelArmsColor = true, -- Enable arms color in the viewmodel
	DestroyViewModel = false, -- Determines whether to destroy the Viewmodel on unequip or keep it for reuse.

	ViewmodelSmoothAimSpeed = 0.05, -- Viewmodel Smooth aim speed
	ViewmodelBaseOffset = Vector3.New(0, 0, 0), -- Viewmodel Base offset
	
	EnabledMeshAnimationViewmodel = true, -- Enable mesh animation in the viewmodel
	MeshAnimationViewmodelReloadName = {"Reload", }, -- Add reload mesh animation names
	MeshAnimationViewmodelShootName = {"fire", }, -- Add Shoot mesh animation names
	
	AutoReload = false, -- Enable auto reload
	CancelReloadToShot = false, -- Allow all weapons to cancel reload when shooting (shotguns always enabled)

	CameraRecoilEnabled = true, -- Enable Camera Recoil
	EnabledHitmarker = true, -- Enable Hitmarker to shot player or npc
	
	CrosshairSpread = 370, -- Crosshair Spread
	CrosshairBaseSpread = 370, -- Crosshair base [Default: 370]
	CrosshairSpeed = 8, -- Croshair speed
	
	EnabledShellBullet = true, -- Enable Shells bullet
	EnabledShowAllShellBullet = false, -- Enable Show Shells Bullets all players
	ShellBulletDistancePlayersEnabled = true, -- Check the distance before creating the Bullets of players
	ShellBulletDistance = 30, -- Max Distance Bullets
	
	EnabledAim = true, -- Enable aim all weapons
	KeepAimWhileReloading = false, -- Enable Keep aiming while reloading

	TeamKill = false, -- Allow team killing
	NeutralTeamKill = true, -- Allow neutral team killing
	
	HoleEnabled = true, -- Enable Holes
	HoleParticlesEnabled = true, -- Enable Holes Particles
	EnabledHoleMaterials = true, -- Enable Hole Materials
	HoleDistanceEnabled = true, -- Check the distance before creating the hole [Optimization]
	HoleDistance = 70, -- Max distance hole
	HoleTime = 3, -- Time of destroy hole
	
	--- Inputs keys
	KEYBOARD_AIM_KEY_CODE = Enums.KeyCode.MouseRight,
	KEYBOARD_RELOAD_KEY_CODE = Enums.KeyCode.R,
	KEYBOARD_FIREMODE_KEY_CODE = Enums.KeyCode.V,

	GAMEPAD_AIM_KEY_CODE = Enums.KeyCode.GamepadAxisTriggerLeft, -- It's not working; I don't know why.
	GAMEPAD_RELOAD_KEY_CODE = Enums.KeyCode.GamepadX,
	GAMEPAD_FIREMODE_KEY_CODE = Enums.KeyCode.GamepadDpadDown,
}
return Config

----- #UPDATE LIST# -----
--- V1.6.1
 -- Pistol redesigned model, bug fixed and optimized particles.
 -- [%] The mesh of the Tool named "Pistol" has been replaced with a newly redesigned model.
 	  --[] A new firing animation has also been added.
 -- [%] RPG-7 and FN SCAR models are enlarged in TPS (Third-Person Shooter).
 -- [%] The shotgun's firing mode has been changed from semi to automatic.
 -- [%] Improvements to the mini anti-exploit.
 -- [%] Reloading system improvements (Again)
 -- [%] Hitmarker improvements
 -- [%] Code optimization and organization improvements.
 -- [%] Bug fixes.

 -- [-] Remove boilerplate code

 -- [+] Re-added Local Camera Recoil (Camera recoil is back! :D)

 -- [%] Optimization / Performance
		-- [] Optimized client-server communication.
 		-- [] Optimized weapon hit detection for players, NPCs and accessories.
		-- [] Optimized Optimized shot replication
		-- [] Optimized hole particle effects and viewmodel

 -- [%] Equip/Unequip sounds replicated to all players.

 -- [%] Improved the DestroyViewModel configuration option.
 -- [%] Renamed ConfigModule to WSEConfigModule.

 -- [+] Added new configuration options (HoleParticlesEnabled and CameraRecoilEnabled)
 -- [+] Added a setting to enable/disable viewmodel animations for meshes, with support for custom animation names.

--- V1.6
 -- Reload improvements, code optimizations and organization, New weapons and fix bugs
 -- [%] RPG-7 improvements
		--[] change in the reload sound
		--[] Added a visual missile that follows the projectile's trajectory when firing.
		--[] The rocket now disappears when the ammo count reaches zero (ViewModel only).
 -- [%] Explosion improvements
		--[] Added an explosion delay.
		--[] Explosions can now propel unanchored parts and affect welds.
		--[] Players and parts are propelled according to the explosion's angle and direction.
 -- [+] Weapons can now be destroyed correctly.
 -- [%] Weapon GUI
		--[] Fixed weapon GUI text scaling.
 -- [+] Added an equip cooldown.
  	--[] Added new equip and unequip sounds.
 -- [%] Reloading System
		--[] Redesigned the reloading system.
 		--[] Reloading can now be cancelled when a weapon is unequipped or destroyed.
		--[] Reloading is also cancelled when firing.
		--[] Made additional adjustments.
 -- [+] Shooting Improvements
		--[] Improved shot dispersion.
		--[] Improved ShellBullet behavior:
		-----[] Ejected shells can now spin.
		-----[] Fixed shell rotation.
		--[] Bullet holes are now only created when close to the camera for better optimization.
 -- [+] ShellBullet improvements
		--[] Now they can spin as they are ejected.
		--[] Fixed rotation
 -- [+] Added material-specific bullet holes:
		--[] New colors, particles, sizes, and sound effects.
 -- [+] New Weapons
		--[] Added minigun
			--[] The rotary barrel spins while the fire button is held.
		--[] Added beretta
		--[] Added R870 (Remington 870)
 -- [+] Added DeltaTime support to the crosshair.
 -- [+] ViewModel Improvements
		--[] Optimized the ViewModel.
		--[] Fixed ViewModel movement and sway.
		--[] Fixed the ViewModel aiming direction issue.
		--[] The ViewModel will no longer be cloned or destroyed; this setting is disabled in ConfigModule (DestroyViewmodel).
		
 -- [%] Sound Adjustments
		--[] Adjusted sound effect distances.
 -- [%] Internal Refactoring
		--[] Refactored the ViewModel and Tool visibility systems.
		--[] A single call to Hook.update() now updates both the GUI and the ViewModel, replacing two separate calls.
 
-- [!] Issues detected
		--[]  The ViewModel may cause a slight micro-stutter during initialization.
		--[]  Bullet holes can cause performance issues when generated in large numbers, due to the execution of `Particle:Emit()` when their effects are cloned.