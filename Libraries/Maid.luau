local TidalWave = shared.TidalWave
local Libraries = TidalWave.Libraries
local table = Libraries.table

local Maid = {}

local metatable = {
	__index = function(self, i)
		if i == 'Connected' then
			return self._connected()
		end
		return nil
	end
}

local types = {
	Instance = function(self, obj: Instance)
		local connection

		local disconnect = function()
			if connection then
				connection:Disconnect()
				connection = nil
			end
			obj:Destroy()
			table.removeValue(self.Connections, obj)
		end
		
		local connected = function()
			return obj.Parent ~= nil
		end

		connection = obj.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				disconnect()
			end
		end)

		return disconnect, connected
	end,
	['function'] = function(self, fn: (...any) -> (), args: {any})
		local disconnect = function()
			table.removeValue(self.Connections, fn)
			fn(table.unpack(args, 1, args.n))
		end

		local connected = function()
			return true
		end

		return disconnect, connected
	end,
	RBXScriptConnection = function(self, connection: RBXScriptConnection)
		local disconnect = function()
			connection:Disconnect()
			table.removeValue(self.Connections, connection)
		end

		local connected = function()
			return connection.Connected
		end

		return disconnect, connected
	end,
	thread = function(self, thread: thread)
		local connected = function()
			return thread and coroutine.status(thread) ~= 'dead'
		end

		local disconnect = function()
			table.removeValue(self.Connections, thread)
			if connected() then
				task.cancel(thread)
			end
		end

		return disconnect, connected
	end,
	table = function(self, item)
		if not item._fn then return end

		local disconnect = function()
			item:Disconnect()
			table.removeValue(self.Connections, item)
		end

		local connected = function()
			return item and item._connected
		end
		
		return disconnect, connected
	end
}

function Maid:Add(tbl)
	tbl.Connections = {}

	function tbl:Clean(item, ...)
		local itemType = typeof(item)
		local handler = types[itemType]
		assert(handler ~= nil, `Invalid type '{itemType}' for :Clean()`)
		local disconnect, connected = handler(self, item, table.pack(...))
		assert(disconnect and connected, `Invalid type '{itemType}' for :Clean()`)

		local connection = setmetatable({}, metatable)
		connection.Disconnect = disconnect
		connection.Destroy = disconnect
		connection.Remove = disconnect
		connection.Type = itemType
		connection._connected = connected

		table.insert(self.Connections, connection)

		return connection
	end

	function tbl:CleanUp()
		for i = #self.Connections, 1, -1 do
			local connection = self.Connections[i]
			if not connection.Connected then
				table.remove(self.Connections, i)
			end
		end
	end

	function tbl:DisconnectAll()
		for i = #self.Connections, 1, -1 do
			local connection = self.Connections[i]
			connection:Disconnect()
		end
	end
end

function Maid:AddInstance(tbl)
	tbl.Instances = {}
	tbl.InstanceConnections = {}

	function tbl:GetInstance(name)
		return self.Instances[name]
	end

	function tbl:RemoveInstance(name)
		if const connection = self.InstanceConnections[name] then
			connection:Disconnect()
			self.InstanceConnections[name] = nil
		end
		if const object = self.Instances[name] then
			object:Destroy()
			self.Instances[name] = nil
		end
	end

	function tbl:CreateInstance(Class, name, properties)
		self:RemoveInstance(name)
		
		local object = Instance.new(Class)
		if properties then
			local parent = properties.Parent
			properties.Parent = nil
			for Property, Value in properties do
				object[Property] = Value
			end
			object.Parent = parent
		end

		self.Instances[name] = object
		self.InstanceConnections[name] = object.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				self:RemoveInstance(name)
			end
		end)

		return object
	end

	function tbl:ClearInstances()
		for name in self.Instances do
			self:RemoveInstance(name)
		end
	end
end

return Maid