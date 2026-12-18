-- Note: Here you can add more materials and modify them as you wish
-- And if you want a particle to ignore the color change, add a tag called "IgnoreColor".

--[[ HOW TO ADD A NEW MATERIAL:
	-- 1. Create a folder named after your material (e.g. "Plastic").
	-- 2. Inside it, create a folder named "Particles".
	-- 3. Place your particle effects inside the "Particles" folder.
	-- 4. Create a matching entry in MaterialTable using the same material name.
	
	-- Example: 
		MaterialTable.Plastic = {
				HoleSize = Vector3.New(0.15, 0.15, 0.5),
				HoleColor = false,
				ParticlesColor = false,

				Sounds = {"41162","41161","41160"},
				Textures = {"243586", "243588", "243589"}
		}
	-- Make sure the folder name and table name match!
--]]
local MaterialTable = {}

---- Character
MaterialTable.Character = {
	Sounds = {"41158","41157"},
}

---- Metals
MaterialTable.Metal = {
	HoleSize = Vector3.New(0.15, 0.15, 0.5),
	HoleColor = false,
	ParticlesColor = false,

	Sounds = {"41162","41161","41160"},
	Textures = {"243586", "243588", "243589"}
}

MaterialTable.MetalGrid = {
	HoleSize = Vector3.New(0.15, 0.15, 0.5),
	HoleColor = false,
	ParticlesColor = false,

	Sounds = {"41162","41161","41160"},
	Textures = {"243586", "243588", "243589"}
}

MaterialTable.MetalPlate = {
	HoleSize = Vector3.New(0.15, 0.15, 0.5),
	HoleColor = false,
	ParticlesColor = false,

	Sounds = {"41162","41161","41160"},
	Textures = {"243586", "243588", "243589"}
}

---- RustyIron
MaterialTable.RustyIron = {
	HoleSize = Vector3.New(0.15, 0.15, 0.5),
	HoleColor = false,
	ParticlesColor = false,

	Sounds = {"41162","41161","41160"},
	Textures = {"243586", "243588", "243589"}
}

---- Dirt
MaterialTable.Dirt = {
	HoleSize = Vector3.New(0.2, 0.2, 0.5),
	HoleColor = true,
	ParticlesColor = false,

	Sounds = {"48705","48702","48703","48711"},
	Textures = {}
}

---- Grass
MaterialTable.Grass = {
	HoleSize = Vector3.New(0.2, 0.2, 0.5),
	HoleColor = true,
	ParticlesColor = false,

	Sounds = {"48705","48702","48703","48711"},
	Textures = {}
}

---- Woods
MaterialTable.Wood = {
	HoleSize = Vector3.New(0.2, 0.2, 0.5),
	HoleColor = true,
	ParticlesColor = true,

	Sounds = {"48705","194260","194258","194259"},
	Textures = {}
}

MaterialTable.Planks = {
	HoleSize = Vector3.New(0.2, 0.2, 0.5),
	HoleColor = true,
	ParticlesColor = true,

	Sounds = {"48705","194260","194258","194259"},
	Textures = {}
}

MaterialTable.Plywood = {
	HoleSize = Vector3.New(0.2, 0.2, 0.5),
	HoleColor = true,
	ParticlesColor = true,

	Sounds = {"48705","194260","194258","194259"},
	Textures = {}
}

---- SmootPlastic
MaterialTable.SmoothPlastic = {
	HoleSize = Vector3.New(0.2, 0.2, 0.5),
	HoleColor = true,
	ParticlesColor = true,

	Sounds = {"48705","48702","48703","48711"},
	Textures = {"193400","41137","35705"}
}

return MaterialTable