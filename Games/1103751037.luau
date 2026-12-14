local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
	return cloneref(game:GetService(Service))
end

local Lighting: Lighting = GetService('Lighting')
local Players: Players = GetService('Players')
local RunService: RunService = GetService('RunService')
local InputService: UserInputService = GetService('UserInputService')
local TweenService: TweenService = GetService('TweenService')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Modules = TidalWave.Modules
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Drawing = Libraries.Drawing
local Util = Libraries.Util
local Signal = Libraries.Signal
local Color3 = Libraries.Color3
local table = Libraries.table
local vector = Libraries.vector

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other

local safeRef = Util.SafeRef
local rollChance = Util.RollChance
local getMouseLocation = Util.GetMouseLocation

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
local rng = Random.new()

TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
	camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
end))

local function Notify(Properties)
	TidalWave:Notify(Properties)
end

local function run(f)
	return f()
end

local function NotifyPoopSploit(FunctionName: string)
	Notify({
		Title = 'Poop Sploit',
		Text = `Your executor doesn't support '{FunctionName}'`,
		Type = 'Error',
		Duration = 5,
	})
end

local fs, Zombies

do
	local PlayerScripts, GuiManager, MainGui, CharGui

	local InitSuccess = TidalWave:WaitForInit(function()
		Zombies = workspace:FindFirstChild('Zombies')
		PlayerScripts = localPlayer:FindFirstChildOfClass('PlayerScripts')
		GuiManager = PlayerScripts and PlayerScripts:FindFirstChild('GuiManager')
		MainGui = GuiManager and GuiManager:FindFirstChild('MainGui')
		CharGui = MainGui and MainGui:FindFirstChild('CharGui')
		return PlayerScripts and Zombies and GuiManager and MainGui and CharGui
	end)
	if not InitSuccess then return end

	fs = {
		CharGui = require(CharGui),
	}
end

TidalWave:RemoveModules({
	'SilentAim', 'TriggerBot', 'Reach', 'Killaura', 'AutoClicker', 'HitboxExpander'
})

run(function() -- EntityLib
	function EntityLib:IsTeammate(Entity)
		return Entity.Player ~= nil
	end
	
	function EntityLib:GetEntityColor(Entity)
		return Entity.Player and Color3.Green or Color3.Red
	end
	
	TidalWave:Clean(Zombies.ChildAdded:Connect(function(Zombie)
		EntityLib:AddEntity(Zombie)
	end))
	
	TidalWave:Clean(Zombies.ChildRemoved:Connect(function(Zombie)
		EntityLib:RemoveEntity(Zombie)
	end))
	
	for _, Zombie in Zombies:GetChildren() do
		EntityLib:AddEntity(Zombie)
	end
end)

run(function() -- Combat
	run(function() -- AutoReload
		local AutoReload
		
		local CachedEnvs = {}
		local LastTool
		local Reload
		local Con
		
		local function ChildAdded(Obj)
			if Obj:IsA('Tool') and not Con then
				LastTool = Obj
				local Script = Obj:FindFirstChildOfClass('LocalScript')
				local CurrentValues = Obj:FindFirstChild('CurrentValues')
				local Clip = CurrentValues and CurrentValues:FindFirstChild('Clip')
				if Script and CurrentValues and Clip then
					local Env = CachedEnvs[Script] or getsenv(Script)
					Reload = Env.reload
					if not CachedEnvs[Script] then
						CachedEnvs[Script] = Env
					end
		
					Con = AutoReload:Clean(Clip:GetPropertyChangedSignal('Value'):Connect(function()
						if Clip.Value <= 0 and Reload then
							task.delay(0.25, Reload)
						end
					end))
				end
			end
		end
		
		local function ChildRemoved(Obj)
			if Obj == LastTool then
				LastTool = nil
				Reload = nil
		
				if Con then
					Con:Disconnect()
					Con = nil
				end
			end
		end
		
		local function LocalAdded()
			AutoReload:Clean(EntityLib.Character.ChildAdded:Connect(ChildAdded))
			AutoReload:Clean(EntityLib.Character.ChildRemoved:Connect(ChildRemoved))
		
			local Tool = EntityLib.Character:FindFirstChildOfClass('Tool')
			if Tool then
				ChildAdded(Tool)
			end
		end
		
		local function LocalRemoved()
			table.clear(CachedEnvs)
		end
		
		AutoReload = Other:CreateModule({
			Name = 'AutoReload',
			Tooltip = 'Automatically reloads your gun.',
			Function = function(Enabled)
				if Enabled then
					AutoReload:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					AutoReload:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					table.clear(CachedEnvs)
					LastTool = nil
					Reload = nil
					Con = nil
				end
			end
		})
	end)

	run(function() -- AutoSkip
		local AutoSkip
		
		AutoSkip = Other:CreateModule({
			Name = 'AutoSkip',
			Tooltip = 'Automatically skips day.',
			Enabled = function()
				local VoteSkip = ReplicatedStorage.RemoteFunctions.VoteSkip
				local CanVote = ReplicatedStorage.Values.Vote
		
				AutoSkip:Clean(CanVote:GetPropertyChangedSignal('Value'):Connect(function()
					VoteSkip:InvokeServer()
				end))
		
				if CanVote.Value then
					VoteSkip:InvokeServer()
				end
			end
		})
	end)

	run(function() -- NoRecoil
		local NoRecoil
		
		NoRecoil = Other:CreateModule({
			Name = 'NoRecoil',
			Tooltip = 'Removes gun recoil.',
			Enabled = function()
				local Old = fs.CharGui.AddRecoil
				fs.CharGui.AddRecoil = function() end
				NoRecoil:Clean(function()
					fs.CharGui.AddRecoil = Old
				end)
			end
		})
	end)

	run(function() -- SilentAim
		local SilentAim, WallCheck, Mode, Range, HitChance, HeadshotChance, AutoFire, AutoFireKeybind, MaxDistance
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local OldNamecall, CircleObject
		local Pressed = false
		
		local IGNORED_SCRIPTS = {
			Invisicam = true,
			CameraModule = true,
			Popper = true,
			ClickToMoveController = true,
			ClickToMoveDisplay = true,
			PathDisplay = true
		}
		
		local function RemoveCircle()
			if CircleObject then
				CircleObject:Destroy()
				CircleObject = nil
			end
		end
		
		local function CreateCircle()
			RemoveCircle()
			CircleObject = Drawing.new('Circle')
			CircleObject.Radius = Range.Value
			CircleObject.FillTransparency = FillTransparency.Value
			CircleObject.OutlineTransparency = OutlineTransparency.Value
			CircleObject.FillColor = FillColor.Color
			CircleObject.OutlineColor = OutlineColor.Color
			CircleObject.Thickness = Thickness.Value
			CircleObject.Position = getMouseLocation()
			CircleObject.Visible = true
			CircleObject.Parent = TidalWave.Gui
		end
		
		local function UpdateCircle()
			if CircleObject then
				CircleObject.Radius = Range.Value
				CircleObject.FillTransparency = FillTransparency.Value
				CircleObject.OutlineTransparency = OutlineTransparency.Value
				CircleObject.FillColor = FillColor.Color
				CircleObject.OutlineColor = OutlineColor.Color
				CircleObject.Thickness = Thickness.Value
			end
		end
		
		local function Sort(a, b)
			local aChar, bChar = a.Entity.Character, b.Entity.Character
			local aIsGuardian, bIsGuardian = aChar.Name == 'GuardianZombie', bChar.Name == 'GuardianZombie'
			if aIsGuardian and bIsGuardian then
				return a.Magnitude < b.Magnitude
			elseif bIsGuardian then
				return false
			end
		
			return aIsGuardian or a.Magnitude < b.Magnitude
		end
		
		local function GetTarget(Origin, IgnoreList)
			if rollChance(HitChance.Value) then
				local TargetPart = rollChance(HeadshotChance.Value) and 'Head' or 'Root'
				local EntityFunction = Mode.Value == 'Mouse' and EntityLib.GetClosestEntityWithinMouse or EntityLib.GetClosestEntity
				local Entity = EntityFunction(EntityLib, {
					Range = Range.Value,
					Part = TargetPart,
					Origin = Origin,
					IgnoreList = IgnoreList,
					WallCheck = WallCheck.Enabled,
					Players = false,
					NPCs = true,
					Sort = Sort
				})
		
				return Entity, Entity and Entity[TargetPart] or nil, Origin
			end
		
			return nil
		end
		
		SilentAim = Combat:CreateModule({
			Name = 'SilentAim',
			Tooltip = 'Silently adjusts your aim towards the closest zombie.',
			ExtraText = 'FinalStand',
			Function = function(Enabled)
				if Enabled then
					OldNamecall = hookmetamethod(game, '__namecall', function(self, ...)
						if getnamecallmethod() ~= 'FindPartOnRayWithIgnoreList' or checkcaller() then return OldNamecall(self, ...) end
		
						local Caller = getcallingscript()
						if Caller and IGNORED_SCRIPTS[Caller.Name] then return OldNamecall(self, ...) end
		
						local Args = {...}
						if typeof(Args[1]) == 'Ray' then
							local Entity, TargetPart, Origin = GetTarget(Args[1].Origin, {Args[2]})
							if Entity then
								local Direction = vector.normalize(TargetPart.Position - Origin)
								Args[1] = Ray.new(Origin, Direction * vector.magnitude(Args[1].Direction :: vector))
							end
						end
		
						return OldNamecall(self, table.unpack(Args))
					end)
		
					if Circle.Enabled and Mode.Value ~= 'Position' then
						CreateCircle()
					end
		
					local Button = safeRef(localPlayer, {'PlayerGui', 'ScreenGui', 'TouchControls', 'RightSide', 'AttackButton'})
					Pressed = false
		
					SilentAim:Clean(RunService.PreRender:Connect(function()
						if CircleObject then
							CircleObject.Position = getMouseLocation()
						end
		
						if AutoFire.Enabled then
							if Button then
								local TargetPart = rollChance(HeadshotChance.Value) and 'Head' or 'Root'
								local EntityFunction = Mode.Value == 'Mouse' and EntityLib.GetClosestEntityWithinMouse or EntityLib.GetClosestEntity
								local Entity = EntityFunction(EntityLib, {
									Range = Mode.Value == 'Mouse' and Range.Value or MaxDistance.Value,
									Part = TargetPart,
									WallCheck = WallCheck.Enabled,
									Players = false,
									NPCs = true,
									Sort = Sort
								})
		
								if Entity and not Pressed then
									Pressed = true
									firesignal(Button.MouseButton1Down)
								elseif Pressed then
									Pressed = false
									firesignal(Button.InputEnded)
								end
							else
								Button = safeRef(localPlayer, {'PlayerGui', 'ScreenGui', 'TouchControls', 'RightSide', 'AttackButton'})
							end
						end
					end))
				else
					RemoveCircle()
		
					if OldNamecall then
						hookmetamethod(game, '__namecall', OldNamecall)
						OldNamecall = nil
					end
				end
			end,
		})
		
		WallCheck = SilentAim:CreateToggle({
			Name = 'Wall Check',
			Default = true
		})
		
		Mode = SilentAim:CreateDropdown({
			Name = 'Mode',
			List = {'Mouse', 'Position'},
			Tooltip = 'Mouse - Checks for entities near the mouse\'s position\nPosition - Checks for entities near the local character',
			Function = function(Val)
				if Val == 'Mouse' and SilentAim.Enabled and Circle.Enabled then
					CreateCircle()
				else
					RemoveCircle()
				end
			end,
		})
		
		Range = SilentAim:CreateSlider({
			Name = 'Range',
			Default = 100,
			Min = 1,
			Max = 1000,
			Suffix = 'px',
			Function = UpdateCircle,
		})
		
		HitChance = SilentAim:CreateSlider({
			Name = 'Hit Chance',
			Default = 100,
			Min = 0,
			Max = 100,
			Suffix = '%'
		})
		
		HeadshotChance = SilentAim:CreateSlider({
			Name = 'Headshot Chance',
			Default = 65,
			Min = 0,
			Max = 100,
			Suffix = '%'
		})
		
		AutoFire = SilentAim:CreateToggle({
			Name = 'Auto Fire',
			Tooltip = 'Automatically fires when certain conditions are met.',
			Function = function(Enabled)
				if Pressed and not Enabled then
					Pressed = false
					local Button = safeRef(localPlayer, {'PlayerGui', 'ScreenGui', 'TouchControls', 'RightSide', 'AttackButton'})
					if Button then
						firesignal(Button.InputEnded)
					end
				end
			end
		})
		
		AutoFireKeybind = AutoFire:CreateKeybind({
			Name = 'Auto Fire',
		})
		
		AutoFireKeybind.Triggered:Connect(function(Pressed, Held)
			if Pressed or (Held and AutoFire.Enabled ~= Held) then
				AutoFire:Toggle()
			end
		end)
		
		MaxDistance = AutoFire:CreateSlider({
			Name = 'Max Distance',
			Default = 1000,
			Min = 0,
			Max = 1000
		})
		
		Circle = Mode:BindToggleTo('Mouse', {
			Name = 'Range Circle',
			Function = function(Enabled)
				if Enabled and SilentAim.Enabled then
					CreateCircle()
				else
					RemoveCircle()
				end
			end
		})
		
		OutlineColor = Circle:CreateColorPicker({
			Name = 'Outline Color',
			Function = UpdateCircle
		})
		
		FillColor = Circle:CreateColorPicker({
			Name = 'Fill Color',
			Transparency = 1,
			Function = UpdateCircle
		})
		
		OutlineTransparency = Circle:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Function = UpdateCircle
		})
		
		FillTransparency = Circle:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 1,
			Function = UpdateCircle,
		})
		
		Thickness = Circle:CreateSlider({
			Name = 'Thickness',
			Default = 1,
			Min = 1,
			Max = 10,
			Function = UpdateCircle
		})
	end)
end)