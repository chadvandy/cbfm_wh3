local wulfhart_faction = "wh2_dlc13_emp_the_huntmarshals_expedition"
local acclaim_resource_key = "emp_progress"
local acclaim_thresholds = {20, 40, 60, 80, 100}
local acclaim_resource_factors = {
	["increase"] =			{"settlements_captured",	3},
	["decrease"] =			{"lost_territory",			-2},
	["increase_ports"] =	{"ports_built_or_upgraded",	1},
	["increase_hunters"] =	{"hunters_unlocked",		4}
}
local acclaim_lock = false

-- BEGIN CBFM FIX
-- Row i + 1 of wulfhart_buildings_to_unlock is unlocked at acclaim_thresholds[i]. Lock or unlock each building
-- based on the current Acclaim value.
function sync_wulfhart_building_locks(acclaim_value)
	local required_acclaim = {}
	
	for tier = 2, #wulfhart_buildings_to_unlock do
		local threshold = acclaim_thresholds[tier - 1]
		
		if threshold then
			for _, building in ipairs(wulfhart_buildings_to_unlock[tier]) do
				required_acclaim[building] = math.max(required_acclaim[building] or 0, threshold)
			end
		end
	end
	
	-- A building in the lock list with no unlock row would otherwise never unlock, so treat it as a max Acclaim reward
	for _, building in ipairs(wulfhart_buildings_to_lock) do
		if not required_acclaim[building] then
			required_acclaim[building] = acclaim_thresholds[#acclaim_thresholds]
		end
	end
	
	for building, threshold in pairs(required_acclaim) do
		if acclaim_value >= threshold then
			cm:remove_event_restricted_building_record_for_faction(building, wulfhart_faction)
		else
			cm:add_event_restricted_building_record_for_faction(building, wulfhart_faction, "wulfhart_building_lock")
		end
	end
end
-- END CBFM FIX

function update_acclaim_bar(factor)
	local faction = cm:get_faction(wulfhart_faction)
	
	local previous_acclaim_value = faction:pooled_resource_manager():resource(acclaim_resource_key):value()
	
	if factor and acclaim_resource_factors[factor] and not acclaim_lock then
		cm:faction_add_pooled_resource(wulfhart_faction, acclaim_resource_key, acclaim_resource_factors[factor][1], acclaim_resource_factors[factor][2])
	end
	
	local current_acclaim_value = faction:pooled_resource_manager():resource(acclaim_resource_key):value()
	
	-- BEGIN CBFM FIX
	-- trigger an event reminding about progression reward
	for i = 1, #acclaim_thresholds do
		if previous_acclaim_value < acclaim_thresholds[i] and current_acclaim_value >= acclaim_thresholds[i] then
			cm:trigger_incident(wulfhart_faction, "wh2_dlc13_emp_wulfhart_progress_level_increase", true)
		end
	end
	
	-- CBFM note: Locks used to be added/removed only when Acclaim crossed a threshold. A building locked by mistake
	-- (e.g. by the vanilla re-lock bug before this fix) then stayed locked forever, even at 100 Acclaim where Acclaim
	-- stops changing. Instead, set every lock from the current Acclaim value each time this runs. This function runs
	-- on every load (first tick) and every turn, so saves that are already stuck get repaired automatically.
	sync_wulfhart_building_locks(current_acclaim_value)
	-- END CBFM FIX
	
	update_imperial_reinforcements_strength()
	
	-- trigger endgame mechanics
	if faction:pooled_resource_manager():resource(acclaim_resource_key):value() >= acclaim_thresholds[#acclaim_thresholds] and not acclaim_lock then
		acclaim_lock = true
	end
end

cm:add_saving_game_callback(
	function(context)
		cm:save_named_value("acclaim_lock", acclaim_lock, context)
	end
)

cm:add_loading_game_callback(
	function(context)
		if not cm:is_new_game() then
			acclaim_lock = cm:load_named_value("acclaim_lock", acclaim_lock, context)
		end
	end
)