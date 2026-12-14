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
local Color3 = Libraries.Color3
local table = Libraries.table
local vector = Libraries.vector

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other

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

for _, module in {'SilentAim', 'Killaura', 'Reach', 'AutoClicker'} do
    TidalWave:RemoveModule(module)
end

run(function() -- EntityLib
    function EntityLib:IsTeammate(Entity)
        if Entity.Player and TidalWave:IsFriend(Entity.Player) then return true end
    	if Entity.Player and not select(2, Whitelist:Get(Entity.Player)) then return true end
        return false
    end

    function EntityLib:GetEntityColor(Entity)
        return TidalWave:GetFriendColor(Entity.Player) or Color3.Red
    end

    local function ChildAdded(Obj)
        if Obj:IsA('Model') then
            local Animate = Obj:WaitForChild('Animate', 5)

            if Animate and Animate.ClassName == 'Script' then
                EntityLib:AddEntity(Obj)
            end
        end
    end

    local function ChildRemoved(Obj)
        if Obj:IsA('Model') then
            local Entity = EntityLib:FindNPC(Obj)
            if Entity then
                EntityLib:RemoveEntity(Entity.Character)
            end
        end
    end

    TidalWave:Clean(workspace.ChildAdded:Connect(ChildAdded))
    TidalWave:Clean(workspace.ChildRemoved:Connect(ChildRemoved))

    for _, v in workspace:GetChildren() do
        if v:IsA('Model') then
            task.spawn(ChildAdded, v)
        end
    end
end)

local WeaponClient
local ShootFunction
local ShootPacket
local OldSend
local WeaponManager
local Viewmodel

local function GrabWeaponManager()
    if WeaponManager then return true end

    if require then
        WeaponManager = require(ReplicatedStorage.Common.Managers.WeaponManager)

        return WeaponManager ~= nil
    end

    return false
end

local function GrabShootPacket()
    if ShootPacket then return true end

    if require and debug.getupvalue then
        WeaponClient = require(localPlayer.PlayerScripts.Start.Game.WeaponClient)

        ShootFunction = WeaponClient and debug.getupvalue(WeaponClient.__setValues, 1) or nil
        ShootPacket = ShootFunction and debug.getupvalue(ShootFunction, 14) or nil

        return ShootFunction ~= nil and WeaponClient ~= nil and ShootPacket ~= nil and WeaponManager ~= nil
    end

    return false
end

run(function() -- Combat
	run(function() -- FullAuto
		local FullAuto, Firerate
				
		FullAuto = Other:CreateModule({
			Name = 'FullAuto',
			Tooltip = 'Makes your gun fully automatic',
			Enabled = function()
				if not require then NotifyPoopSploit('require'); return end
				if not debug.getupvalue then NotifyPoopSploit('getupvalue'); return end
		
				if GrabShootPacket() then
					FullAuto:Clean(InputService.InputBegan:Connect(function(Input)
						if Input.UserInputType == Enum.UserInputType.MouseButton1 then
							repeat
								ShootFunction()
								task.wait(1 / Firerate.Value)
							until not InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or not FullAuto.Enabled
						end
					end))
				else
					Notify({
						Text = 'Failed to find packet',
						Duration = 5,
						Type = 'Error'
					})
				end
			end
		})
		
		Firerate = FullAuto:CreateSlider({ 
			Name = 'Firerate',
			Default = 5,
			Min = 1,
			Max = 20
		})
	end)

	run(function() -- SilentAim
		local SilentAim, WallCheck, Part, Range
				
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local CircleObject
		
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
		
		local Params = RaycastParams.new()
		Params.RespectCanCollide = true
		
		SilentAim = Combat:CreateModule({
			Name = 'SilentAim',
			Tooltip = 'Silently Adjusts your aim towards the nearest player',
			ExtraText = 'OneTap',
			Enabled = function()
				if not require then NotifyPoopSploit('require'); return end
				if not debug.getupvalue then NotifyPoopSploit('getupvalue'); return end
		
				if GrabShootPacket() and GrabWeaponManager() then
					OldSend = ShootPacket.send
					local OldCast = WeaponManager.cast
					local Entity
		
					ShootPacket.send = function(tbl)
						if Entity then
							local List = {EntityLib.Character}
							for _, v in EntityLib.List do
								table.insert(List, v.Character)
							end
							Params.FilterDescendantsInstances = List
		
							local Direction = vector.normalize(Entity.Head.Position - tbl.origin)
							local Raycast = workspace:Raycast(tbl.origin, Direction * 5000)
							tbl.direction = Direction
		
							if not WallCheck.Enabled or (WallCheck.Enabled and Raycast and Raycast.Instance.Parent == Entity.Character) then
								tbl.position = Raycast and Raycast.Position or Entity.Head.Position
								tbl.hitResult = Entity.Character
								tbl.hitPart = safeRef(Entity.Character, {'Hitbox', 'Hitbox_Head'}) or Entity.Head
							end
		
							Entity = nil
						end
		
						return OldSend(tbl)
					end
		
					WeaponManager.cast = function(Origin, Direction, BulletSpeed, MaxDistance, IgnoreList, FunctionTable, Bool1, Bool2, Bool3, BulletColor)
						if not Entity then
							Entity = EntityLib:GetClosestEntityWithinMouse({
								Part = Part.Value,
								Range = Range.Value,
								WallCheck = WallCheck.Enabled,
								Origin = Origin,
								Players = true,
								NPCs = true
							})
						end
						
						if Entity then
							Direction = vector.normalize(Entity.Head.Position - Origin)
						end
		
						return OldCast(Origin, Direction, BulletSpeed, MaxDistance, IgnoreList, FunctionTable, Bool1, Bool2, Bool3, BulletColor)
					end
		
					SilentAim:Clean(function()
						ShootPacket.send = OldSend
						WeaponManager.cast = OldCast
						OldSend = nil
						OldCast = nil
					end)
				else
					if not WeaponManager then
						Notify({
							Text = 'Failed to find WeaponManager',
							Duration = 5,
							Type = 'Error'
						})
					else
						Notify({
							Text = 'Failed to find shoot packet',
							Duration = 5,
							Type = 'Error'
						})
					end
				end
		
				if Circle.Enabled and not CircleObject then
					CreateCircle()
				end
		
				SilentAim:Clean(RunService.PreRender:Connect(function()
					if CircleObject then
						CircleObject.Position = getMouseLocation()
					end
				end))
		
				SilentAim:Clean(RemoveCircle)
			end,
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
		
		OutlineTransparency = Circle:CreateSlider({
			Name = 'Outline Transparency',
			Default = 0,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Function = UpdateCircle
		})
		
		FillTransparency = Circle:CreateSlider({
			Name = 'Fill Transparency',
			Default = 1,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Function = UpdateCircle
		})
	end)
end)

run(function() -- Other
	run(function() -- InfiniteFirerate
		local InfiniteFirerate
				
		InfiniteFirerate = Other:CreateModule({
			Name = 'InfiniteFirerate',
			Tooltip = 'Removes the cooldown between shooting',
			Enabled = function()
				if GrabWeaponManager() then
					WeaponManager.Constants.DEFAULT_PISTOL_FIRERATE = 9e9
					WeaponManager.Constants.DEFAULT_FIRERATE = 9e9
		
					InfiniteFirerate:Clean(function()
						WeaponManager.Constants.DEFAULT_PISTOL_FIRERATE = 4
						WeaponManager.Constants.DEFAULT_FIRERATE = 2
					end)
				else
					Notify({
						Text = 'Failed to find WeaponManager',
						Duration = 5,
						Type = 'Error'
					})
				end
			end
		})
	end)

	run(function() -- InstantReload
		local InstantReload
				
		InstantReload = Other:CreateModule({
			Name = 'InstantReload',
			Tooltip = 'Instantly reloads your gun',
			Enabled = function()
				if not require then NotifyPoopSploit('require'); return end
		
				if GrabWeaponManager() then
					WeaponManager.Constants.DEFAULT_RELOAD_TIME = 0
					WeaponManager.Constants.DEFAULT_PISTOL_RELOAD_TIME = 0
		
					InstantReload:Clean(function()
						WeaponManager.Constants.DEFAULT_RELOAD_TIME = 0.75
						WeaponManager.Constants.DEFAULT_PISTOL_RELOAD_TIME = 0.5
					end)
				else
					Notify({
						Text = 'Failed to find WeaponManager',
						Duration = 5,
						Type = 'Error'
					})
				end
			end
		})
	end)

	run(function() -- NoRecoil
		local NoRecoil
				
		NoRecoil = Other:CreateModule({
			Name = 'NoRecoil',
			Tooltip = 'Removes gun recoil',
			Enabled = function()
				if not require then NotifyPoopSploit('require'); return end
				if not debug.setupvalue then NotifyPoopSploit('setupvalue'); return end
		
				if not Viewmodel then
					Viewmodel = require(localPlayer.PlayerScripts.Start.Game.ViewmodelClient)
				end
		
				if Viewmodel then
					local FakeViewmodel = newproxy(true)
					local FakeCamera = newproxy(true)
					local OldViewmodel
					local OldFunction
		
					debug.setupvalue(Viewmodel.startViewmodel, 8, {RenderStepped = {Connect = function(_, Function)
						OldFunction = Function
						OldViewmodel = debug.getupvalue(Function, 1)
						
						getmetatable(FakeViewmodel).__index = function(self, i)
							if i == 'Parent' then
								return FakeCamera
							else
								return OldViewmodel[i]
							end
						end
		
						getmetatable(FakeCamera).__index = function(self, i)
							return camera[i]
						end
		
						getmetatable(FakeCamera).__newindex = function() end
		
						debug.setupvalue(Function, 1, FakeViewmodel)
						debug.setupvalue(Function, 2, FakeCamera)
		
						return RunService.RenderStepped:Connect(Function)
					end}})
		
					if EntityLib.Alive then
						local CurrentWeapon = EntityLib.Character:GetAttribute('currentWeapon') or 'Primary'
						CurrentWeapon = EntityLib.Character:GetAttribute(`{CurrentWeapon:lower()}Weapon`)
						if CurrentWeapon then
							Viewmodel.endViewmodel()
							Viewmodel.startViewmodel(CurrentWeapon)
						end
					end
		
					NoRecoil:Clean(function()
						debug.setupvalue(Viewmodel.startViewmodel, 8, RunService)
						if OldFunction then
							debug.setupvalue(OldFunction, 1, OldViewmodel)
							debug.setupvalue(OldFunction, 2, camera)
						end
					end)
				else
					Notify({
						Text = 'Failed to find Viewmodel',
						Duration = 5,
						Type = 'Error'
					})
				end
			end
		})
	end)

	run(function() -- UnlimitedAmmo
		local UnlimitedAmmo
		
		UnlimitedAmmo = Other:CreateModule({
			Name = 'UnlimitedAmmo',
			Tooltip = 'Gives you unlimited ammo',
			Enabled = function()
				if GrabWeaponManager() then
					WeaponManager.Constants.DEFAULT_MAGAZINE = 9e9
		
					UnlimitedAmmo:Clean(function()
						WeaponManager.Constants.DEFAULT_MAGAZINE = 1
					end)
				else
					Notify({
						Text = 'Failed to find WeaponManager',
						Duration = 5,
						Type = 'Error'
					})
				end
			end
		})
	end)
end)