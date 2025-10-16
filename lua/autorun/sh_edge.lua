WhiteKnuckle = WhiteKnuckle or {}
WhiteKnuckle.MapLedges = nil
WhiteKnuckle.MapName = nil

local BSP_LUMP_VERTICES = 3
local BSP_LUMP_EDGES = 12
local BSP_LUMP_ENTITIES = 0

hook.Add("InitPostEntity", "WhiteKnuckleInitEdges", function()
	timer.Simple(0, function()
		WhiteKnuckle:InitEdges()
	end)
end)

function WhiteKnuckle:InitEdges()
    WhiteKnuckle.MapName = game.GetMap()
    WhiteKnuckle.MapLedges = nil
    WhiteKnuckle:CacheMapLedges()
end

local function IsValidLedge(ledge)
	// If the ledge is vertical (goes only up), it is not a ledge
	if not ledge or not ledge.start or not ledge.finish then return false end

	local delta = ledge.finish - ledge.start
	if math.abs(delta.z) > 250 then
		return false
	end

	// Requirement #1: Check for spaces ABOVE and BELOW the ledge
	local center = ledge.center
	local up_trace = util.TraceHull({
		start = center + Vector(0, 0, 1),
		endpos = center + Vector(0, 0, 2),
		mins = Vector(-2, -2, 0),
		maxs = Vector(2, 2, 0),
	})

	// If there's something above, not a ledge
	if not up_trace or up_trace.Hit then
		return false
	end

	local down_trace = util.TraceHull({
		start = center + Vector(0, 0, -1),
		endpos = center + Vector(0, 0, -2),
		mins = Vector(-2, -2, 0),
		maxs = Vector(2, 2, 0),
	})

	// SOMEHOW both up and down?? BAD, for disabling randomly flying ledges
	if not up_trace.Hit and not down_trace.Hit then
		return false
	end

	// If hit both up and down, it is not a ledge
	if up_trace.Hit and down_trace.Hit then
		return false
	end

	local ledge_dir = delta:GetNormalized()
	local ledge_perp = Vector(-ledge_dir.y, ledge_dir.x, 0) -- Perpendicular vector in the horizontal plane

	// Requirement #2: Check for spaces on the sides of the ledge
	local sides = {
		ledge_perp * 3,
		-ledge_perp * 3,
		ledge_dir * 3,
		-ledge_dir * 3,
	}

	local sides_hit = 0

	for _, side in ipairs(sides) do
		local side_trace = util.TraceHull({
			start = center + side,
			endpos = center + side,
			mins = Vector(-1, -1, 0),
			maxs = Vector(1, 1, 0),
		})
		
		if side_trace.Hit then
			sides_hit = sides_hit + 1
		end
	end

	if sides_hit ~= 3 then
		return false
	end

	return true
end

-- local function AddLedgeToGrid(ledge)
-- 	-- Determine which grid cells this ledge belongs to in 3D space
-- 	local min_x, min_y, min_z = GetCellCoords(Vector(math.min(ledge.start.x, ledge.finish.x), math.min(ledge.start.y, ledge.finish.y), math.min(ledge.start.z, ledge.finish.z)))
-- 	local max_x, max_y, max_z = GetCellCoords(Vector(math.max(ledge.start.x, ledge.finish.x), math.max(ledge.start.y, ledge.finish.y), math.max(ledge.start.z, ledge.finish.z)))

-- 	-- Add the validated ledge to all 3D cells it touches
-- 	for cx = min_x, max_x do
-- 		WhiteKnuckle.MapLedgeGrid[cx] = WhiteKnuckle.MapLedgeGrid[cx] or {}
-- 		for cy = min_y, max_y do
-- 			WhiteKnuckle.MapLedgeGrid[cx][cy] = WhiteKnuckle.MapLedgeGrid[cx][cy] or {}
-- 			for cz = min_z, max_z do
-- 				WhiteKnuckle.MapLedgeGrid[cx][cy][cz] = WhiteKnuckle.MapLedgeGrid[cx][cy][cz] or {}
-- 				table.insert(WhiteKnuckle.MapLedgeGrid[cx][cy][cz], ledge)
-- 			end
-- 		end
-- 	end
-- end

function WhiteKnuckle:CacheMapLedges()
    if SERVER then
        print("WhiteKnuckle: Caching map ledges...")
    end
    local time = SysTime()

    if not WhiteKnuckle.OpenBSP then
        print("WhiteKnuckle: OpenBSP library not found. Cannot cache map edges.")
        return
    end

    local bsp = WhiteKnuckle:OpenBSP()
    if not bsp then return end

    WhiteKnuckle.MapLedgeGrid = {}
    WhiteKnuckle.GRID_CELL_SIZE = 256

    local function GetCellCoords(pos)
        local x = math.floor(pos.x / WhiteKnuckle.GRID_CELL_SIZE)
        local y = math.floor(pos.y / WhiteKnuckle.GRID_CELL_SIZE)
        local z = math.floor(pos.z / WhiteKnuckle.GRID_CELL_SIZE)
        return x, y, z
    end

    local function AddLedgeToGrid(ledge)
        -- Determine which grid cells this ledge belongs to in 3D space
        local min_x, min_y, min_z = GetCellCoords(Vector(math.min(ledge.start.x, ledge.finish.x), math.min(ledge.start.y, ledge.finish.y), math.min(ledge.start.z, ledge.finish.z)))
        local max_x, max_y, max_z = GetCellCoords(Vector(math.max(ledge.start.x, ledge.finish.x), math.max(ledge.start.y, ledge.finish.y), math.max(ledge.start.z, ledge.finish.z)))

        -- Add the validated ledge to all 3D cells it touches
        for cx = min_x, max_x do
            WhiteKnuckle.MapLedgeGrid[cx] = WhiteKnuckle.MapLedgeGrid[cx] or {}
            for cy = min_y, max_y do
                WhiteKnuckle.MapLedgeGrid[cx][cy] = WhiteKnuckle.MapLedgeGrid[cx][cy] or {}
                for cz = min_z, max_z do
                    WhiteKnuckle.MapLedgeGrid[cx][cy][cz] = WhiteKnuckle.MapLedgeGrid[cx][cy][cz] or {}
                    table.insert(WhiteKnuckle.MapLedgeGrid[cx][cy][cz], ledge)
                end
            end
        end
    end

    -- Step 1: Process World Geometry Edges
    local vertices = bsp:ReadLump(BSP_LUMP_VERTICES)
    local edges = bsp:ReadLump(BSP_LUMP_EDGES)
    for i = 1, #edges do
        local edge_data = edges[i]
        if not edge_data then continue end

        local v1 = vertices[edge_data.v[1] + 1]
        local v2 = vertices[edge_data.v[2] + 1]

        if v1 and v2 then
            local ledge = {
                start = v1,
                finish = v2,
                normal = Vector(0, 0, 1),
                center = (v1 + v2) / 2
            }

            if IsValidLedge(ledge) then
                AddLedgeToGrid(ledge)
            end
        end
    end

    bsp:Close()
    local elapsed = SysTime() - time
    if SERVER then
        print("WhiteKnuckle: Built 3D spatial grid for map " .. game.GetMap() .. " in " .. string.format("%.2f", elapsed) .. " seconds.")
    end
end

-- function WhiteKnuckle:CacheMapLedges()
--     local time = SysTime()
--     if not WhiteKnuckle.OpenBSP then
--         print("WhiteKnuckle: OpenBSP library not found. Cannot cache map edges.")
--         return
--     end

--     local bsp = WhiteKnuckle:OpenBSP()
--     if not bsp then return end

--     local vertices = bsp:ReadLump(BSP_LUMP_VERTICES)
--     local edges = bsp:ReadLump(BSP_LUMP_EDGES)

--     -- This is the core of the optimization. We will divide the map into a 3D grid.
--     WhiteKnuckle.MapLedgeGrid = {}
--     WhiteKnuckle.GRID_CELL_SIZE = 128

--     local function GetCellCoords(pos)
--         local x = math.floor(pos.x / WhiteKnuckle.GRID_CELL_SIZE)
--         local y = math.floor(pos.y / WhiteKnuckle.GRID_CELL_SIZE)
--         local z = math.floor(pos.z / WhiteKnuckle.GRID_CELL_SIZE)
--         return x, y, z
--     end

--     -- Iterate through every single edge in the map file
--     for i = 1, #edges do
--         local edge_data = edges[i]
--         if not edge_data then continue end

--         local v1 = vertices[edge_data.v[1] + 1]
--         local v2 = vertices[edge_data.v[2] + 1]

--         if v1 and v2 then
--             local ledge = {
--                 start = v1,
--                 finish = v2,
--                 normal = Vector(0, 0, 1), -- Placeholder normal
--                 center = (v1 + v2) / 2
--             }

--             if not IsValidLedge(ledge) then
--                 continue -- Skip invalid ledges
--             end

--             -- Determine which grid cells this ledge belongs to in 3D space
--             local min_x, min_y, min_z = GetCellCoords(Vector(math.min(v1.x, v2.x), math.min(v1.y, v2.y), math.min(v1.z, v2.z)))
--             local max_x, max_y, max_z = GetCellCoords(Vector(math.max(v1.x, v2.x), math.max(v1.y, v2.y), math.max(v1.z, v2.z)))

--             -- Add the validated ledge to all 3D cells it touches
--             for cx = min_x, max_x do
--                 WhiteKnuckle.MapLedgeGrid[cx] = WhiteKnuckle.MapLedgeGrid[cx] or {}
--                 for cy = min_y, max_y do
--                     WhiteKnuckle.MapLedgeGrid[cx][cy] = WhiteKnuckle.MapLedgeGrid[cx][cy] or {}
--                     for cz = min_z, max_z do
--                         WhiteKnuckle.MapLedgeGrid[cx][cy][cz] = WhiteKnuckle.MapLedgeGrid[cx][cy][cz] or {}
--                         table.insert(WhiteKnuckle.MapLedgeGrid[cx][cy][cz], ledge)
--                     end
--                 end
--             end
--         end
--     end

--     local entities = bsp:ReadEntities()
--     if entities then
--         local ang_matrix = Angle()
--         for _, ent_string in ipairs(entities) do
--             local kv = util.KeyValuesToTable(ent_string)
--             if kv.classname == "prop_static" then
--                 local origin = Vector(kv.origin or "0 0 0")
--                 local angles = Angle(kv.angles or "0 0 0")
--                 local model = kv.model

--                 if not model then continue end
--                 local model_mins, model_maxs = util.GetModelBounds(model)
--                 if not model_mins then continue end

--                 ang_matrix:SetAngles(angles)
--                 local corners = {}
--                 for i = 0, 7 do
--                     local corner = Vector((i && 1) and model_maxs.x or model_mins.x, (i && 2) and model_maxs.y or model_mins.y, (i && 4) and model_maxs.z or model_mins.z)
--                     corners[i + 1] = ang_matrix:LocalToWorld(corner) + origin
--                 end

--                 -- Edges of a cube
--                 local edge_indices = { {1,2},{2,4},{4,3},{3,1}, {5,6},{6,8},{8,7},{7,5}, {1,5},{2,6},{3,7},{4,8} }

--                 for _, pair in ipairs(edge_indices) do
--                     local v1, v2 = corners[pair[1]], corners[pair[2]]
--                     if not v1 or not v2 then continue end
                    
--                     -- An edge is only a potential ledge if it's mostly horizontal
--                     if math.abs(v1.z - v2.z) > 5 then continue end

--                     -- Per user request, add all horizontal prop edges without validation.
--                     AddLedgeToGrid({
--                         start = v1,
--                         finish = v2,
--                         normal = Vector(0,0,1), -- Placeholder normal
--                         center = (v1 + v2) / 2
--                     })
--                 end
--             end
--         end
--     end

--     bsp:Close()
--     local elapsed = SysTime() - time
--     print("WhiteKnuckle: Built 3D spatial grid for map " .. game.GetMap() .. " in " .. string.format("%.2f", elapsed) .. " seconds.")
-- end

-- WhiteKnuckle:InitEdges()