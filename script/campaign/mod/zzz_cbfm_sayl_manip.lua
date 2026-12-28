---CBFM Fix-----wh3_dlc27_nor_sayl_manipulations
sayl_manipulation_config.scripted_rituals["wh3_dlc27_sayl_manipulations_faction_war"] = {
    callback = function(context)
        local sayl_faction = cm:get_faction(sayl_manipulation_config.faction_key)
        local faction = context:ritual_target_faction()
        for i = 0, faction:factions_met():num_items() - 1 do
            local known_faction = faction:factions_met():item_at(i)
            local faction_whitelisted = sayl_manipulation.config.manipulation_war_whitelist_targets[faction:name()] == known_faction:name()
            if not faction_whitelisted and not known_faction:is_dead() and not faction:at_war_with(known_faction) then
                -- We have issues with multiple pending actions about wars involving humans, like joining a vassal's war. We must avoid those.
                -- (Note that due to the campaign variables diplomacy_*_must_be_invited_into_*_wars (for example diplomacy_military_allies_must_be_invited_into_offensive_wars),
                -- this is currently valid only for vassals/masters and not military/defensive allies. For those, the "do not invite allies" flag is respected)
                -- Do not declare war on Sayl, his human allies or any of their vassals.
                -- Declare war on all other masters of vassals that we should declare war on.
                local main_or_master_faction = known_faction
                local is_vassal = false
                if known_faction:is_vassal() then
                    main_or_master_faction = known_faction:master()
                    is_vassal = true
                end
                if not main_or_master_faction:is_human()
                --CBFM start----
                  --or (main_or_master_faction ~= sayl_faction and not main_or_master_faction:allies_with(sayl_faction))
                    or (main_or_master_faction ~= sayl_faction and not main_or_master_faction:allied_with(sayl_faction))
                --CBFM end------
                then
                    if is_vassal then
                        -- If the faction is a vassal, declare war on their master instead. This should drag the vassals into the war as well.
                        cm:force_declare_war(faction:name(), main_or_master_faction:name(), false, false)
                    else
                        cm:force_declare_war(faction:name(), known_faction:name(), false, false)
                    end
                end
            end
        end

    -- Lock diplomacy after war ritual
    local target_key = faction:name()
    local turns = sayl_manipulation_config.diplomacy_lock_turns_by_ritual["wh3_dlc27_sayl_manipulations_faction_war"] or 5
    sayl_manipulation:lock_faction_diplomacy(target_key, turns)
    end
}

---CBFM Fix----wh3_dlc27_nor_confidence
function sayl_confidence:setup_battle_and_occupation_listeners()
	core:add_listener(
		"sayl_post_battle_confidence",
		"CharacterCompletedBattle",
		function(context)
			return self.sayl_faction_key == context:character():faction():name();
		end,
		function(context)
			local num_attackers = cm:pending_battle_cache_num_attackers()
			local num_defenders =  cm:pending_battle_cache_num_defenders()
			
			for i = 1, num_attackers  do
				local char_cqi, mf_cqi, faction_key = cm:pending_battle_cache_get_attacker(i)
				if cm:get_faction(faction_key) then 
					local faction_interface = cm:get_faction(faction_key)

					if faction_key ~= self.sayl_faction_key then 
						self:update_confidence_of_faction_enemies(faction_interface)
					end
				end
			end

			for i = 1, num_defenders do
				local char_cqi, mf_cqi, faction_key = cm:pending_battle_cache_get_defender(i)
				local faction_interface = cm:get_faction(faction_key)
				if cm:get_faction(faction_key) then 
					if faction_key ~= self.sayl_faction_key then 
						self:update_confidence_of_faction_enemies(faction_interface)
					end
				end
			end
		end,
		true
	)

	core:add_listener(
		"slaanesh_vassal_liberated",
		"FactionBecomesLiberationVassal",
		function(context)
            --CBFM start----
          --return context:liberating_character():faction() == self.sayl_faction_key
			return context:liberating_character():faction():name() == self.sayl_faction_key
            --CBFM end------
		end,
		function(context)
			local liberated_faction= context:faction()
		
			if self:faction_has_confidence(liberated_faction) then
				cm:faction_add_pooled_resource(liberated_faction:name(), self.confidence_resource_key, self.confidence_resource_factor_other, self.confidence_per_vassal)
			end
		end,
		true
	);

	-- core:add_listener(
	-- 	"treachery_culture_building_restrictions",
	-- 	"ForeignSlotManagerCreatedEvent",
	-- 	function(context)
	-- 		return context:requesting_faction():name() == self.sayl_faction_key
	-- 	end,
	-- 	function(context)
	-- 		if self:faction_has_confidence(context:slot_owner()) then
	-- 			cm:faction_add_pooled_resource(context:slot_owner():name(), self.confidence_resource_key, self.confidence_resource_factor_other, self.confidence_per_established_treachery)
	-- 		end
	-- 	end,
	-- 	true
	-- )
end