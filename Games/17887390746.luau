local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local RunService: RunService = GetService('RunService')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')
local InputService: UserInputService = GetService('UserInputService')

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Drawing = Libraries.Drawing
local Util = Libraries.Util

local Combat = Categories.Combat
local Other = Categories.Other

local getMouseLocation = Util.GetMouseLocation

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local require = table.find({'xeno', 'solara', 'jjsploit'}, identifyexecutor():lower()) == nil and require or nil

local function Notify(Properties)
    TidalWave:Notify(Properties)
end

local function NotifyPoopSploit(Function)
    Notify({
        Title = 'Poop Sploit',
        Text = `Your executor doesn't support '{Function}'`,
        Type = 'Error',
        Duration = 5,
    })
end

local function run(f)
    f()
end

TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
	camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
end))

run(function() -- Combat
	run(function() -- SilentAim
		local SilentAim, WallCheck, Part, Range
		local Circle, CircleObject, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local RaycastModule, Old
		
		local function CreateCircle()
			CircleObject = Drawing.new('Circle')
			CircleObject.Radius = Range.Value
			CircleObject.FillTransparency = FillTransparency.Value
			CircleObject.OutlineTransparency = OutlineTransparency.Value
			CircleObject.FillColor = FillColor.Color
			CircleObject.OutlineColor = OutlineColor.Color
			CircleObject.Thickness = Thickness.Value
			CircleObject.Position = getMouseLocation()
			CircleObject.Visible = SilentAim.Enabled
			CircleObject.Parent = TidalWave.Gui
		end
		
		local function RemoveCircle()
			if CircleObject then
				CircleObject:Destroy()
				CircleObject = nil
			end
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
		
		SilentAim = Combat:CreateModule({
			Name = 'SilentAim',
			Tooltip = 'Silently adjusts your aim towards the closest player.',
			Function = function(Enabled)
				if Enabled then
					if not require then
						NotifyPoopSploit('require')
						SilentAim:Toggle(true)
						return
					end
		
					if not RaycastModule then
						RaycastModule = require(ReplicatedStorage.Events.Modules.RaycastModule)
					end
					
					Old = RaycastModule.Raycast
					RaycastModule.Raycast = function(Origin, Direction, Filter)
						local Entity = EntityLib:GetClosestEntityWithinMouse({
							Part = Part.Value,
							Range = Range.Value,
							Origin = camera.CFrame.Position,
							WallCheck = WallCheck.Enabled,
							NPCs = true,
							Players = true
						})
		
						if Entity then
							Direction = vector.normalize(Entity[Part.Value] - camera.CFrame.Position) * 1000
						end
		
						return Old(Origin, Direction, Filter)
					end
		
					if Circle.Enabled and not CircleObject then
						CreateCircle()
					end
		
					SilentAim:Clean(RunService.PreRender:Connect(function()
						if CircleObject then
							CircleObject.Position = getMouseLocation()
						end
					end))
				else
					RemoveCircle()
		
					if RaycastModule and Old then
						RaycastModule.Raycast = Old
					end
		
					Old = nil
				end 
			end
		})
		
		WallCheck = SilentAim:CreateToggle({
			Name = 'Wall Check',
			Tooltip = 'Ignores players behind walls'
		})
		
		Part = SilentAim:CreateDropdown({
			Name = 'Part',
			List = {'Head', 'Root'}
		})
		
		Range = SilentAim:CreateSlider({
			Name = 'Range',
			Default = 100,
			Min = 0,
			Max = 1000,
			Function = UpdateCircle
		})
		
		Circle = SilentAim:CreateToggle({
			Name = 'Range Circle',
			Function = function(Enabled)
				if Enabled and SilentAim.Enabled then
					CreateCircle()
				else
					RemoveCircle()
				end
			end
		})
		
		Thickness = Circle:CreateSlider({
			Name = 'Thickness',
			Default = 1,
			Min = 1,
			Max = 10,
			Function = UpdateCircle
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
			Function = UpdateCircle
		})
	end)
end)