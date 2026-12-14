local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Drawing = Libraries.Drawing
local Util = Libraries.Util

local Players: Players = GetService('Players')
local RunService: RunService = GetService('RunService')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')
local InputService: UserInputService = GetService('UserInputService')

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local Combat = Categories.Combat
local Other = Categories.Other

local safeRef = Util.SafeRef
local getMouseLocation = Util.GetMouseLocation

local require = table.find({'Solara', 'Xeno'}, ({identifyexecutor()})[1]) == nil and require or nil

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
	run(function() -- FullAuto
		local FullAuto
				
		local Modifed = {}
		local FireModes = {}
		
		local function LocalRemoved()
			FullAuto:CleanUp()
		
			for _, Obj in FireModes do
				Obj:Destroy()
			end
		end
		
		local function LocalAdded()
			LocalRemoved()
			FullAuto:Clean(EntityLib.Character.ChildAdded:Connect(function(Child)
				if Child:IsA('Tool') then
					local TimeOut = os.clock() + 5
					local Configuration = Child:FindFirstChild('Configuration')
					local ShotCooldown = Configuration and Configuration:FindFirstChild('ShotCooldown')
		
					if not (Configuration and ShotCooldown) then
						repeat
							Configuration = Child:FindFirstChild('Configuration')
							ShotCooldown = Configuration and Configuration:FindFirstChild('ShotCooldown')
							task.wait()
						until (Configuration and ShotCooldown) or not FullAuto.Enabled or os.clock() >= TimeOut
		
						if not (FullAuto.Enabled and Configuration and ShotCooldown) then return end
					end
		
					local FireMode = Child:FindFirstChild('FireMode')
					if FireMode then
						if not Modifed[FireMode] then
							Modifed[FireMode] = FireMode.Value
						end
		
						FireMode.Value = 'Automatic'
					else
						FireMode = Instance.new('StringValue')
						FireMode.Name = 'FireMode'
						FireMode.Value = 'Automatic'
						FireMode.Parent = Configuration
		
						table.insert(FireModes, FireMode)
					end
		
					FireMode:GetPropertyChangedSignal('Value'):Connect(function()
						Modifed[FireMode] = FireMode.Value
						FireMode.Value = 'Automatic'
					end)
		
					if not Modifed[ShotCooldown] then
						Modifed[ShotCooldown] = ShotCooldown.Value
					end
		
					ShotCooldown.Value = 0
					FullAuto:Clean(ShotCooldown:GetPropertyChangedSignal('Value'):Connect(function()
						ShotCooldown.Value = 0
					end))
				end
			end))
		end
		
		FullAuto = Other:CreateModule({
			Name = 'FullAuto',
			Tooltip = 'ay ay no full auto in the building',
			Function = function(Enabled)
				if Enabled then
					FullAuto:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					FullAuto:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
		
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					for Obj, Value in Modifed do
						Obj.Value = Value
					end
					table.clear(Modifed)
					
					for _, Obj in FireModes do
						Obj:Destroy()
					end
					table.clear(FireModes)
				end
			end
		})
	end)

	run(function() -- SilentAim
		local SilentAim, WallCheck, Part, Range
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local CircleObject, BaseWeapon, oldFire
		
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
		
		SilentAim = Combat:CreateModule({
			Name = 'SilentAim',
			Tooltip = 'Silently Adjusts your aim towards the nearest player',
			Function = function(Enabled)
				if Enabled then
					if not require then
						NotifyPoopSploit('require')
						SilentAim:Toggle(true)
						return
					end
		
					BaseWeapon = require(ReplicatedStorage.WeaponsSystem.Libraries.BaseWeapon)
					oldFire = BaseWeapon.fire
		
					BaseWeapon.fire = function(tbl, origin, direction, ...)
						local entity = EntityLib:GetClosestEntityWithinMouse({
							Part = Part.Value,
							Range = Range.Value,
							WallCheck = WallCheck.Enabled,
							Origin = origin,
							Players = true
						})
		
						if entity then
							return oldFire(tbl, origin, vector.normalize(entity[Part.Value].Position - origin), ...)
						end
						
						return oldFire(tbl, origin, direction, ...)
					end
		
					if Circle.Enabled and not CircleObject then
						CreateCircle()
					end
		
					SilentAim:Clean(RunService.PreRender:Connect(function()
						CircleObject.Position = getMouseLocation()
					end))
				else
					if BaseWeapon and oldFire then
						BaseWeapon.fire = oldFire
					end
		
					oldFire = nil
				end
			end
		})
		
		WallCheck = SilentAim:CreateToggle({
			Name = 'WallCheck',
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
			Default = 0,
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

run(function() -- Other
	run(function() -- NoRecoil
		local NoRecoil
				
		local Modifed = {}
		
		local function LocalRemoved()
			NoRecoil:CleanUp()
		
			for Obj, Value in Modifed do
				Obj.Value = Value
			end
			table.clear(Modifed)
		end
		
		local function ToolAdded(Tool)
			if Tool:IsA('Tool') then
				local TimeOut = os.clock() + 5
				local RecoilMin = safeRef(Tool, {'Configuration', 'RecoilMin'})
				local RecoilMax = safeRef(Tool, {'Configuration', 'RecoilMax'})
		
				if not (RecoilMin and RecoilMax) then
					repeat
						RecoilMin = safeRef(Tool, {'Configuration', 'RecoilMin'})
						RecoilMax = safeRef(Tool, {'Configuration', 'RecoilMax'})
						task.wait()
					until (RecoilMin and RecoilMax) or not NoRecoil.Enabled or os.clock() >= TimeOut
		
					if not (NoRecoil.Enabled and RecoilMin and RecoilMax) then return end
				end
		
				if not Modifed[RecoilMin] then
					Modifed[RecoilMin] = RecoilMin.Value
				end
				if not Modifed[RecoilMax] then
					Modifed[RecoilMax] = RecoilMax.Value
				end
		
				RecoilMin.Value = 0
				RecoilMax.Value = 0
		
				NoRecoil:Clean(RecoilMin:GetPropertyChangedSignal('Value'):Connect(function()
					RecoilMin.Value = 0
				end))
		
				NoRecoil:Clean(RecoilMax:GetPropertyChangedSignal('Value'):Connect(function()
					RecoilMax.Value = 0
				end))
			end
		end
		
		local function LocalAdded()
			NoRecoil:Clean(EntityLib.Character.ChildAdded:Connect(ToolAdded))
		
			local Tool = EntityLib.Character:FindFirstChildOfClass('Tool')
			if Tool then
				ToolAdded(Tool)
			end
		end
		
		NoRecoil = Other:CreateModule({
			Name = 'NoRecoil',
			Tooltip = 'Removes gun recoil.',
			Function = function(Enabled)
				if Enabled then
					NoRecoil:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					NoRecoil:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
		
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					for Obj, Value in Modifed do
						Obj.Value = Value
					end
					table.clear(Modifed)
				end
			end
		})
	end)

	run(function() -- UnlimitedAmmo
		local UnlimitedAmmo
				
		local function ToolAdded(Tool)
			if Tool:IsA('Tool') then
				local TimeOut = os.clock() + 5
				local Ammo = Tool:FindFirstChild('CurrentAmmo')
				local MaxAmmo = safeRef(Tool, {'Configuration', 'AmmoCapacity'})
		
				if not (Ammo and MaxAmmo) then
					repeat
						Ammo = Tool:FindFirstChild('CurrentAmmo')
						MaxAmmo = safeRef(Tool, {'Configuration', 'AmmoCapacity'})
						task.wait()
					until (Ammo and MaxAmmo) or not UnlimitedAmmo.Enabled or os.clock() >= TimeOut
		
					if not (UnlimitedAmmo.Enabled and Ammo and MaxAmmo) then return end
				end
		
				if UnlimitedAmmo.Enabled and MaxAmmo and Ammo then
					Ammo.Value = MaxAmmo.Value
					UnlimitedAmmo:Clean(Ammo:GetPropertyChangedSignal('Value'):Connect(function()
						Ammo.Value = MaxAmmo.Value
					end))
				end
			end
		end
		
		local function LocalAdded()
			UnlimitedAmmo:Clean(EntityLib.Character.ChildAdded:Connect(ToolAdded))
		
			local Tool = EntityLib.Character:FindFirstChildWhichIsA('Tool')
			if Tool then
				ToolAdded(Tool)
			end
		end
		
		local function LocalRemoved()
			UnlimitedAmmo:CleanUp()
		end
		
		UnlimitedAmmo = Other:CreateModule({
			Name = 'UnlimitedAmmo',
			Tooltip = 'Gives you unlimited ammo.',
			Enabled = function()
				UnlimitedAmmo:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
				UnlimitedAmmo:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
		
				if EntityLib.Alive then
					LocalAdded()
				end
			end
		})
	end)
end)