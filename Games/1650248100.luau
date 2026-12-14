local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local RunService: RunService = GetService('RunService')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local EntityLib = TidalWave.Libraries.EntityLib

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other
local Animations = Categories.Animations

local localPlayer = Players.LocalPlayer

local GOAL_POSITION = vector.create(0, 15300, 40030)
local RebirthRemote = ReplicatedStorage.TurtleEvent
local Leaderstats, Steps, AutoRebirth

local function run(f)
    f()
end

do
	local InitSuccess = TidalWave:WaitForInit(function()
		Leaderstats = localPlayer:FindFirstChild('leaderstats')
		Steps = Leaderstats and Leaderstats:FindFirstChild('Steps')
	end)
	if not InitSuccess then return end
end

local function TeleportToEnd()
    if not EntityLib.Alive then return end

    local Start = EntityLib.Root.Position
    local Alpha = 0

    while Alpha < 1 do
        if not EntityLib.Alive then break end
        Alpha += RunService.PostSimulation:Wait()
        if Alpha >= 1 then
            Alpha = 1
        end
        EntityLib.Root.CFrame = CFrame.new(vector.lerp(Start, GOAL_POSITION, Alpha))
    end
end

local function Rebirth()
    TeleportToEnd()

    local TimeOut = os.clock() + 2

    repeat
        task.wait()
    until Steps.Value >= 20000 or not AutoRebirth.Enabled or os.clock() >= TimeOut
    
    RebirthRemote:FireServer()
end

run(function() -- Other
	run(function() -- AutoRebirth
		AutoRebirth = Movement:CreateModule({
			Name = 'Auto Rebirth',
			Enabled = function()
				repeat
					Rebirth()
					task.wait(0.2)
				until not AutoRebirth.Enabled
			end,
		})
	end)

	run(function() -- Rebirth
		Movement:CreateButton({
			Name = 'Rebirth',
			Function = Rebirth
		})
	end)

	run(function() -- TP To End
		Movement:CreateButton({
			Name = 'TP To End',
			Function = TeleportToEnd
		})
	end)
end)