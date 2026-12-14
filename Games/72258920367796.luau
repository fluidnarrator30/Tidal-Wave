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
        return false
    end

    local function ChildAdded(Child)
        if Child.ClassName == 'Model' then
            local Animate = Child:WaitForChild('Animate', 5)
            if Animate and Animate.ClassName == 'Script' then
                EntityLib:AddEntity(Child)
            end
        end
    end

    TidalWave:Clean(workspace.ChildAdded:Connect(ChildAdded))
    TidalWave:Clean(workspace.ChildRemoved:Connect(function(Child)
        if Child.ClassName == 'Model' then
            local Character = EntityLib:FindNPC(Child)
            if Character then
                EntityLib:RemoveEntity(Character.Character)
            end
        end
    end))

    for _, v in workspace:GetChildren() do
        if v.ClassName == 'Model' then
            task.spawn(ChildAdded, v)
        end
    end
end)

run(function() -- Combat
	run(function() -- SilentAim
		local SilentAimbot, WallCheck, Part, Range
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local CircleObject
		
		local function updateCircle()
			if CircleObject then
				CircleObject.Radius = Range.Value
				CircleObject.FillTransparency = FillTransparency.Value
				CircleObject.OutlineTransparency = OutlineTransparency.Value
				CircleObject.FillColor = FillColor.Color
				CircleObject.OutlineColor = OutlineColor.Color
				CircleObject.Thickness = Thickness.Value
			end
		end
		
		local function removeCircle()
			if CircleObject then
				CircleObject:Destroy()
				CircleObject = nil
			end
		end
		
		local function createCircle()
			removeCircle()
			CircleObject = Drawing.new('Circle')
			updateCircle()
			CircleObject.Position = getMouseLocation()
			CircleObject.Visible = SilentAimbot.Enabled
			CircleObject.Parent = TidalWave.Gui
		end
		
		local rayParams = RaycastParams.new()
		rayParams.RespectCanCollide = true
		
		local packet
		
		SilentAimbot = Combat:CreateModule({
			Name = 'SilentAimbot',
			Tooltip = 'Silently Adjusts your aim towards the closest player',
			Enabled = function()
				if not require then
					NotifyPoopSploit('require')
					return
				end
		
				packet = packet or require(ReplicatedStorage.Common.Packets.WeaponPackets)
		
				local oldSend = packet.useWeapon.send
				packet.useWeapon.send = function(tbl)
					local entity = EntityLib:GetClosestEntityWithinMouse({
						Part = Part.Value,
						Range = Range.Value,
						WallCheck = WallCheck.Enabled,
						Origin = tbl.origin,
						Players = true,
						NPCs = true
					})
		
					if entity then
						local ignoreList = {EntityLib.Character}
						for _, entity in EntityLib.List do
							if not EntityLib:CanAttack(entity) then
								table.insert(ignoreList, entity.Character)
							end
						end
		
						rayParams.FilterDescendantsInstances = ignoreList
		
						local ray = workspace:Raycast(tbl.origin, (entity.Head.Position - tbl.origin) * 1000, rayParams)
						tbl.direction = vector.normalize(entity.Head.Position - tbl.origin)
						tbl.position = ray and ray.Position or entity.Head.Position
						tbl.hitPart = safeRef(entity.Character, {'Hitbox', 'Hitbox_Head'}) or entity.Head
						tbl.hitResult = entity.Character
					end
		
					return oldSend(tbl)
				end
		
				SilentAimbot:Clean(RunService.PreRender:Connect(function()
					if CircleObject then
						CircleObject.Position = getMouseLocation()
					end
				end))
		
				if Circle.Enabled and not CircleObject then
					createCircle()
				end
		
				SilentAimbot:Clean(function()
					removeCircle()
					if oldSend then
						packet.useWeapon.send = oldSend
						oldSend = nil
					end
				end)
			end
		})
		
		WallCheck = SilentAimbot:CreateToggle({
			Name = 'WallCheck',
			Tooltip = 'Ignores players behind walls',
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
			Function = function(enabled)
				if enabled and SilentAimbot.Enabled then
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