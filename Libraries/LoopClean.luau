local searchedTables = {}
local loopCleanTypes

local function loopClean(tbl, first)
	if not tbl then return end
	if first then
		table.clear(searchedTables)
	end

	if searchedTables[tbl] then return end
	searchedTables[tbl] = true

	setmetatable(tbl, nil)

	for _, item in tbl do
		if const fn = loopCleanTypes[typeof(item)] then
			fn(item)
		end
	end
	
	table.clear(tbl)
end

loopCleanTypes = {
	['table'] = function(tbl)
		if searchedTables[tbl] then return end
		searchedTables[tbl] = true

		setmetatable(tbl, nil)
		loopClean(tbl)
	end,
	['RBXScriptConnection'] = function(connection: RBXScriptConnection)
		if connection.Connected then
			connection:Disconnect()
		end
	end,
	['thread'] = function(thread: thread)
		if coroutine.status(thread) ~= 'dead' then
			task.cancel(thread)
		end
	end
}

return loopClean