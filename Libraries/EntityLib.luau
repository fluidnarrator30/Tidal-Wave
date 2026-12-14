local cloneref = cloneref or function(obj)
	return obj
end

local function getService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = getService('Players')
local InputService: UserInputService = getService('UserInputService')

local TidalWave = shared.TidalWave
local Libraries = TidalWave.Libraries
local Signal = Libraries.Signal
local Util = Libraries.Util
local loopClean = Libraries.LoopClean
local Whitelist = {Get = function() return nil, true end}

local waitForChildOfClass = Util.WaitForChildOfClass
local getMouseLocation = Util.GetMouseLocation

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local EntityLib = {
    Alive = false,
    Running = false,
    List = {},
    Connections = {},
    LocalConnections = {},
    PlayerConnections = {},
    CharacterThreads = {},
    Events = setmetatable({}, {
        __index = function(self, i)
            self[i] = Signal.new()
            return self[i]
        end
    })
}

function EntityLib:WaitForRootPart(object: Humanoid, timeOut: number?): BasePart?
    if object.RootPart then
        return object.RootPart
    end

    timeOut = os.clock() + (timeOut or math.huge)
    repeat
        task.wait()
    until object.RootPart or os.clock() >= timeOut

    return object.RootPart
end

function EntityLib:IsTeammate(entity)
    if entity.NPC then return false end
    if not select(2, Whitelist:Get(entity.Player)) then return true end
    if TidalWave:IsFriend(entity.Player) then return true end
    if not localPlayer.Team then return false end
    if not entity.Player.Team then return false end

    return entity.Player.Team == localPlayer.Team
end

function EntityLib:FindEntity(character)
    for i, entity in self.List do
        if entity.Character == character or entity.Player == character then
            return entity, i
        end
    end

    return nil
end

function EntityLib:FindNPC(character)
    for i, entity in self.List do
        if entity.Player then continue end
        if entity.Character == character then
            return entity, i
        end
    end

    return nil
end

function EntityLib:FindPlayer(character)
    for i, entity in self.List do
        if entity.NPC then continue end
        if entity.Character == character or entity.Player == character then
            return entity, i
        end
    end

    return nil
end

function EntityLib:GetTeamUpdateConnections(entity)
    return {}
end

function EntityLib:GetEntityProperties(entity)
    return {
        Health = entity.Humanoid.Health or 0,
        MaxHealth = entity.Humanoid.MaxHealth or 0
    }
end

function EntityLib:GetUpdateConnections(entity)
    return {
        entity.Humanoid:GetPropertyChangedSignal('Health'),
        entity.Humanoid:GetPropertyChangedSignal('MaxHealth')
    }
end

function EntityLib:GetEntityComponents()
    return {}
end

function EntityLib:CanAttack(entity)
    return entity.Health > 0 and entity.Character.FindFirstChildOfClass(entity.Character, 'ForceField') == nil
end

function EntityLib:GetEntityColor(entity)
	return TidalWave:GetFriendColor(entity.Player) or (entity.Player and entity.Player.TeamColor.Color) or nil
end

local raycastParams = RaycastParams.new()
raycastParams.RespectCanCollide = true

function EntityLib:WallCheck(origin, target, extraIgnoreList)
    local ignoreList = {self.Character}
    for _, entity in self.List do
        table.insert(ignoreList, entity.Character)
    end

    if typeof(extraIgnoreList) == 'Instance' then
        table.insert(ignoreList, extraIgnoreList)
    elseif typeof(extraIgnoreList) == 'table' then
		table.insert(ignoreList, extraIgnoreList)
    end

    raycastParams.FilterDescendantsInstances = ignoreList

	return workspace.Raycast(workspace, origin, (target - origin), raycastParams)
end

local function addEntityTable(entity, part, range, mouseLocation, tbl)
    local screenPoint, visible = camera.WorldToViewportPoint(camera, part.Position)
    if visible then
        local magnitude = (mouseLocation - Vector2.new(screenPoint.X, screenPoint.Y)).Magnitude
        if magnitude <= range then
            table.insert(tbl, {
                Entity = entity,
                Magnitude = magnitude,
                Part = part,
                Vector = screenPoint
            })
        end
    end
end

function EntityLib:GetClosestEntityWithinMouse(settings)
	if not self.Alive then return end

	local mouseLocation = settings.MouseOrigin or getMouseLocation()
	local withinMouse = {}
	local part = settings.Part or 'Root'
	local range = settings.Range or math.huge
	local origin = settings.Origin or camera.CFrame.Position

	for _, entity in self.List do
		if entity.Player and not settings.Players then continue end
		if entity.NPC and not settings.NPCs then continue end
		if entity.Teammate then continue end
		if not self:CanAttack(entity) then continue end

		if part == 'Closest' then
			local Limbs = {}
			for _, Limb in entity.Character:GetChildren() do
				if Limb:IsA('BasePart') then
					addEntityTable(entity, Limb, range, mouseLocation, Limbs)
				end
			end

			table.sort(Limbs, function(a, b)
				return a.Magnitude < b.Magnitude
			end)

			if Limbs[1] then
				table.insert(withinMouse, Limbs[1])
			end
		else
			addEntityTable(entity, entity[part], range, mouseLocation, withinMouse)
		end
	end

	table.sort(withinMouse, settings.Sort or function(a, b)
		return a.Magnitude < b.Magnitude
	end)

	for _, tbl in withinMouse do
		if settings.WallCheck and self:WallCheck(origin, tbl.Entity[part].Position, settings.IgnoreList) then continue end
		return tbl.Entity, tbl.Vector
	end
end

function EntityLib:GetClosestEntity(settings)
	if self.Alive then
		local origin = settings.Origin or self.Root.Position
        local closestEntities = {}
        local part = settings.Part or 'Root'
        local range = settings.Range or math.huge

		for _, entity in self.List do
			if entity.Player and not settings.Players then continue end
            if entity.NPC and not settings.NPCs then continue end
            if entity.Teammate then continue end
            if not self:CanAttack(entity) then continue end

            local magnitude = vector.magnitude(entity[part].Position - origin)
			if magnitude <= range then
                table.insert(closestEntities, {
                    Entity = entity,
                    Magnitude = magnitude
                })
			end
		end

		table.sort(closestEntities, settings.Sort or function(a, b)
			return a.Magnitude < b.Magnitude
		end)

		for _, tbl in closestEntities do
			if settings.WallCheck and self:WallCheck(origin, tbl.Entity[part].Position, settings.IgnoreList) then continue end
			return tbl.Entity
		end
	end

    return nil
end

function EntityLib:GetClosestEntities(settings)
	local entities = {}
	if self.Alive then
		local closestEntities = {}
        local origin = settings.Origin or self.Root.Position
        local part = settings.Part or 'Root'
        local range = settings.Range or math.huge
        local limit = settings.Limit or math.huge

		for _, entity in self.List do
			if entity.Player and not settings.Players then continue end
            if entity.NPC and not settings.NPCs then continue end
            if entity.Teammate then continue end
            if not self:CanAttack(entity) then continue end

			local magnitude = vector.magnitude(entity[part].Position - origin)
			if magnitude <= range then
                table.insert(closestEntities, {
                    Entity = entity,
                    Magnitude = magnitude
                })
			end
		end

		table.sort(closestEntities, settings.Sort or function(a, b)
            return a.Magnitude < b.Magnitude
        end)

        local returned = 0

		for _, tbl in closestEntities do
			if settings.WallCheck and self:WallCheck(origin, tbl.Entity[part].Position, settings.ignoreList) then continue end
            table.insert(entities, tbl.Entity)
            returned += 1
			if returned >= limit then break end
		end
	end

	return entities
end

local addBlacklist = {
    NPC = true,
    Player = true,
    Connections = true,
}

function EntityLib:AddEntity(character: Model, player: Player?)
    if not character then return end
    self.CharacterThreads[character] = task.spawn(function()
        local humanoid: Humanoid? = waitForChildOfClass(character, 'Humanoid', 10)
        local animator: Animator? = humanoid and waitForChildOfClass(humanoid, 'Animator', 1)
        local root: BasePart? = humanoid and self:WaitForRootPart(humanoid, workspace.StreamingEnabled and math.huge or 10)
        local head: BasePart? = character:WaitForChild('Head', 10) or root

        if root and humanoid then
            local entity = {
                Player = player,
                NPC = player == nil,
                Character = character,
                Humanoid = humanoid,
                Animator = animator,
                Root = root,
                Head = head,
                HipHeight = humanoid.HipHeight + (root.Size.Y / 2) + (humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or 0),
                RigType = humanoid.RigType,
                Connections = {}
            }

            if humanoid.RigType == Enum.HumanoidRigType.R15 then
                entity.UpperTorso = character:WaitForChild('UpperTorso', 5)
                entity.LowerTorso = character:WaitForChild('LowerTorso', 5)
                entity.Torso = entity.UpperTorso or entity.LowerTorso
            else
                entity.Torso = character:WaitForChild('Torso', 5)
            end

            local components = self:GetEntityComponents(entity)
            if components then
                for i, v in components do
                    entity[i] = v
                end
                
                for i, v in self:GetEntityProperties(entity) do
                    entity[i] = v
                end
                
                local connectionsTable = player == localPlayer and self.LocalConnections or entity.Connections
                
                for _, connection in self:GetUpdateConnections(entity) do
                    table.insert(connectionsTable, connection:Connect(function()
                        for property, value in self:GetEntityProperties(entity) do
                            entity[property] = value
                            if player == localPlayer then
                                self[property] = value
                                self.Events.LocalUpdated:Fire(entity)
                            else
                                self.Events.EntityUpdated:Fire(entity)
                            end
                        end
                    end))
                end

                for _, connection in self:GetTeamUpdateConnections(entity) do
                    table.insert(connectionsTable, connection:Connect(function()
                        if player == localPlayer then
                            self:Refresh()
                        else
                            self:RefreshEntity(entity.Character, player)
                        end
                    end))
                end

                if player == localPlayer then
                    for i, v in entity do
                        if addBlacklist[i] then continue end
                        self[i] = v
                    end
                    self.Alive = true
                    self.Events.LocalAdded:Fire(entity)
                else
                    entity.Teammate = self:IsTeammate(entity)
                    table.insert(self.List, entity)
                    self.Events.EntityAdded:Fire(entity)
                end
            end

			if not entity.Animator then
				entity.Animator = waitForChildOfClass(humanoid, 'Animator', 9)
				if player == localPlayer then
					self.Animator = entity.Animator
				end
			end
        end

        self.CharacterThreads[character] = nil
    end)
end

local itemWhitelist = {
	Alive = true,
	Events = true,
	CharacterThreads = true,
	Running = true,
	List = true,
	Connections = true,
	PlayerConnections = true,
	LocalConnections = true
}

function EntityLib:RemoveEntity(character: Model, player: Player?)
    if not character then return end

    if player == localPlayer then
        if not self.Alive then return end

        for i, v in self do
            if typeof(v) ~= 'function' and not itemWhitelist[i] then
                self[i] = nil
            end
        end

        for _, connection in self.LocalConnections do
            connection:Disconnect()
        end
        table.clear(self.LocalConnections)

        self.Alive = false
        self.Events.LocalRemoved:Fire(self)
    else
        local thread = self.CharacterThreads[character]
        if thread then
            task.cancel(thread)
            self.CharacterThreads[character] = nil
        end

        local entity, index = self:FindEntity(character)
        if entity then
			for _, connection in entity.Connections do
				connection:Disconnect()
			end
			table.clear(entity.Connections)
            table.remove(self.List, index)

            self.Events.EntityRemoved:Fire(entity)
        end
    end
end

function EntityLib:RefreshEntity(character: Model, player: Player?)
    self:RemoveEntity(character, player)
    self:AddEntity(character, player)
end

function EntityLib:AddPlayer(player: Player)
    if player.Character then
        self:RemoveEntity(player.Character, player)
        self:AddEntity(player.Character, player)
    end

    self.PlayerConnections[player] = {
        player.CharacterAdded:Connect(function(Char)
            self:RefreshEntity(Char, player)
        end),
        player.CharacterRemoving:Connect(function(Char)
            self:RemoveEntity(Char, player)
        end),
        player:GetPropertyChangedSignal('Team'):Connect(function()
            if player == localPlayer then
                self:Refresh()
            else
                self:RefreshEntity(player.Character, player)
            end
        end)
    }
end

function EntityLib:RemovePlayer(player: Player)
    if const connectionsTable = self.PlayerConnections[player] then
        for _, v in connectionsTable do
            v:Disconnect()
        end
        table.clear(connectionsTable)
        self.PlayerConnections[player] = nil
    end
    self:RemoveEntity(player)
end

function EntityLib:Start()
    if self.Running then
        self:Stop()
    end

    table.insert(self.Connections, Players.PlayerAdded:Connect(function(player)
        self:AddPlayer(player)
    end))

    table.insert(self.Connections, Players.PlayerRemoving:Connect(function(player)
        self:RemovePlayer(player)
    end))

    table.insert(self.Connections, workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
        camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
    end))

    for _, player in Players:GetPlayers() do
        self:AddPlayer(player)
    end

    self.Running = true
end

function EntityLib:Stop()
    for _, connection in self.Connections do
        connection:Disconnect()
    end
    table.clear(self.Connections)

    for _, connectionsTable in self.PlayerConnections do
        for _, connection in connectionsTable do
            connection:Disconnect()
        end
        table.clear(connectionsTable)
    end
    table.clear(self.PlayerConnections)

    for _, player in Players:GetPlayers() do
        self:RemovePlayer(player)
    end
    for _, entity in self.List do
        self:RemoveEntity(entity)
    end

    self.Running = false
end

function EntityLib:Shutdown()
    if self.Running then
        self:Stop()
    end

    for _, event in self.Events do
        event:DisconnectAll()
    end
    table.clear(self.Events)

    self.Events = nil
    loopClean(self, true)
    EntityLib = nil
end

function EntityLib:Refresh()
	for i = #self.List, 1, -1 do
		local entity = self.List[i]
		self:RefreshEntity(entity.Character, entity.Player)
	end
end

function EntityLib:Restart()
    self:Stop()
    self:Start()
end

EntityLib:Start()

TidalWave:Clean(EntityLib.Shutdown, EntityLib)

return EntityLib