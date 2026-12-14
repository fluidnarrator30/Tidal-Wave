local cloneref = cloneref or function(obj)
	return obj
end

local function getService(service)
    return cloneref(game:GetService(service))
end

local Players: Players = getService('Players')
local TweenService: TweenService = getService('TweenService')
local RunService: RunService = getService('RunService')
local ReplicatedStorage: ReplicatedStorage = getService('ReplicatedStorage')
local InputService: UserInputService = getService('UserInputService')

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Drawing = Libraries.Drawing
local Util = Libraries.Util

local Combat = Categories.Combat
local Other = Categories.Other

local getMouseLocation = Util.GetMouseLocation

local require = if identifyexecutor and table.find({'xeno', 'solara', 'jjsploit'}, identifyexecutor():lower()) == nil then require else nil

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

local lst

do
	lst = {
		BlasterController = require(ReplicatedStorage.Blaster.Scripts.BlasterController)
	}
end

run(function() -- Combat
	run(function() -- SilentAim
		local SilentAimbot, WallCheck, Part, Range
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local fakeCamera = newproxy(true)
		local circleObject
		
		getmetatable(fakeCamera).__index = function(_, key)
			local entity = EntityLib:GetClosestEntityWithinMouse({
				Part = Part.Value,
				Range = Range.Value,
				Origin = camera.CFrame.Position,
				WallCheck = WallCheck.Enabled,
				NPCs = false,
				Players = true
			})
		
			if entity then
				return CFrame.lookAt(camera.CFrame.Position, entity[Part.Value].Position)
			end
		
			return camera.CFrame
		end
		
		local function updateCircle()
			if circleObject then
				circleObject.Radius = Range.Value
				circleObject.FillTransparency = FillTransparency.Value
				circleObject.OutlineTransparency = OutlineTransparency.Value
				circleObject.FillColor = FillColor.Color
				circleObject.OutlineColor = OutlineColor.Color
				circleObject.Thickness = Thickness.Value
			end
		end
		
		local function removeCircle()
			if circleObject then
				circleObject:Destroy()
				circleObject = nil
			end
		end
		
		local function createCircle()
			removeCircle()
		
			circleObject = Drawing.new('Circle')
			updateCircle()
			circleObject.Position = getMouseLocation()
			circleObject.Visible = SilentAimbot.Enabled
			circleObject.Parent = TidalWave.Gui
		end
		
		SilentAimbot = Combat:CreateModule({
			Name = 'SilentAimbot',
			Tooltip = 'Silently adjusts your aim towards the nearest target',
			Enabled = function()
				debug.setupvalue(lst.BlasterController.shoot, 3, fakeCamera)
		
				if Circle.Enabled then
					createCircle()
				end
		
				SilentAimbot:Clean(RunService.PreRender:Connect(function()
					if circleObject then
						circleObject.Position = getMouseLocation()
					end
				end))
		
				SilentAimbot:Clean(function()
					debug.setupvalue(lst.BlasterController.shoot, 3, camera)
					removeCircle()
				end)
			end
		})
		
		WallCheck = SilentAimbot:CreateToggle({
			Name = 'WallCheck',
			Tooltip = 'Ignores players behind walls'
		})
		
		Part = SilentAimbot:CreateDropdown({
			Name = 'Part',
			List = {'Head', 'Root'}
		})
		
		Range = SilentAimbot:CreateSlider({
			Name = 'Range',
			Default = 100,
			Min = 0,
			Max = 1000,
			Function = updateCircle
		})
		
		Circle = SilentAimbot:CreateToggle({
			Name = 'Range Circle',
			Function = function(Enabled)
				if Enabled and SilentAimbot.Enabled then
					createCircle()
				else
					removeCircle()
				end
			end
		})
		
		Thickness = Circle:CreateSlider({
			Name = 'Thickness',
			Default = 1,
			Min = 1,
			Max = 10,
			Function = updateCircle
		})
		
		OutlineColor = Circle:CreateColorPicker({
			Name = 'Outline Color',
			Function = updateCircle
		})
		
		FillColor = Circle:CreateColorPicker({
			Name = 'Fill Color',
			Transparency = 1,
			Function = updateCircle
		})
		
		OutlineTransparency = Circle:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Function = updateCircle
		})
		
		FillTransparency = Circle:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 1,
			Function = updateCircle
		})
	end)
end)

run(function() -- Other
	run(function() -- NoRecoil
		local NoRecoil
				        
		NoRecoil = Other:CreateModule({
			Name = 'NoRecoil',
			Tooltip = 'Removes recoil when shooting your gun',
			Enabled = function()
				local oldRecoil = lst.BlasterController.recoil
				
				lst.BlasterController.recoil = function()
					return nil
				end
		
				NoRecoil:Clean(function()
					if oldRecoil then
						BlasterController.recoil = oldRecoil
					end
				end)
			end
		})
	end)
end)