local pathFinding = {}
local jps_depth = 400
local mapRes_config = nil
local sqrt2 = math.sqrt(2)
local isBlock
function pathFinding.Init()

end
function pathFinding.JPSGetPath(from, to)
    isBlock = main_scene.IsBlockPos
    -- main_scene = require('lua_scene.main_scene')
    -- if 1 then
    --     local time = os.clock()
    --     for i = 1, 1000000 do
    --         utools.IsBlocks(from.x,from.y,1)
    --     end
    --     err(os.clock() - time)
    --     local time1 = os.clock()
    --     for i = 1, 1000000 do
    --         main_scene.IsBlockPos(from.x,from.y)
    --     end
    --     err(os.clock() - time1)
    --     return
    -- end
    local open_list = {}
    local close_list = {}
    mapRes_config = mapRes_cfg[map_cfg[player_info.sceneId].realMapId]
    open_list[from.x .. "," .. from.y] = {
        x = from.x,
        y = from.y,
        v = 1,
        g = 0,
        h = pathFinding.JPSGetDistance(math.abs(from.x - to.x), math.abs(from.y - to.y))
    }
    local open_list_count = 1
    local current_point = nil
    local temp_point = nil
    local time = 0
    local jumpcount = 0
    -- local count = 0
    while open_list_count > 0 do
        temp_point = nil
        for k, v in pairs(open_list) do
            if v.x == to.x and v.y == to.y then
                return pathFinding.GetJPSTracePath(v)
            end
            if not temp_point or temp_point.h + temp_point.g > v.h + v.g then
                temp_point = v
            end
        end
        -- count = count + 1
        -- if count > 100 then
        --     err("jumptime:" .. time)
        --     err("jumpcount:" .. jumpcount)
        --     return
        -- end
        open_list[temp_point.x .. "," .. temp_point.y] = nil
        open_list_count = open_list_count - 1
        close_list[temp_point.x .. "," .. temp_point.y] = temp_point
        local jps_neighbor = pathFinding.JPSGetNeighbor(temp_point)
        for k, v in pairs(jps_neighbor) do
            local tempJump = os.clock()
            local jump_point_x,jump_point_y = pathFinding.Jump(v.x,v.y, temp_point.x,temp_point.y , 0, to)
            time = time + os.clock() - tempJump
            jumpcount = jumpcount + 1
            if jump_point_x ~= nil then
                local jump_point = {
                    x = jump_point_x,
                    y = jump_point_y,
                    v = v.v,
                    g = v.g,
                    h = v.h
                }
                -- ToolsCS.Instantiate(Vector3(jump_point.x * 4 + 2,jump_point.y * 3 + 1.5,0))
                if not close_list[jump_point.x .. "," .. jump_point.y] then
                    -- ToolsCS.Instantiate(Vector3(jump_point.x * 4 + 2,jump_point.y * 3 + 1.5,0))
                    local ng = pathFinding.JPSGetDistance(math.abs(jump_point.x - temp_point.x),
                        math.abs(jump_point.y - temp_point.y)) + temp_point.g
                    if not open_list[jump_point.x .. "," .. jump_point.y] or
                        open_list[jump_point.x .. "," .. jump_point.y].g > ng then
                        jump_point.g = ng
                        if not open_list[jump_point.x .. "," .. jump_point.y] or
                            not open_list[jump_point.x .. "," .. jump_point.y].h then
                            jump_point.h = pathFinding.JPSGetDistance(math.abs(jump_point.x - to.x),
                                math.abs(jump_point.y - to.y))
                        else
                            jump_point.h = open_list[jump_point.x .. "," .. jump_point.y].h
                        end
                        jump_point.p = temp_point
                        if not open_list[jump_point.x .. "," .. jump_point.y] then
                            open_list_count = open_list_count + 1
                        end
                        open_list[jump_point.x .. "," .. jump_point.y] = jump_point
                    end
                end
            end
        end
    end
end

function pathFinding.GetJPSTracePath(node)
    local path = {}
    table.insert(path, {
        x = node.x,
        y = node.y
    })
    while node.p do
        table.insert(path, {
            x = node.p.x,
            y = node.p.y
        })
        node = node.p
    end
    return table.reverse(path)
end
-- function pathFinding.Identity(node)

-- end
function pathFinding.Jump(curr_x, curr_y, parent_x,parent_y, depth, target)

    if isBlock(curr_x, curr_y) then
        return nil
    end
    -- if depth > jps_depth then
    --     return curr_x,curr_y
    -- end

    if curr_x < mapRes_config.bXMin or curr_x > mapRes_config.bXMax or curr_y < mapRes_config.bYMin or curr_y >
        mapRes_config.bYMax then
        return nil
    end
    if curr_x == target.x and curr_y == target.y then
        return curr_x,curr_y
    end
    -- ToolsCS.Instantiate(Vector3(curr_x * 4 + 2,curr_y * 3 + 1.5,0))
    local offset_x = curr_x - parent_x
    local offset_y = curr_y - parent_y
    if offset_x ~= 0 and offset_y ~= 0 then
        if (not isBlock(curr_x - offset_x, curr_y + offset_y) and isBlock(curr_x - offset_x, curr_y)) or
            (not isBlock(curr_x + offset_x, curr_y - offset_y) and isBlock(curr_x, curr_y - offset_y)) then
            return curr_x,curr_y
        end
        if pathFinding.Jump(curr_x + offset_x, curr_y, curr_x,curr_y, depth + 1, target) ~= nil then
            return curr_x,curr_y
        end

        if pathFinding.Jump(curr_x, curr_y + offset_y, curr_x,curr_y, depth + 1, target) ~= nil then
            return curr_x,curr_y
        end

        -- if pathFinding.Jump({
        --     x = current.x + offset_x,
        --     y = current.y,
        --     v = current.v,
        --     g = current.g,
        --     h = current.h
        -- }, current, depth + 1, target) ~= nil or
        --     pathFinding.Jump({
        --         x = current.x,
        --         y = current.y + offset_y,
        --         v = current.v,
        --         g = current.g,
        --         h = current.h
        --     }, current, depth + 1, target) ~= nil then
        --     return current
        -- end
    else
        if offset_x ~= 0 then
            if (not isBlock(curr_x + offset_x, curr_y + 1) and isBlock(curr_x, curr_y + 1)) or
                (not isBlock(curr_x + offset_x, curr_y - 1) and isBlock(curr_x, curr_y - 1)) then
                    return curr_x,curr_y
            end
        else
            if (not isBlock(curr_x + 1, curr_y + offset_y) and isBlock(curr_x + 1, curr_y)) or
                (not isBlock(curr_x - 1, curr_y + offset_y) and isBlock(curr_x - 1, curr_y)) then
                return curr_x,curr_y
            end
        end
    end
    if not isBlock(curr_x + offset_x, curr_y) or not isBlock(curr_x, curr_y + offset_y) then
        return pathFinding.Jump(curr_x + offset_x, curr_y + offset_y, curr_x,curr_y, depth + 1, target)
    end
    return nil
end

function pathFinding.JPSGetNeighbor(node)
    if not node.p then
        return pathFinding.GetNeighbor(node.x, node.y)
    else
        local offset_x = (node.x - node.p.x) / math.max(math.abs(node.x - node.p.x), 1)
        local offset_y = (node.y - node.p.y) / math.max(math.abs(node.y - node.p.y), 1)

        local forward = main_scene.IsBlockPos(node.x, node.y + offset_y)
        local right = main_scene.IsBlockPos(node.x + offset_x, node.y)
        local back = main_scene.IsBlockPos(node.x, node.y - offset_y)
        local left = main_scene.IsBlockPos(node.x - offset_x, node.y)
        local neighbors = {}
        if offset_x ~= 0 and offset_y ~= 0 then
            if not right then
                table.insert(neighbors, {
                    x = node.x + offset_x,
                    y = node.y
                })
            end

            if not forward then
                table.insert(neighbors, {
                    x = node.x,
                    y = node.y + offset_y
                })
            end

            if not forward or not right and not main_scene.IsBlockPos(node.x + offset_x, node.y + offset_y) then
                table.insert(neighbors, {
                    x = node.x + offset_x,
                    y = node.y + offset_y
                })
            end

            if left and not forward and not main_scene.IsBlockPos(node.x - offset_x, node.y + offset_y) then
                table.insert(neighbors, {
                    x = node.x - offset_x,
                    y = node.y + offset_y
                })
            end

            if back and not right and not main_scene.IsBlockPos(node.x + offset_x, node.y - offset_y) then
                table.insert(neighbors, {
                    x = node.x + offset_x,
                    y = node.y - offset_y
                })
            end
        else
            if offset_x == 0 then
                if not main_scene.IsBlockPos(node.x, node.y + offset_y) then
                    table.insert(neighbors, {
                        x = node.x,
                        y = node.y + offset_y
                    })
                    if main_scene.IsBlockPos(node.x + 1, node.y) and
                        not main_scene.IsBlockPos(node.x + 1, node.y + offset_y) then
                        table.insert(neighbors, {
                            x = node.x + 1,
                            y = node.y + offset_y
                        })
                    end
                    if main_scene.IsBlockPos(node.x - 1, node.y) and
                        not main_scene.IsBlockPos(node.x - 1, node.y + offset_y) then
                        table.insert(neighbors, {
                            x = node.x - 1,
                            y = node.y + offset_y
                        })
                    end
                end
            else
                if not main_scene.IsBlockPos(node.x + offset_x, node.y) then
                    table.insert(neighbors, {
                        x = node.x + offset_x,
                        y = node.y
                    })
                    if main_scene.IsBlockPos(node.x, node.y + 1) and
                        not main_scene.IsBlockPos(node.x + offset_x, node.y + 1) then
                        table.insert(neighbors, {
                            x = node.x + offset_x,
                            y = node.y + 1
                        })
                    end
                    if main_scene.IsBlockPos(node.x, node.y - 1) and
                        not main_scene.IsBlockPos(node.x + offset_x, node.y - 1) then
                        table.insert(neighbors, {
                            x = node.x + offset_x,
                            y = node.y - 1
                        })
                    end
                end
            end
        end
        -- for k, v in pairs(neighbors) do
        --     err("neigh================:" .. v.x .. "," .. v.y)
        -- end
        return neighbors
    end
end

local fullsearch_time_count = 0
local fullsearch_time_count_limit =50


function pathFinding.AStarGetPath(from, to, search_time)
    local open_list = {}
    local close_list = {}
    open_list[from.x .. "," .. from.y] = {
        x = from.x,
        y = from.y,
        v = 1,
        g = 0,
        h = pathFinding.GetDistance(from, to)
    }
    local open_list_count = 1
    local neighbors = {}
    local temp_pos = nil
    local temp_k
    local current_search_time = 0
    while open_list_count > 0 do
        temp_k = 0
        current_search_time = current_search_time + 1
        if current_search_time > search_time then
            local res_temp = temp_pos
            for k, v in pairs(close_list) do
                if v.h < res_temp.h then
                    res_temp = v
                end
            end
            --满次计数器，达到上线，停止寻找，防止溢出
            fullsearch_time_count = fullsearch_time_count + 1
            if fullsearch_time_count >= fullsearch_time_count_limit then
                fullsearch_time_count = 0
                return nil
            end
            return pathFinding.GetTracePath(res_temp)
        end
        temp_pos = nil
        for k, v in pairs(open_list) do
            if temp_pos == nil or v.g + v.h <= temp_pos.g + temp_pos.h then
                temp_pos = v
                temp_k = temp_k + 1
            end
        end
        if temp_pos.x == to.x and temp_pos.y == to.y then
            local path = pathFinding.GetTracePath(temp_pos)

            fullsearch_time_count = 0
            return path
        end
        open_list_count = open_list_count - 1
        close_list[temp_pos.x .. "," .. temp_pos.y], open_list[temp_pos.x .. "," .. temp_pos.y] =
        open_list[temp_pos.x .. "," .. temp_pos.y], close_list[temp_pos.x .. "," .. temp_pos.y]
        neighbors = pathFinding.GetNeighbor(temp_pos.x, temp_pos.y)
        for i, v in ipairs(neighbors) do
            -- if v.x == to.x and v.y == to.y then
            --     local path = pathFinding.GetTracePath(temp_pos)
            --     table.insert(path, 1, {
            --         x = v.x,
            --         y = v.y
            --     })
            --     return path
            -- end
            if not close_list[v.x .. "," .. v.y] and not open_list[v.x .. "," .. v.y] then
                open_list[v.x .. "," .. v.y] = {
                    x = v.x,
                    y = v.y,
                    g = temp_pos.g + 1,
                    h = pathFinding.GetDistance(v, to),
                    p = temp_pos,
                    v = 1
                }
                open_list_count = open_list_count + 1
            end
        end
    end
 
    fullsearch_time_count = 0
    return pathFinding.GetTracePath(temp_pos)
end

function pathFinding.GetTracePath(parent)
    local path = {}
    while parent.p ~= nil do
        table.insert(path, {
            x = parent.x,
            y = parent.y
        })
        parent = parent.p
    end
    -- for k, v in pairs(path) do
    --     err(v.x .. "," .. v.y)
    -- end

    return table.reverse(path)
end

function pathFinding.JPSGetDistance(dx, dy)
    return dx < dy and (sqrt2 - 1) * dx + dy or (sqrt2 - 1) * dy + dx
end

function pathFinding.GetDistance(pos1, pos2)
    return pathFinding.JPSGetDistance(math.abs(pos1.x - pos2.x), math.abs(pos1.y - pos2.y))
    -- return math.abs(pos1.x - pos2.x) + math.abs(pos1.y - pos2.y)
end

function pathFinding.GetNeighbor(x, y)
    local neighbors = {}
    for i = -1, 1 do
        for j = -1, 1 do
            if i == 0 and j == 0 then
            else
                local offsetX,offsetY = x + i,y + j
                local val = main_scene.IsBlockPos(offsetX, offsetY)
                if not val and not main_scene.InJumpPoint(offsetX, offsetY) then
                    table.insert(neighbors, {
                        x = offsetX,
                        y = offsetY
                    })
                end
            end
        end
    end
    return neighbors
end

return pathFinding
