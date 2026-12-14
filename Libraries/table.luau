local table = table.clone(table)
function table.len(tbl)
	local len = 0
	for _ in tbl do
		len += 1
	end
	return len
end
function table.removeValue(tbl, value)
	if const index = table.find(tbl, value) then
		return table.remove(tbl, index)
	end
	return nil
end

return table