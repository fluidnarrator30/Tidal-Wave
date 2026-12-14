local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local TweenService: TweenService = GetService('TweenService')
local RunService: RunService = GetService('RunService')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')
local InputService: UserInputService = GetService('UserInputService')

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Drawing = Libraries.Drawing
local Util = Libraries.Util

local Combat = Categories.Combat

local getMouseLocation = Util.GetMouseLocation

local require = if identifyexecutor and table.find({'xeno', 'solara', 'jjsploit'}, identifyexecutor():lower()) then require else nil

local function run(f)
    f()
end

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

TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
	camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
end))

run(function() -- Combat
	run(function() -- SilentAim
		local SilentAim, WallCheck, WallBang, Part, Range
				
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local circleObject, projectileModule, old
		
		local function CreateCircle()
			circleObject = Drawing.new('Circle')
			circleObject.Radius = Range.Value
			circleObject.FillTransparency = FillTransparency.Value
			circleObject.OutlineTransparency = OutlineTransparency.Value
			circleObject.FillColor = FillColor.Color
			circleObject.OutlineColor = OutlineColor.Color
			circleObject.Thickness = Thickness.Value
			circleObject.Position = getMouseLocation()
			circleObject.Visible = SilentAim.Enabled
			circleObject.Parent = TidalWave.Gui
		end
		
		local function RemoveCircle()
			if circleObject then
				circleObject:Destroy()
				circleObject = nil
			end
		end
		
		local function UpdateCircle()
			if circleObject then
				circleObject.Radius = Range.Value
				circleObject.FillTransparency = FillTransparency.Value
				circleObject.OutlineTransparency = OutlineTransparency.Value
				circleObject.FillColor = FillColor.Color
				circleObject.OutlineColor = OutlineColor.Color
				circleObject.Thickness = Thickness.Value
			end
		end
		
		SilentAim = Combat:CreateModule({
			Name = 'SilentAim',
			Tooltip = 'Silently adjusts your aim towards the nearest target',
			Function = function(enabled)
				if enabled then
					if not require then
						NotifyPoopSploit('require')
						SilentAim:Toggle(true)
						return
					end
		
					projectileModule = require(ReplicatedStorage.ModuleScripts.GunModules.GunFramework.Projectile)
		
					old = projectileModule.Cast
					projectileModule.Cast = function(self, Tick, Origin, Direction, BulletForce)
						local Entity = EntityLib:GetClosestEntityWithinMouse({
							Part = Part.Value,
							Range = Range.Value,
							Origin = Origin,
							WallCheck = WallCheck.Enabled,
							NPCs = false,
							Players = true
						})
		
						if Entity then
							if WallBang.Enabled and not WallCheck.Enabled then
								Origin = Entity[Part.Value].Position
								local LookVector = Entity[Part.Value].CFrame.LookVector
								return old(self, Tick, Origin - (LookVector * 3), Origin + (LookVector * 1000), BulletForce)
							end
		
							return old(self, Tick, Origin, Origin + (Entity[Part.Value].Position - Origin), BulletForce)
						end
		
						return old(self, Tick, Origin, Direction, BulletForce)
					end
		
					if Circle.Enabled and not circleObject then
						CreateCircle()
					end
		
					SilentAim:Clean(InputService.InputChanged:Connect(function(Input)
						if Input.UserInputType == Enum.UserInputType.MouseMovement and circleObject then
							circleObject.Position = getMouseLocation()
						end
					end))
				else
					if projectileModule and old then
						projectileModule.Cast = old
					end
		
					old = nil
					RemoveCircle()
				end
			end
		})
		
		WallCheck = SilentAim:CreateToggle({
			Name = 'WallCheck',
			Tooltip = 'Ignores players behind walls',
			Function = function(enabled)
				WallBang:SetVisible(not enabled)
			end
		})
		
		WallBang = SilentAim:CreateToggle({
			Name = 'WallBang',
			Tooltip = 'Allows you to shoot players through walls (Works best when shooting towards the air)'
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
		
		OutlineColor = Circle:CreateColorPicker({
			Name = 'Outline Color',
			Function = UpdateCircle
		})
		
		FillColor = Circle:CreateColorPicker({
			Name = 'Fill Color',
			Transparency = 1,
			Function = UpdateCircle
		})
		
		OutlineTransparency = Circle:CreateSlider({
			Name = 'Outline Transparency',
			Function = UpdateCircle
		})
		
		FillTransparency = Circle:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 1,
			Function = UpdateCircle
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