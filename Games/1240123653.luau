local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local RunService: RunService = GetService('RunService')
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

for _, v in {workspace.enemies, workspace.BossFolder} do
    TidalWave:Clean(v.ChildAdded:Connect(function(Child)
        EntityLib:AddEntity(Child)
    end))

    TidalWave:Clean(v.ChildRemoved:Connect(function(Child)
        EntityLib:RemoveEntity(Child)
    end))

    for _, v2 in v:GetChildren() do
        EntityLib:AddEntity(v2)
    end
end

run(function() -- Combat
	run(function() -- SilentAim
		local SilentAim, WallCheck, Part, Range
		local Circle, CircleObject, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local Old
		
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
		
		local function RemoveCircle()
			if CircleObject then
				CircleObject:Destroy()
				CircleObject = nil
			end
		end
		
		local function CreateCircle()
			RemoveCircle()
			CircleObject = Drawing.new('Circle')
			UpdateCircle()
			CircleObject.Position = getMouseLocation()
			CircleObject.Visible = SilentAim.Enabled
			CircleObject.Parent = TidalWave.Gui
		end
		
		SilentAim = Combat:CreateModule({
			Name = 'SilentAim',
			Tooltip = 'Silently adjusts your aim towards the closest zombie',
			Enabled = function()
				if not hookfunction then
					NotifyPoopSploit('hookfunction')
					SilentAim:Toggle(true)
					return
				end
		
				if not getcallingscript then
					NotifyPoopSploit('getcallingscript')
					SilentAim:Toggle(true)
					return
				end
		
				Old = hookfunction(Ray.new, function(Origin, Direction)
					local CallingScript = getcallingscript()
					if CallingScript and CallingScript.Name == 'GunController' then
						local Entity = EntityLib:GetClosestEntityWithinMouse({
							Part = Part.Value,
							Range = Range.Value,
							WallCheck = WallCheck.Enabled,
							Origin = Origin,
							NPCs = true,
							Players = false
						})
		
						if Entity then
							return Old(Origin, Entity[Part.Value].Position - Origin)
						end
					end
		
					return Old(Origin, Direction)
				end)
		
				if Circle.Enabled and not CircleObject then
					CreateCircle()
				end
				
				SilentAim:Clean(RunService.PreRender:Connect(function()
					if CircleObject then
						CircleObject.Position = getMouseLocation()
					end
				end))
		
				SilentAim:Clean(function()
					RemoveCircle()
					if restorefunction then
						restorefunction(Ray.new)
					else
						hookfunction(Ray.new, Old)
					end
					Old = nil
				end)
			end
		})
		
		WallCheck = SilentAim:CreateToggle({
			Name = 'WallCheck',
			Tooltip = 'Ignores zombies behind walls',
		})
		
		Part = SilentAim:CreateDropdown({
			Name = 'Part',
			List = {'Head', 'Root', 'Closest'}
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