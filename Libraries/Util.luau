local cloneref = cloneref or function(object)
	return object
end

local function getService(service)
    return cloneref(game:GetService(service))
end

local Players: Players = getService('Players')
local InputService: UserInputService = getService('UserInputService')
local GuiService: GuiService = getService('GuiService')

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
local rng = Random.new()

local TidalWave = shared.TidalWave

local function run(fn)
	return fn()
end

local functions = {}
functions.GetService = getService

run(function() -- random object functions
	local function findChildFromIndex(self: Instance, Index: number, Method: 'GetChildren' | 'GetDescendants', condition: (Instance) -> (boolean)): Instance?
		local amountFound = 0
		for _, obj in self[Method](self) do
			if condition(obj) then
				amountFound += 1
				if amountFound == Index then
					return obj
				end
			end
		end
		return nil
	end
	
	local function waitForChildFunction(self: Instance, timeOut: number?, getMethod: 'GetChildren' | 'GetDescendants', addedMethod: 'ChildAdded' | 'DescendantAdded', condition: (Instance) -> (boolean)): Instance?
		for _, obj in self[getMethod](self) do
			if condition(obj) then
				return obj
			end
		end
	
		local thread = coroutine.running()
		local delayThread
	
		local connection; connection = self[addedMethod]:Connect(function(obj)
			if condition(obj) then
				connection:Disconnect()
				if delayThread then
					task.cancel(delayThread)
					delayThread = nil
				end
				coroutine.resume(thread, obj)
			end
		end)
	
		if timeOut then
			delayThread = task.delay(timeOut, function()
				connection:Disconnect()
				delayThread = nil
				coroutine.resume(thread, nil)
			end)
		end
	
		return coroutine.yield()
	end
	
	functions.FindSpecificChild = function(self, name, index)
		return findChildFromIndex(self, index, 'GetChildren', function(obj)
			return obj.Name == name
		end)
	end
	
	functions.WaitForChildOfClass = function(self, class, timeOut)
		return waitForChildFunction(self, timeOut, 'GetChildren', 'ChildAdded', function(obj)
			return obj.ClassName == class
		end)
	end
	
	functions.WaitForChildWhichIsA = function(self, class, timeOut)
		return waitForChildFunction(self, timeOut, 'GetChildren', 'ChildAdded', function(obj)
			return obj:IsA(class)
		end)
	end
	
	functions.WaitForDescendant = function(self, name, timeOut)
		return waitForChildFunction(self, timeOut, 'GetDescendants', 'DescendantAdded', function(obj)
			return obj.Name == name 
		end)
	end
	
	functions.WaitForDescendantOfClass = function(self, class, timeOut)
		return waitForChildFunction(self, timeOut, 'GetDescendants', 'DescendantAdded', function(obj)
			return obj.ClassName == class
		end)
	end
	
	functions.WaitForDescendantWhichIsA = function(self, class, timeOut)
		return waitForChildFunction(self, timeOut, 'GetDescendants', 'DescendantAdded', function(obj)
			return obj:IsA(class)
		end)
	end
	
	functions.FindFirstChildOfClassAndName = function(self, class, name)
		return findChildFromIndex(self, 1, 'GetChildren', function(newObject)
			return newObject.ClassName == class and newObject.Name == name
		end)
	end
	
	functions.restorefunction = function(fn, old)
		if not fn then return end
		if restorefunction then
			pcall(restorefunction, fn)
		elseif old then
			hookfunction(fn, old)
		end
	end
end)

run(function() -- GetFullName
	local keywords = {
		['nil'] = true,
		['for'] = true,
		['do'] = true,
		['while'] = true,
		['true'] = true,
		['false'] = true,
		['repeat'] = true,
		['until'] = true,
		['and'] = true,
		['or'] = true,
		['not'] = true,
		['local'] = true,
		['function'] = true,
		['if'] = true,
		['then'] = true,
		['return'] = true,
		['end'] = true,
		['break'] = true,
		['continue'] = true,
		['else'] = true,
		['elseif'] = true,
		['in'] = true,
		['self'] = true
	}
	
	functions.GetFullName = function(self: Instance): string?
		if typeof(self) ~= 'Instance' then return end
		if self == game then return 'game' end
		if self.Parent == nil then
			return `(function(id)\n\tfor _, v in getnilinstances() do\n\tif v:GetDebugId() == id then\n\t\treturn v\n\tend\nend)({self:GetDebugId()})`
		end
		
		local parts = {}
		local characters = {}
		
		for _, player in Players:GetPlayers() do
			if player.Character then
				characters[player.Character] = player == localPlayer and {Name = 'LocalPlayer'} or player
			end
		end
	
		while self.Parent ~= game do
			local name
			if self == localPlayer then
				name = '.LocalPlayer'
			elseif self:IsA('Model') and characters[self] then
				table.insert(parts, {Name = '.Character'})
				table.insert(parts, {Name = `.{characters[self].Name}`})
				self = Players
				break
			else
				name = self.Name:match('^[%a_][%w_]*$') and not keywords[self.Name] and `.{self.Name}` or `['{self.Name}']`
			end
	
			table.insert(parts, {
				Name = name,
				DebugId = self.Parent[self.Name] ~= self and self:GetDebugId() or nil
			})
	
			self = self.Parent
		end
		
		local fullName = self == workspace and 'workspace' or `game:GetService('{self.ClassName}')`
	
		for i = #parts, 1, -1 do
			local Part = parts[i]
			if Part.DebugId then
				fullName = `(function(obj, id)\n\tfor _, v in obj:GetChildren() do\n\t\tif v:GetDebugId() == id then\n\t\t\treturn v\n\t\tend\n\tend\nend)({fullName}, '{Part.DebugId}' --[[{Part.Name:sub(2)}]])`
			else
				fullName ..= Part.Name
			end
		end
	
		return fullName
	end
end)

functions.SafeRef = function(self: Instance, path: {string}): Instance?
    if typeof(self) ~= 'Instance' then
		return nil
	end
    
    for _, str in path do
        local obj = self:FindFirstChild(str)
        if obj then
            self = obj
        else
            return nil
        end
    end

    return self
end

run(function() -- filtergc
	local function nameCheck(name, fn): string
		if not name then
			return true
		end

		return debug.info(fn, 'n') == name
	end

	local function ignoreExecutorCheck(ignoreExecutor, fn)
		return if ignoreExecutor then not isexecutorclosure(fn) else true
	end

	local function hashCheck(hash, fn)
		return getfunctionhash(fn) == hash
	end

	local function tableCheck(tbl, tbl2): boolean
		if #tbl == 0 then
			return true
		end

		for _, v in tbl2 do
			if not table.find(tbl, v) then
				return false
			end
		end
		return true
	end

	local function constantsCheck(constants: {any}, fn): boolean
		return tableCheck(constants, debug.getconstants(fn))
	end
	
	local function upvaluesCheck(upvalues: {any}, fn): boolean
		return tableCheck(upvalues, debug.getupvalues(fn))
	end
	
	local typeHandlers = {
		['function'] = function(filterOptions, returnOne)
			local found = {}
			local name = filterOptions.Name
			local ignoreExecutor = filterOptions.IgnoreExecutor
			local hash = filterOptions.Hash
			local constants = filterOptions.Constants or {}
			local upvalues = filterOptions.Upvalues or {}
	
			for _, fn in getgc() do
				if typeof(fn) ~= 'function' then continue end

				if ignoreExecutorCheck(ignoreExecutor, fn) and nameCheck(name, fn) and hashCheck(hash, fn) and constantsCheck(constants, fn) and upvaluesCheck(upvalues, fn) then
					if returnOne then
						return fn
					end

					table.insert(found, fn)
				end
			end

			if returnOne then
				return nil
			end

			return found
		end,
		['table'] = function(filterOptions, returnOne) -- too lazy to do this rn
			return {}
		end
	}
	
	functions.filtergc = filtergc or getgc and function(type, filterOptions, returnOne)
		typeHandlers[type](filterOptions, returnOne)
	end or nil
end)

functions.RollChance = function(chance: number): boolean
	return rng.NextInteger(rng, 1, 100) <= chance
end

run(function() -- GetMouseLocation
	local function getMouseLocation(options)
		options = options or {}
		
		local mouseLocation: Vector2
	
		if InputService.TouchEnabled or InputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
			mouseLocation = camera.ViewportSize / 2
		else
			mouseLocation = InputService.GetMouseLocation(InputService)
		end
	
		if options.ScreenPoint then
			mouseLocation -= Vector2.new(0, GuiService:GetGuiInset().Y)
		end
	
		return mouseLocation
	end
	
	functions.GetMouseLocation = getMouseLocation
end)

function functions.GetFullPlayerName(player)
	return if player.DisplayName == player.Name then player.Name else `{player.DisplayName} (@{player.Name})`
end

function functions.Run(fn)
	return fn()
end

function functions.RandomString(length)
	length = length or rng:NextInteger(5, 20)

	local str = ''
	for i = 1, length do
		local char = string.char(rng:NextInteger(65, 90))
		if rng:NextInteger(1, 2) == 2 then
			char = char:lower()
		end
	end

	return str
end

local function initCamera()
	if not (TidalWave and TidalWave.Clean) then return end
	TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
		camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
	end))
end

task.defer(initCamera)

return functions
