local TidalWave = shared.TidalWave
local Libraries = TidalWave.Libraries
local Signal = Libraries.Signal
local EntityLib = Libraries.EntityLib

local Communication = {}

local function encode(Channel, Message)
    local ID = math.floor(os.clock() * 10000)
    return `rbxassetid://{ID}\255{Channel}\255{Message}`
end

local function decode(Message)
    local Data = Message:sub(14):split('\255')
    if #Data == 3 then
        return {
            ID = Data[1],
            Channel = Data[2],
            Message = Data[3]
        }
    end

    return nil
end

local replicateSignalSuccess = true

function Communication:Connect(channel: string)
    local Socket = {}
    Socket.Connections = {}
    Socket.Processed = {}
    Socket.OnMessage = Signal.new()
	Socket.Animation = Instance.new('Animation')

    function Socket:Send(message: string)
		local Animator = EntityLib.Alive and EntityLib.Animator or nil
		if not Animator then return end

		local animationId = encode(channel, message)
		if replicatesignal and replicateSignalSuccess then
			replicateSignalSuccess = pcall(replicatesignal, Animator.OnCombinedUpdate, animationId, true, 0, 0.0001, 0, 0, Enum.AnimationPriority.Core, true, 255)
			if not replicateSignalSuccess then
				self:Send(message)
			end
		else
			self.Animation.AnimationId = animationId

			local track = Animator:LoadAnimation(self.Animation)
			track:Play()
			track:Stop()
			track:Destroy()
			track = nil
		end
    end

    function Socket:Close()
        self.OnMessage:DisconnectAll()
        for _, connection in self.Connections do
            connection:Disconnect()
        end
        table.clear(self.Connections)
    end

    function Socket:Clean(connection: RBXScriptConnection)
        table.insert(self.Connections, connection)
    end

    local function entityAdded(entity)
        if entity.NPC then return end
        
        Socket:Clean(entity.Humanoid.AnimationPlayed:Connect(function(track)
            if not track.Animation then
                task.wait(1 / 60)
            end

            if track.Animation then
                local data = decode(track.Animation.AnimationId)
                if data and not Socket.Processed[data.ID] then
                    Socket.Processed[data.ID] = true
                    Socket.OnMessage:Fire(entity.Player, data.Message)
                end
            end
        end))
    end

    Socket:Clean(EntityLib.Events.EntityAdded:Connect(entityAdded))
    for _, entity in EntityLib.List do
        entityAdded(entity)
    end

    return Socket
end

return Communication