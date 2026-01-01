local ModelBase = require "game.model.model_base"
local ModelMap = clazz("ModelMap", ModelBase)
local xpid = game.xpid
local Event = event_dispatcher
local UIManager = ui_manager
local SceneManager_Lua = scene_manager

function ModelMap:OnInit()
    self.data = nil
    self.map_id = nil
    self.map_state_info = nil -- 地图状态
    self.map_question = nil
     self.bio_savior_ui = nil
    self:RigsterMsg(game.xpid.SC_map_change_title_msg, function(data) self:ReqMapChangeTitle(data) end) -- 因为服务器没有配MsgCode先注掉
    self:RigsterMsg(game.xpid.SC_map_settle_msg, function(data) self:ReqMapSettle(data) end)
    self:RigsterMsg(game.xpid.SC_map_left_time_msg, function(data) self:ReqMapLeftTime(data) end)
    self:RigsterMsg(game.xpid.SC_map_state_msg, function(data) self:ReqMapStateMsg(data) end)
    self:RigsterMsg(game.xpid.SC_map_jump_msg, function(data) self:ReqJumpMap(data) end)
    self:RigsterMsg(game.xpid.SC_map_question_msg, function(data) self:OnMapQuestionRpy(data) end)
    self:RigsterMsg(game.xpid.SC_map_activity_count_msg, function(data) self:OnMapActivityCountRpy(data) end)
    self:RigsterMsg(game.xpid.SC_map_checkup_role_position_info_msg, function(data) self:OnMapCheckupRolePositionInfoRpy(data) end)
    self:RigsterMsg(game.xpid.SC_map_role_prop_composition_msg, function(data) self:OnMapRolePropCompositionRpy(data) end)
    self:RigsterMsg(game.xpid.SC_map_drop_record_msg, function(data) self:OnMapDropRecordMsgRpy(data) end) --掉落请求返回
    Event:addEventListenerNew(event_id.account_or_role_change, self.ClearData, self)
    Event:addEventListenerNew(event_id.player_kill_player, self.OnPlayerKillPlayerNotify, self)
end

function ModelMap:OnDispose()
	self.data = nil
    self.map_state_info = nil
    self:ClearData()
    -- self:UnRigsterMsg(game.xpid.SC_map_change_title_msg, function(data) self:OnMapChangeTitleRpy(data) end)
end

function ModelMap:ReqLeaveDungeon(objId, action, params)
    self:SendMsg(1561, {objId = objId, action = action, params = params})
end

function ModelMap:ReqMapChangeTitle(data) -- 地图称号改变的通知
	Event:dispatchEvent(game.xevtid.title_set_title,data) -- 用旧的是因为要给main_scene传数据
end

function ModelMap:ReqMapSettle(data)
    local tb = {
        model = self,
        data = data,
    }
    UIManager.Push("map_settle", false, tb)
    Event:dispatchEventNew(game.xevtid.main_ui_set_alpha,false)
end

function ModelMap:ReqMapLeftTime(data)
    global_ref.map_left_time = data.expireTime
    global_ref.map_prepare_time = data.prepareTime or 0
    local ex_time = data.expireTime
    if ex_time > 0 or (player_info and player_info.sceneId == 1025) then
        local tb = {}
        tb.cid = Enums.TalkType.System
        tb.name = "系统"
        tb.usUrl = false
        tb.sex = -1
        local hour, minute = utools.Minute2Hour(toint(ex_time / 60))

        tb.content = "剩余时间：" .. hour .. '小时 ' .. minute .. " 分钟"
        game.xmodel.talk:AddTalkMessage(tb)
        Event:dispatchEvent(event_id.update_time)
    end
end

function ModelMap:ReqMapStateMsg(data)
    self.map_state_info = data

    if player_info.sceneId == 1089 then
        return
    end
    if data.type == 1 then
        ui_manager.Push("random_dungeon")
        Event:dispatchEventNew(game.xevtid.map_state_update_random_dungeon, data)
    elseif data.type == 2 then
        Event:dispatchEventNew(game.xevtid.map_state_update_biwu, data)
    elseif data.type == 3 then
        Event:dispatchEventNew(game.xevtid.map_state_update_qqk, data)
    elseif data.type == 4 then
        Event:dispatchEventNew(game.xevtid.map_state_update_dwl, data)
    elseif data.type == 5 then -- 用作通知破天城UI还剩几个怪
        Event:dispatchEventNew(game.xevtid.map_state_update_ptc, data)
    elseif data.type == 6 then -- 每日副本
        Event:dispatchEventNew(game.xevtid.map_state_update_daily, data) -- 其他数据显示
        game.xmodel.instance_daily:HandleTime(toint(data.params[3])) -- 优先处理时间
    elseif data.type == 7 then -- 单人副本
        Event:dispatchEventNew(game.xevtid.map_state_update_single_dungeon, data)
    elseif data.type == 8 then -- 血魔副本
        self.boss_state = data.params[3] or 0
        local npc_avatar = main_scene.GetAvatarByObjId(data.params[4], 1)
        --加一个1096判断
        if player_info.sceneId == 1096 or player_info.sceneId == 1095 then
            if npc_avatar then
                npc_avatar:SetBossStateInfo(self.boss_state)
                Event:dispatchEventNew(game.xevtid.map_state_blood_boss_state, self.boss_state)
            end
        end

        if data.params[6] and data.params[6] > 0 then
            Event:dispatchEventNew(game.xevtid.map_state_blood_boss_rush_state, true)
        end
    elseif data.type == 10 then -- 僵尸活动
        if data.params[2] == 1 then 
            if data.params[3] == 1 then --判断是否为救世主 0不是， 1是
                local user_data = data.members
                if #user_data > 0 then   
                    if not self.bio_savior_ui then
                        self.bio_savior_ui = UIManager.Push("bio_savior_tip", false, user_data)
                    else
                        self.bio_savior_ui.view:LoadPanel(user_data)
                    end
                    self.is_boi_state = true
                else    
                    self.is_boi_state = false
                    self:CloseBioSaviorPanel()
                end
              
            elseif data.params[3] == 2 then
                self.is_boi_state = false
                self:CloseBioSaviorPanel()
                Event:dispatchEventNew(game.xevtid.map_state_bio_end)
                game.xmodel.user:SetBioInvisible(false)
            end
        elseif data.params[2] == 2 then     --刷新数量
            Event:dispatchEventNew(game.xevtid.map_state_bio_count_update, data.params[3])
        elseif data.params[2] == 3 then   -- 显示任务
            Event:dispatchEventNew(game.xevtid.map_state_bio_target_update, data)
        elseif data.params[2] == 4 then   --
            Event:dispatchEventNew(game.xevtid.map_state_bio_hp_update,  data.params[4]) 
        end
    elseif data.type == 13 then -- 花郎秘境增加掉率时间
        local ex_time =  data.params[2] / 1000
        global_ref.map_buff_time = ex_time
        
        if ex_time > 0 or (player_info and (player_info.sceneId == 1100 or player_info.sceneId == 1105)) then
            local tb = {}
            tb.cid = Enums.TalkType.System
            tb.name = "系统"
            tb.usUrl = false
            tb.sex = -1
            local hour, minute = utools.Minute2Hour(toint(ex_time / 60))

            tb.content = "剩余时间：" .. hour .. '小时 ' .. minute .. " 分钟"
            game.xmodel.talk:AddTalkMessage(tb)
            Event:dispatchEventNew(game.xevtid.map_hualang_buff_time)
        end
    end
end


function ModelMap:GetBioState()
    return self.is_boi_state
end

function ModelMap:SetBioState(value)
    self.is_boi_state = value
end

function ModelMap:CloseBioSaviorPanel()
    if self.bio_savior_ui then
        UIManager.Destroy("bio_savior_tip")
        self.bio_savior_ui = nil
    end
end
function ModelMap:ReqJumpMap(data)
    game.xmodel.shortcut_key:SetState(2)
    player_info.sceneId = data.mapId
    local cfg_item = map_cfg[data.mapId]
    if not cfg_item then
        player_info.sceneId = 1001
    end
    player_info.x = data.mapX
    player_info.y = data.mapY
    
    local hero_item = main_scene.GetHeroAvatar()[player_info.rid]
    if hero_item then
        global_ref.player_save = {}
        local setIdle =
            hero_item.cur_anim_action == 1 or hero_item.cur_anim_action == 2 or hero_item.cur_anim_action == 3 or
                hero_item.cur_anim_action == 4 or hero_item.cur_anim_action == 8 or hero_item.cur_anim_action == 26 or
                hero_item.cur_anim_action == 27
        global_ref.player_save.player_action = setIdle and 5 or hero_item.cur_anim_action
        global_ref.player_save.player_dir = hero_item.cur_anim_dir
        global_ref.player_save.move_action = hero_item.cur_move_act
        global_ref.player_save.is_float = hero_item.is_float
    end

    global_ref.jump_map = true

    -- 这里清理条地图需要清除的数据
    dynamic_map.Dispose()
    UIManager.DestroyAllExcept()
    main_scene.Dispose()
    main_scene = nil
    self:ClearData()

    local tb = {}
    local cfg_item = mapRes_cfg[map_cfg[data.mapId].realMapId]
    cfg_item.mapId = data.mapId
    SceneManager_Lua.ChangeSceneAsync(cfg_item, tb, function()
 
        local current_point = {}
        current_point.x = data.mapX
        current_point.y = data.mapY

        local data = {}
        data.current_point = {}
        data.current_point.x = data.mapX
        data.current_point.y = data.mapY
        Event:dispatchEvent(event_id.scene_change, data)
    end)
end

function ModelMap:ReqMapObjectAction(objId, action, param1, param2)
    local netMsg = {}
    netMsg.objId = objId
    netMsg.action = action
    netMsg.param1 = param1
    netMsg.param2 = param2
    self:SendMsg(xpid.CS_map_object_action_msg, netMsg)
end

function ModelMap:OnMapQuestionRpy(data)
    -- if self.map_question == nil then
    --     self.map_question = {}
    -- end
    -- table.insert(self.map_question, 1, data)
    -- Event:dispatchEvent(event_id.map_question)
    local one = function()
        self:ReqMapAnswer(data.objId, data.session, 1)
    end
    local two = function()
        self:ReqMapAnswer(data.objId, data.session, 2)
    end

    utools.CommonDialog(1, data.question, one, two)
end

function ModelMap:ReqMapActivityCount(objId)
    if objId == nil then
        objId = game.xmodel.user:GetOid()
    end
    local mapActivityCount = {}
    mapActivityCount.objId = objId
    self:SendMsg(xpid.CS_map_activity_count_msg, mapActivityCount)
end

function ModelMap:OnMapActivityCountRpy(data)
    if data.objId == game.xmodel.user:GetOid() then
        game.xmodel.activity:SetData(data)
    end
end

function ModelMap:OnMapCheckupRolePositionInfoRpy(data)
    local self_level = game.xmodel.user:GetLevel()
	local Levellimit = toint(const_cfg[15].value)
	local curLevelRange = data.targetPower - self_level
	local cost = string.split(const_cfg[17].value,":")[2]
	if curLevelRange > Levellimit then -- 等级差大于10
        utools.NoteUI("由于您与对方武学造诣差距过大，无法探查")
		player_prefs.SetString("search_name", data.targetName)
	elseif curLevelRange >= 5 and curLevelRange <= 10 then     -- 等级差大于5小于10
		utools.CommonDialog(define.btn_type.ok_cancle, string.format(define.search_people_text,cost), function()
			ModelMap:ReqCheckupRolePosition(data.targetName)
			player_prefs.SetString("search_name", data.targetName)
		end)
	else                                                      -- 其他等级差小于自己的
		ModelMap:ReqCheckupRolePosition(data.targetName)
		player_prefs.SetString("search_name", data.targetName)
	end
end

-- message role_prop_composition_msg {
--     //鉴定增加的属性--类型--
--     int32 prop = 1;
--     //类型 0基础属性 1技能属性 2装备属性 3经脉属性 4药品属性 5头像框属性
--     int32 type = 2;
--     //对应类型的ID 技能：对应的技能ID 装备：对应装备的道具ID 经脉：对应经脉ID
--     int32 id = 3;
--     //鉴定增加属性的值
--     int32 value = 4;
-- }

-- 玩家属性组成
function ModelMap:OnMapRolePropCompositionRpy(data)
    if data.objId == game.xmodel.user:GetOid() then
        Event:dispatchEventNew(game.xevtid.map_role_prop_composition_rpy, data)
    end
end

--掉落物品日志请求
function ModelMap:ReqMapDropRecordMsg()
    local ReqMsg = {}
    ReqMsg.objId = game.xmodel.user:GetOid()
    self:SendMsg(game.xpid.CS_map_drop_record_msg, ReqMsg)
end

--掉落物品日志返回
function ModelMap:OnMapDropRecordMsgRpy(data)
    if data.objId == game.xmodel.user:GetOid() then
        ui_manager.Push("drop_log", false, data)
    end
end

function ModelMap:ReqMapRolePropComposition(prop_id)
    network_manager.Send(game.xpid.CS_map_role_prop_composition_msg, {prop = prop_id})
end

function ModelMap:ReqMapAnswer(objId, session, answer)
    local mapAnswer = {}
    mapAnswer.objId = objId
    mapAnswer.session = session
    mapAnswer.answer = answer - 1
    self:SendMsg(xpid.CS_map_answer_msg, mapAnswer)
end

-- npc对话option选择消息
function ModelMap:ReqOptionChoose(objId, option, params)
    local netMsg = {}
    netMsg.objId = objId
    netMsg.option = option
    netMsg.params = params
    self:SendMsg(xpid.CS_map_npc_choose_option_msg, netMsg)
end

-- npc对话option选择消息
function ModelMap:ReqMapAction(objId, option, params)
    local mapActionMsg = {}
    mapActionMsg.objId = objId
    mapActionMsg.action = option
    mapActionMsg.params = params
    self:SendMsg(xpid.CS_map_action_msg, mapActionMsg)
end

-- 
function ModelMap:ReqCheckupRoleInfo(name)
    local tb = {}
    tb.name = name
    self:SendMsg(xpid.CS_map_checkup_role_position_info_msg, tb)
end

-- 探查玩家位置或者观战
function ModelMap:ReqCheckupRolePosition(name, type)
    type = type or 0
    local checkup_role_position = {}
	checkup_role_position.name = name
	checkup_role_position.type = type
	network_manager.Send(1512,checkup_role_position)
end

function ModelMap:ReqMapRoleEventMsg(type, id, param1, param2, mapId, roleId, name)
    -- local info = {}
    -- info.type = type
    -- info.id = id
    -- info.param1 = param1
    -- info.param2 = param2
    -- info.mapId = mapId
    -- info.roleId = roleId
    -- info.name = name
    -- if map_cfg[game.xmodel.user:GetSceneId()].type == 8 then
    --     local state = game.xmodel.map:GetMapStateInfo()
    --     if state then
    --         info.name = info.name .. "-" .. dungeon_cfg[state.params[2]].name
    --     end
    -- else
    --     local map_name = map_cfg[info.mapId].name
    --     info.name = info.name .. "-" .. map_name
    -- end
    -- self:SendMsg(xpid.CS_map_role_event_msg, info)
end

------------------------------------->  <-------------------------------------
-- 此方法在跳地图时调用, 用于清除当前地图相关的数据
function ModelMap:ClearData()
    ui_manager.Destroy("kill_proclamation")
    self.map_state_info = nil
    self:CloseBioSaviorPanel()

    -- err("model_map clearMapData")
end

function ModelMap:OnPlayerKillPlayerNotify(data)
    pcall(function()
        if ui_manager.View("main_ui") then
            local info = ui_manager.Push("kill_proclamation", false)
            info.view:AddToList(data)
        end
    end)
end

function ModelMap:GetMapStateInfo()
    return self.map_state_info
end

function ModelMap:IsInBiWuMap()
    if game.xmodel.user:GetSceneId() == 1017 then
        return true
    elseif game.xmodel.user:GetSceneId() == 1068 then
        return true
    elseif game.xmodel.user:GetSceneId() == 1102 then
        return true
    else
        return false
    end
end

function ModelMap:IsInBiWuArea(pos)
    if game.xmodel.user:GetSceneId() == 1017 then
        self.biwu_area = require("lua_map_config_special.1017_biwu_area")
    elseif game.xmodel.user:GetSceneId() == 1068 then
        self.biwu_area = require("lua_map_config_special.1059_biwu_area")
    elseif game.xmodel.user:GetSceneId() == 1102 then
        self.biwu_area = require("lua_map_config_special.1102_biwu_area")
    else
        self.biwu_area = nil
    end
    if self.biwu_area and self:IsInBiWuMap() then
        return self.biwu_area.Blocks[pos.x] and self.biwu_area.Blocks[pos.x][pos.y] == 1 or false
    end

    return false
end

function ModelMap:GetQuestion()
    if self.map_question then
        local question = self.map_question[#self.map_question]
        self.map_question[#self.map_question] = nil
        return question
    end
end

function ModelMap:IsInZangJieMap()
    if game.xmodel.user:GetSceneId() == 1079 then
        return true
    end
    return false
end


function ModelMap:OnMapFightStateSync(data)


end
 

function ModelMap:GetXueMoState(data)
    return self.boss_state
end

return ModelMap