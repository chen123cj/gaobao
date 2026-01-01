local dynamic_map = {}

local define = define
local map_parent = nil
local cur_map = nil
local obj_names
local prefab_name = ""
local cur_scene_obj = {}

local ww = 35
local hh = 34

local pivot_x = 0
local pivot_y = 0

local check_x_pos = 0
local check_y_pos = 0

local tiles_parent = nil

local pos_offset_x = 10
local pos_offset_y = 10

local up_obj = {}
local up_wall_obj = {}
local loading_obj = {}
local next_setp = false
local switch_top = true
local cor

function dynamic_map.Init(map_id)
	local cfg_item = mapRes_cfg[map_cfg[map_id].realMapId]
	prefab_name = cfg_item.prefabName
	cur_map,obj_names = require(cfg_item.objScript)()
	pivot_x = cfg_item.pivotX
	pivot_y = cfg_item.pivotY
	map_parent = GameObject(tostring(map_id)).transform
	pos_offset_x = 5
	pos_offset_y = 5
	ww = 32
	hh = 25

	local grid = map_parent.gameObject:AddComponent(typeof(Grid))
	grid.cellSize = Vector3(4,3,0)
	local tParent = GameObject(prefab_name)
	tParent.transform:SetParent(map_parent)
	tiles_parent = tParent:AddComponent(typeof(Tilemap))
	tiles_parent.tileAnchor = Vector3(0.5,0.5,0)
	tParent:AddComponent(typeof(TilemapRenderer))
end

function dynamic_map.SwitchTop(val)
	-- if #loading_obj > 0 or next_setp then
	-- 	return false
	-- end
	if val ~= switch_top then
		switch_top = val
		local color = Color(1,1,1,val and 1 or 0)
		for k, v in pairs(up_obj) do
			-- if v.docolor then
			-- 	v.docolor:Kill()
			-- end
			v:DOColor(color,1)
		end
		for k, v in pairs(up_wall_obj) do
			if type(v) == "table" then
				for kk, vv in pairs(v) do
					-- err(tostring(vv.color.a == 1))
					vv:DOColor(color,1)
				end
			else
				local trs = v.transform
				local tb = {}
				for i = 0, trs.childCount - 1, 1 do
					local obj = trs:GetChild(i).gameObject
					if obj then
						local sp = obj:GetComponent(typeof(SpriteRenderer))
						if not ToolsCS.IsNull(sp) then
							if val and sp.color.a == 1 then
								sp.color = Color(1,1,1,0)
							end
							sp:DOColor(color,1)
							table.insert(tb, sp)
						end						
					end
				end
				up_wall_obj[k] = tb
			end
		end
		return true
	else
		return true
	end
end

function dynamic_map.NextSetp(x,y,force,add_temp, callback)
	local timett = os.clock()
	if check_x_pos == 0 then
		check_x_pos = x
		check_y_pos = y
		next_setp = true
	elseif math.abs(x - check_x_pos) >= pos_offset_x then
		next_setp = true
		check_x_pos = x
		check_y_pos = y
	end

	if check_y_pos == 0 then
		check_x_pos = x
		check_y_pos = y
		next_setp = true
	elseif math.abs(y - check_y_pos) >= pos_offset_y then
		next_setp = true
		check_x_pos = x
		check_y_pos = y
	end
	-- if force then
	-- 	next_setp = true
	-- end
	if next_setp then
		local perhaps_gen = {}
		local real_gen = {}
		for k,v in pairs(cur_map) do
			if math.abs(v.x - x) <= define.map_x + ww and math.abs(v.y - y) <= define.map_y + hh then
				v.id = k
				table.insert(perhaps_gen,v)
			end
		end

		for k,v in pairs(perhaps_gen) do
			local add_to = false
			local obj_key = ""
			if v.n then
				obj_key = v.n
			elseif v.p then
				obj_key = v.p
			elseif v.t then
				obj_key = v.t
			elseif v.s then
				obj_key = v.s
			end
			obj_key = obj_key .. "," .. v.x .. "," .. v.y
			if cur_scene_obj[obj_key] then
				add_to = true
			end

			if not add_to then
				table.insert(real_gen,v)
			end
		end
		for k,v in pairs(cur_scene_obj) do
			if math.abs(v.x - x) > define.map_x + ww or math.abs(v.y - y) > define.map_y + hh then
				if v.obj and not ToolsCS.IsNull(v.obj) then
					GameObject.Destroy(v.obj,0.3)
					cur_scene_obj[k] = nil
					up_obj[k] = nil
					up_wall_obj[k] = nil
					if v.abi then
						v.abi:Release()
					end
				end
			end
		end

		-- err("check time " .. os.clock() - timett)
		local temp_sprite = {}
		local count = 0
		--real_gen
		if cor then
			coroutine.stop(cor)
		end
		cor = coroutine.start(function()
			for k,v in pairs(real_gen) do
				local obj = nil
				local step = 0
				if not string.isnullorempty(v.p) then
					if add_temp then
						table.insert(loading_obj,v.id)
					end
					local key = obj_names[v.p] .. "," .. v.x .. "," .. v.y
					if not cur_scene_obj[key] then
						step = 1
						cur_scene_obj[key] = {}
						cur_scene_obj[key].x = v.x
						cur_scene_obj[key].y = v.y
						Asset.LoadPrefabAsync(obj_names[v.p] .. ".prefab",function(obj)
							if obj then
								if cur_scene_obj[key] then
									if obj.layer == 8 then
										cur_scene_obj[key].p = obj_names[v.p]
										local sp_com = obj:GetComponent(typeof(SpriteRenderer))
										if not ToolsCS.IsNull(sp_com) then
											up_obj[key] = sp_com
											up_obj[key].color = Color(1,1,1,switch_top and 1 or 0)
										else
											up_wall_obj[key] = obj
										end
									end
									obj.transform.position = Vector3(v.x * 4 + 2,v.y * 3 + 1.5,0)
									obj.transform:SetParent(map_parent)
									cur_scene_obj[key].obj = obj
									cur_scene_obj[key].n = obj_names[v.p]
								end
							end
							for k1, v1 in pairs(loading_obj) do
								if v1 == v.id then
									table.remove(loading_obj,k1)
								end
							end
						end)
					end
				elseif not string.isnullorempty(v.s) or not string.isnullorempty(v.t) then
					count = count + 1
					local tempname
					if v.t then
						tempname = v.t
						v.sx = 1
						v.sy = 1
						v.sz = 1
					else
						tempname = v.s
					end
					
					local key = obj_names[tempname] .. "," .. v.x .. "," .. v.y
					if not cur_scene_obj[key] then
						step = 1
						obj = GameObject("surface")
						cur_scene_obj[key] = {}
						cur_scene_obj[key].x = v.x
						cur_scene_obj[key].y = v.y
						utools.LoadUnloadSpriteAsync("icons.atlas/" .. obj_names[tempname] .. ".texture",function(sp,abi)
							if cur_scene_obj[key] then
								cur_scene_obj[key].abi = abi
								obj.name = obj_names[tempname]
								local spr = obj:AddComponent(typeof(SpriteRenderer))
								spr.sortingOrder = v.o
								spr.sprite = sp
								obj.transform.localScale = Vector3(v.sx and v.sx or 1,v.sy and v.sy or 1,v.sz and v.sz or 1)
								obj.transform:SetParent(map_parent)
								-- if player_info.sceneId == 1024 then
								-- 	obj.transform.position = Vector3(v.x,v.y,0)
								-- else
								-- 	obj.transform.position = Vector3(v.x * 4 + 2,v.y * 3 + 1.5,0)
								-- end

								obj.transform.position = Vector3(v.x * 4 + 2,v.y * 3 + 1.5,0)

								obj.transform:SetParent(map_parent)
								cur_scene_obj[key].obj = obj
								cur_scene_obj[key].n = obj_names[tempname]
							end
						end,10,pivot_x,pivot_y)
					end
				end
				if force then
					-- coroutine.step(0)
				elseif step > 0 then
					coroutine.step(step)
				end
			end
			next_setp = false

			if callback then
				callback()
			end
		end)
		
		-- err(count)
		-- err("time:" .. os.clock() - time)
	end
end

function dynamic_map.Dispose()
	err("dynamic_map.Dispose...清理地图资源")
	check_x_pos = 0
	check_y_pos = 0
	if cor then
		coroutine.stop(cor)
	end
	for k,v in pairs(cur_scene_obj) do
		if v.obj and not ToolsCS.IsNull(v.obj) then
			GameObject.Destroy(v.obj,0.3)
			cur_scene_obj[k] = nil
		end
	end
	cur_scene_obj = {}
	up_obj = {}
	up_wall_obj = {}
	loading_obj = {}
	switch_top = 1
end

return dynamic_map