-- ============================================================================
-- OBS Studio - Football / Soccer Match Timer (Scoreboard Timer)
-- Version: 2.0 | Language: English
-- ============================================================================
-- FEATURES:
--  1. Count-up timer in MM:SS (Minutes:Seconds) format
--  2. Configurable 1st Half end time (default: 45:00)
--  3. Configurable 2nd Half end time (default: 90:00)
--  4. START → while running: PAUSE → auto-stops at 1st half end
--  5. RESUME starts 2nd Half → auto-stops at 2nd half end
--  6. After full time: START → new match from 00:00
--  7. RESET: immediately resets to 00:00 and stops
--  8. SET TIME: jumps to a specific time (e.g. 42:00) and sets from there
-- ============================================================================

obs = obslua

-- ── Source & Core Variables ──────────────────────────────────────────────────
source_name          = "Timer_Text"
timer_active         = false
orig_time            = 0
cur_time             = 0
cur_ns               = 0
set_time_str         = "42:00"
text_color_mode      = "black"   -- "black", "white", "custom"
force_transparent_bg = true

-- ── Half End Times (in seconds) ─────────────────────────────────────────────
first_half_end_str   = ""        -- Empty = default 45:00
second_half_end_str  = ""        -- Empty = default 90:00
first_half_end_sec   = 2700      -- 45 minutes
second_half_end_sec  = 5400      -- 90 minutes

-- ── State Machine ───────────────────────────────────────────────────────────
-- "READY"       → Initial state, time is 00:00
-- "FIRST_HALF"  → 1st Half counting up
-- "HALF_TIME"   → 1st Half ended, half-time break
-- "SECOND_HALF" → 2nd Half counting up
-- "FULL_TIME"   → Match over
timer_state = "READY"

-- ── Hotkey IDs ───────────────────────────────────────────────────────────────
hotkey_id_action = obs.OBS_INVALID_HOTKEY_ID
hotkey_id_reset  = obs.OBS_INVALID_HOTKEY_ID
hotkey_id_set    = obs.OBS_INVALID_HOTKEY_ID

-- ── Helper: Format nanoseconds as "MM:SS" ───────────────────────────────────
function format_mm_ss(ns)
	if ns < 0 then ns = 0 end
	local total_seconds = math.floor(ns / 1000000000)
	local minutes = math.floor(total_seconds / 60)
	local seconds = total_seconds % 60
	return string.format("%02d:%02d", minutes, seconds)
end

-- ── Helper: Parse "MM:SS" or "MM" string to seconds ─────────────────────────
function parse_time_str_to_sec(str, default_sec)
	if str == nil or str == "" then return default_sec end
	str = string.gsub(str, "%s+", "") -- strip whitespace
	local colon = string.find(str, ":")
	local m, s = 0, 0
	if colon then
		m = tonumber(string.sub(str, 1, colon - 1)) or 0
		s = tonumber(string.sub(str, colon + 1)) or 0
	else
		m = tonumber(str) or 0
		s = 0
	end
	return (m * 60) + s
end

-- ── Update Text Source ───────────────────────────────────────────────────────
function update_text_source(text)
	if source_name == nil or source_name == "" then return end
	local source = obs.obs_get_source_by_name(source_name)
	if source ~= nil then
		local settings = obs.obs_data_create()
		obs.obs_data_set_string(settings, "text", text)

		if force_transparent_bg then
			obs.obs_data_set_int(settings, "bk_opacity", 0)
			obs.obs_data_set_int(settings, "background_opacity", 0)
		end

		if text_color_mode == "black" then
			obs.obs_data_set_int(settings, "color",  0xFF000000)
			obs.obs_data_set_int(settings, "color1", 0xFF000000)
			obs.obs_data_set_int(settings, "color2", 0xFF000000)
		elseif text_color_mode == "white" then
			obs.obs_data_set_int(settings, "color",  0xFFFFFFFF)
			obs.obs_data_set_int(settings, "color1", 0xFFFFFFFF)
			obs.obs_data_set_int(settings, "color2", 0xFFFFFFFF)
		end

		obs.obs_source_update(source, settings)
		obs.obs_data_release(settings)
		obs.obs_source_release(source)
	end
end

-- ── Action Button Label ───────────────────────────────────────────────────────
function get_action_button_label()
	if timer_active then
		return "PAUSE"
	else
		if timer_state == "HALF_TIME" then
			return "RESUME"
		elseif timer_state == "FULL_TIME" then
			return "START"
		else
			return "START"
		end
	end
end

-- ── Per-Frame Tick ───────────────────────────────────────────────────────────
function script_tick(sec)
	if not timer_active then return end

	local now_ns    = obs.os_gettime_ns()
	local delta     = now_ns - orig_time
	cur_ns          = cur_time + delta
	local total_sec = math.floor(cur_ns / 1000000000)

	-- 1ST HALF END (configurable, default 45:00)
	if timer_state == "FIRST_HALF" and total_sec >= first_half_end_sec then
		timer_active = false
		cur_time     = first_half_end_sec * 1000000000
		cur_ns       = cur_time
		timer_state  = "HALF_TIME"
		update_text_source(format_mm_ss(cur_ns))
		obs.script_log(obs.LOG_INFO,
			string.format("[Match Timer] 1st Half ended → %s. Button: RESUME", format_mm_ss(cur_ns)))
		return
	end

	-- 2ND HALF END (configurable, default 90:00)
	if timer_state == "SECOND_HALF" and total_sec >= second_half_end_sec then
		timer_active = false
		cur_time     = second_half_end_sec * 1000000000
		cur_ns       = cur_time
		timer_state  = "FULL_TIME"
		update_text_source(format_mm_ss(cur_ns))
		obs.script_log(obs.LOG_INFO,
			string.format("[Match Timer] Full Time → %s. Button: START", format_mm_ss(cur_ns)))
		return
	end

	update_text_source(format_mm_ss(cur_ns))
end

-- ── Start / Stop Timer ───────────────────────────────────────────────────────
function start_timer()
	timer_active = true
	orig_time    = obs.os_gettime_ns()
	obs.script_log(obs.LOG_INFO, "[Match Timer] Started: " .. format_mm_ss(cur_time))
end

function stop_timer()
	if timer_active then
		local delta = obs.os_gettime_ns() - orig_time
		cur_time    = cur_time + delta
		cur_ns      = cur_time
	end
	timer_active = false
	obs.script_log(obs.LOG_INFO, "[Match Timer] Paused: " .. format_mm_ss(cur_time))
end

-- ── Action Button Logic ───────────────────────────────────────────────────────
function on_action_pressed()
	if timer_active then
		-- Running → PAUSE
		stop_timer()
		update_text_source(format_mm_ss(cur_time))
	else
		if timer_state == "FULL_TIME" then
			-- Full time → reset and start new match
			cur_time    = 0
			cur_ns      = 0
			timer_state = "FIRST_HALF"
			start_timer()
			update_text_source("00:00")
		elseif timer_state == "HALF_TIME" then
			-- Half-time → start 2nd half
			timer_state = "SECOND_HALF"
			start_timer()
		else
			-- Other states → determine correct half and start
			local total_sec = math.floor(cur_time / 1000000000)
			if total_sec >= first_half_end_sec then
				timer_state = "SECOND_HALF"
			else
				timer_state = "FIRST_HALF"
			end
			start_timer()
		end
	end
end

-- ── Reset Button ─────────────────────────────────────────────────────────────
function on_reset_pressed()
	timer_active = false
	cur_time     = 0
	cur_ns       = 0
	timer_state  = "READY"
	update_text_source("00:00")
	obs.script_log(obs.LOG_INFO, "[Match Timer] RESET → 00:00")
end

-- ── SET TIME (Jump to a specific time) ───────────────────────────────────────
function parse_and_set_time(str)
	if str == nil or str == "" then str = "42:00" end
	local total_seconds = parse_time_str_to_sec(str, 2520)

	cur_time  = total_seconds * 1000000000
	cur_ns    = cur_time
	orig_time = obs.os_gettime_ns()

	if total_seconds >= second_half_end_sec then
		timer_state = "FULL_TIME"
	elseif total_seconds >= first_half_end_sec then
		timer_state = "SECOND_HALF"
	else
		timer_state = "FIRST_HALF"
	end

	local formatted = format_mm_ss(cur_ns)
	update_text_source(formatted)
	obs.script_log(obs.LOG_INFO, "[Match Timer] SET TIME → " .. formatted)
end

-- ── Script Description (shown in OBS panel) ──────────────────────────────────
function script_description()
	local fh = string.format("%d:%02d", math.floor(first_half_end_sec/60), first_half_end_sec%60)
	local sh = string.format("%d:%02d", math.floor(second_half_end_sec/60), second_half_end_sec%60)
	return string.format([[<center><b>⚽ OBS Football / Match Timer v2.0</b></center>

<p><b>📋 USER GUIDE</b></p>

<p><b>⏱ State Flow:</b><br>
&nbsp;&nbsp;00:00 → <b>START</b> → 1st Half counts up<br>
&nbsp;&nbsp;Auto-stops at %s (Half-Time)<br>
&nbsp;&nbsp;<b>RESUME</b> → 2nd Half counts up<br>
&nbsp;&nbsp;Auto-stops at %s (Full Time)<br>
&nbsp;&nbsp;<b>START</b> → New match from 00:00</p>

<p><b>🎮 Buttons:</b><br>
&nbsp;&nbsp;<b>▶/⏸ START / PAUSE / RESUME</b> → Changes based on state<br>
&nbsp;&nbsp;<b>⏹ RESET</b> → Resets to 00:00 and stops<br>
&nbsp;&nbsp;<b>⏱ SET</b> → Jumps to entered time (e.g. 42:00)</p>

<p><b>⚙️ Half End Times:</b><br>
&nbsp;&nbsp;Customize 1st and 2nd half end times below.<br>
&nbsp;&nbsp;Leave blank for defaults: <b>%s / %s</b></p>

<p><b>⌨️ Hotkeys:</b><br>
&nbsp;&nbsp;Assign in OBS Settings → Hotkeys.</p>]], fh, sh, fh, sh)
end

-- ── OBS Properties Panel ─────────────────────────────────────────────────────
function script_properties()
	local props = obs.obs_properties_create()

	-- Text Source Selection
	local p_source = obs.obs_properties_add_list(props, "source",
		"📺  Text Source:",
		obs.OBS_COMBO_TYPE_EDITABLE, obs.OBS_COMBO_FORMAT_STRING)
	local sources = obs.obs_enum_sources()
	if sources ~= nil then
		for _, source in ipairs(sources) do
			local sid = obs.obs_source_get_unversioned_id(source)
			if sid == "text_gdiplus" or sid == "text_ft2_source" or sid == "text_gdiplus_v2" then
				local name = obs.obs_source_get_name(source)
				obs.obs_property_list_add_string(p_source, name, name)
			end
		end
		obs.source_list_release(sources)
	end

	-- ── CONFIGURABLE HALF END TIMES ───────────────────────────────────────────
	obs.obs_properties_add_text(props, "first_half_end",
		"⏱  1st Half End Time (blank=45:00):",
		obs.OBS_TEXT_DEFAULT)

	obs.obs_properties_add_text(props, "second_half_end",
		"⏱  2nd Half End Time (blank=90:00):",
		obs.OBS_TEXT_DEFAULT)

	obs.obs_properties_add_button(props, "btn_apply_halves",
		"✅  Apply Half Times", function()
			apply_half_times()
			return true
		end)

	-- Separator
	obs.obs_properties_add_text(props, "sep1", "─────────────────────────────", obs.OBS_TEXT_INFO)

	-- ── MAIN CONTROL BUTTONS ──────────────────────────────────────────────────
	obs.obs_properties_add_button(props, "btn_action",
		"▶ / ⏸   [ " .. get_action_button_label() .. " ]", function()
			on_action_pressed()
			return true
		end)

	obs.obs_properties_add_button(props, "btn_reset",
		"⏹  RESET (Set to 00:00)", function()
			on_reset_pressed()
			return true
		end)

	-- ── SET TIME ──────────────────────────────────────────────────────────────
	obs.obs_properties_add_text(props, "set_time_val",
		"✏️  Set Time (e.g. 42:00):",
		obs.OBS_TEXT_DEFAULT)

	obs.obs_properties_add_button(props, "btn_set_time",
		"⏱  SET (Apply Entered Time)", function()
			parse_and_set_time(set_time_str)
			return true
		end)

	return props
end

-- ── Apply Half Times ─────────────────────────────────────────────────────────
function apply_half_times()
	local fh = parse_time_str_to_sec(first_half_end_str, 2700)
	local sh = parse_time_str_to_sec(second_half_end_str, 5400)

	-- Basic validation
	if fh < 60 then fh = 2700 end      -- minimum 1 minute
	if sh <= fh then sh = fh * 2 end   -- 2nd half must end after 1st

	first_half_end_sec  = fh
	second_half_end_sec = sh

	local fh_str = string.format("%d:%02d", math.floor(fh/60), fh%60)
	local sh_str = string.format("%d:%02d", math.floor(sh/60), sh%60)
	obs.script_log(obs.LOG_INFO,
		string.format("[Match Timer] Half times updated → 1st Half: %s | 2nd Half: %s", fh_str, sh_str))
end

-- ── Script Defaults ───────────────────────────────────────────────────────────
function script_defaults(settings)
	obs.obs_data_set_default_string(settings, "source", "Timer_Text")
	obs.obs_data_set_default_string(settings, "set_time_val", "42:00")
	obs.obs_data_set_default_string(settings, "first_half_end", "")
	obs.obs_data_set_default_string(settings, "second_half_end", "")
end

-- ── On Settings Change ────────────────────────────────────────────────────────
function script_update(settings)
	source_name         = obs.obs_data_get_string(settings, "source")
	set_time_str        = obs.obs_data_get_string(settings, "set_time_val")
	first_half_end_str  = obs.obs_data_get_string(settings, "first_half_end")
	second_half_end_str = obs.obs_data_get_string(settings, "second_half_end")

	-- Apply half times immediately
	apply_half_times()

	if cur_time == 0 and not timer_active then
		update_text_source("00:00")
	end
end

-- ── On Script Load ────────────────────────────────────────────────────────────
function script_load(settings)
	hotkey_id_action = obs.obs_hotkey_register_frontend(
		"match_timer_action",
		"[Match Timer] START / PAUSE / RESUME",
		function(pressed) if pressed then on_action_pressed() end end)

	hotkey_id_reset = obs.obs_hotkey_register_frontend(
		"match_timer_reset",
		"[Match Timer] RESET (00:00)",
		function(pressed) if pressed then on_reset_pressed() end end)

	hotkey_id_set = obs.obs_hotkey_register_frontend(
		"match_timer_set",
		"[Match Timer] Apply SET TIME",
		function(pressed) if pressed then parse_and_set_time(set_time_str) end end)

	obs.script_log(obs.LOG_INFO, "[Match Timer] Script ready! v2.0 (EN)")
	update_text_source("00:00")
end
