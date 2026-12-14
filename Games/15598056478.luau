local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Util = TidalWave.Libraries.Util

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other

local safeRef = Util.SafeRef

local require = table.find({'Xeno', 'Solara'}, ({identifyexecutor()})[1]) == nil and require or nil

local function Notify(Properties)
    TidalWave:Notify(Properties)
end

local function run(f)
    f()
end

local function NotifyPoopSploit(Function)
    Notify({
        Title = 'Poop Sploit',
        Text = `Your executor doesn't support '{Function}'`,
        Type = 'Error',
        Duration = 5,
    })
end

run(function() -- Player
	run(function() -- Noclip
		local Noclip
		
		local CurrentGame, CoreGame, GuiRef, OldCoreGame, OldFrameRendered
		
		local FrameRenderedHook = function(Result)
			if Result == 'died' then
				local Percentage = CurrentGame:GetPercentage()
				local PercentageGui = GuiRef and GuiRef:FindFirstChild('Percentage')
				local Status = safeRef(GuiRef, {'PauseFrame', 'Header', 'Progressbar', 'Status'})
				if PercentageGui then
					PercentageGui.Text = string.format('%.1f%%', math.floor(1000 * Percentage) / 10)
				end
		
				if Status then
					Status.Size = UDim2.fromScale(math.clamp(Percentage, 0, 1), 1)
				end
		
				return nil
			end
		
			return OldFrameRendered(Result)
		end
		
		local CoreGameHook = function(a, b, RunFunctions, c)
			GuiRef = debug.getupvalue(RunFunctions.FrameRendered, 2)
			OldFrameRendered = hookfunction(RunFunctions.FrameRendered, FrameRenderedHook)
			Noclip:Clean(function()
				if restorefunction then
					restorefunction(RunFunctions.FrameRendered)
				elseif OldFrameRendered then
					hookfunction(RunFunctions.FrameRendered, OldFrameRendered)
				end
		
				OldFrameRendered = nil
				GuiRef = nil
				CurrentGame = nil
			end)
		
			CurrentGame = OldCoreGame(a, b, RunFunctions, c)
			return CurrentGame
		end
		
		Noclip = PlayerCategory:CreateModule({
			Name = 'Noclip',
			Tooltip = 'Allows you to pass through objects without dying',
			Enabled = function()
				if not require then NotifyPoopSploit('require'); return end
				if not filtergc then NotifyPoopSploit('filtergc'); return end
				if not hookfunction then NotifyPoopSploit('hookfunction'); return end
				if not debug.getupvalue then NotifyPoopSploit('debug.getupvalue'); return end
				
				if not CoreGame then
					CoreGame = require(ReplicatedStorage.Core.Game)
				end
				OldCoreGame = hookfunction(CoreGame.New, CoreGameHook)
		
					CurrentFrameRendered = (function()
					for i, v in filtergc('function', {Name = 'FrameRendered'}) do
						if debug.info(v, 's') == 'ReplicatedStorage.Play' then
							return v
						end
					end
					
					return nil
				end)()
		
				if CurrentFrameRendered then
					CurrentGame = debug.getupvalue(CurrentFrameRendered, 1)
					GuiRef = debug.getupvalue(CurrentFrameRendered, 2)
					OldFrameRendered = hookfunction(CurrentFrameRendered, FrameRenderedHook)
		
					Noclip:Clean(function()
						if restorefunction then
							restorefunction(CurrentFrameRendered)
						elseif OldFrameRendered then
							hookfunction(CurrentFrameRendered, OldFrameRendered)
						end
		
						OldFrameRendered = nil
						GuiRef = nil
						CurrentGame = nil
					end)
				end
		
				Noclip:Clean(function()
					if restorefunction then
						restorefunction(CoreGame.New)
					elseif OldCoreGame then
						hookfunction(CoreGame.New, OldCoreGame)
					end
					OldCoreGame = nil
				end)
			end
		})
	end)
end)