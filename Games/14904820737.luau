local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Util = Libraries.Util

local World = Categories.World

local safeRef = Util.SafeRef

local function run(fn)
	return fn()
end

run(function() -- World
	run(function() -- ClaimObbyReward
		World:CreateButton({
		    Name = 'Claim Obby Reward',
		    Function = function()
		        if const reward = EntityLib.Alive and safeRef(workspace, {'new lobby', 'obby', 'Reward'}) then
		            if firetouchinterest then
		                firetouchinterest(reward, EntityLib.Root, true)
		                firetouchinterest(reward, EntityLib.Root, false)
		            else
		                EntityLib.Root.CFrame = reward.CFrame
		            end
		        end
		    end
		})
	end)
end)