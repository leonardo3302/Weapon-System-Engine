--- It is a test script for the NPCs.
local NPC = script.Parent
local NPCParent = NPC.Parent
local NPClone = NPC:Clone()

local RandomWait = math.random(5, 6)
	
NPC.Died:Connect(function()
  NPC.Parent = Environment.WSEFolder
	NPC.UseNametag = false
	wait(RandomWait)
	NPClone.Parent = NPCParent
	if NPC then
		NPC:Destroy()
	end
end)
