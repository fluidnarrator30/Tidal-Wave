local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')
local RunService: RunService = GetService('RunService')
local InputService: UserInputService = GetService('UserInputService')

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Modules = TidalWave.Modules
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Drawing = Libraries.Drawing
local Util = Libraries.Util
local Whitelist = Libraries.Whitelist

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other
local Animations = Categories.Animations
local Server = Categories.Server

local getFullName = Util.GetFullName
local safeRef = Util.SafeRef
local getMouseLocation = Util.GetMouseLocation

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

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

TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
    camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
end))

run(function() -- EntityLib
    function EntityLib:IsTeammate(Entity)
		if Entity.Player and TidalWave:IsFriend(Entity.Player) then return true end
    	if Entity.Player and not select(2, Whitelist:Get(Entity.Player)) then return true end
        return TidalWave:IsFriend(Entity.Player) or not select(2, Whitelist:Get(Entity.Player))
    end
end)

run(function() -- Combat
	run(function() -- SilentAim
		local SilentAim, WallCheck, Part, Range
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local BulletHandler, Old, CircleObject
		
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
			Tooltip = 'Silently Adjusts your aim towards the nearest player',
			Function = function(Enabled)
				if Enabled then
					if not BulletHandler then
						BulletHandler = require(ReplicatedStorage.ModuleScripts.GunModules.BulletHandler)
					end
		
					Old = BulletHandler.Fire
		
					BulletHandler.Fire = function(tbl)
						local Entity = EntityLib:GetClosestEntityWithinMouse({
							Part = Part.Value,
							Range = Range.Value,
							WallCheck = WallCheck.Enabled,
							Origin = tbl.Origin,
							Players = true,
							NPCs = true
						})
		
						if Entity then
							tbl.Direction = (Entity[Part.Value].Position - camera.CFrame.Position)
						end
		
						return Old(tbl)
					end
		
					if Circle.Enabled and not CircleObject then
						CreateCircle()
					end
		
					SilentAim:Clean(InputService.InputChanged:Connect(function(Input)
						if Input.UserInputType == Enum.UserInputType.MouseMovement and CircleObject then
							CircleObject.Position = getMouseLocation()
						end
					end))
				else
					if BulletHandler and Old then
						BulletHandler.Fire = Old
					end
					Old = nil
		
					RemoveCircle()
				end
			end
		})
		
		WallCheck = SilentAim:CreateToggle({
			Name = 'Wall Check',
			Tooltip = 'Ignores players behind walls',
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