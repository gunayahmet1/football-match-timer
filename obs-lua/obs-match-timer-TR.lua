-- ============================================================================
-- OBS Studio - Futbol / Maç Zamanlayıcısı (Match Scoreboard Timer)
-- Versiyon: 2.0 | Dil: Türkçe
-- ============================================================================
-- ÖZELLIKLER:
--  1. MM:SS (Dakika:Saniye) formatında ileri sayım
--  2. 1. Yarı bitiş süresi ayarlanabilir (varsayılan: 45:00)
--  3. 2. Yarı bitiş süresi ayarlanabilir (varsayılan: 90:00)
--  4. BAŞLAT → çalışırken PAUSE → 1. Yarı sonunda otomatik durur
--  5. DEVAM ile 2. Yarı başlar → 2. Yarı sonunda otomatik durur
--  6. Maç bittikten sonra BAŞLAT → 00:00'dan yeni maç
--  7. RESET: Her an süreyi 00:00'a döndürür ve durdurur
--  8. SET TIME: İstenilen süreye (örn. 42:00) atlayarak oradan başlatır
-- ============================================================================

obs = obslua

-- ── Kaynak & Temel Değişkenler ───────────────────────────────────────────────
source_name          = "Timer_Text"
timer_active         = false
orig_time            = 0
cur_time             = 0
cur_ns               = 0
set_time_str         = "42:00"
text_color_mode      = "black"   -- "black", "white", "custom"
force_transparent_bg = true

-- ── Yarı Bitiş Süreleri (saniye cinsinden) ──────────────────────────────────
first_half_end_str   = ""        -- Boş = varsayılan 45:00
second_half_end_str  = ""        -- Boş = varsayılan 90:00
first_half_end_sec   = 2700      -- 45 dakika
second_half_end_sec  = 5400      -- 90 dakika

-- ── Durum Makinesi ──────────────────────────────────────────────────────────
-- "READY"       → Başlangıç durumu, süre 00:00
-- "FIRST_HALF"  → 1. Yarı sayılıyor
-- "HALF_TIME"   → 1. Yarı bitti, devre arası
-- "SECOND_HALF" → 2. Yarı sayılıyor
-- "FULL_TIME"   → Maç bitti
timer_state = "READY"

-- ── Hotkey ID'leri ───────────────────────────────────────────────────────────
hotkey_id_action = obs.OBS_INVALID_HOTKEY_ID
hotkey_id_reset  = obs.OBS_INVALID_HOTKEY_ID
hotkey_id_set    = obs.OBS_INVALID_HOTKEY_ID

-- ── Yardımcı: "MM:SS" Formatına Çevirme ─────────────────────────────────────
function format_mm_ss(ns)
	if ns < 0 then ns = 0 end
	local total_seconds = math.floor(ns / 1000000000)
	local minutes = math.floor(total_seconds / 60)
	local seconds = total_seconds % 60
	return string.format("%02d:%02d", minutes, seconds)
end

-- ── Yardımcı: "MM:SS" veya "MM" string'ini saniyeye çevirme ─────────────────
function parse_time_str_to_sec(str, default_sec)
	if str == nil or str == "" then return default_sec end
	str = string.gsub(str, "%s+", "") -- boşlukları temizle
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

-- ── Metin Kaynağını Güncelleme ───────────────────────────────────────────────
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

-- ── Aksiyon Butonu Etiketi ───────────────────────────────────────────────────
function get_action_button_label()
	if timer_active then
		return "PAUSE"
	else
		if timer_state == "HALF_TIME" then
			return "DEVAM"
		elseif timer_state == "FULL_TIME" then
			return "BAŞLAT"
		else
			return "BAŞLAT"
		end
	end
end

-- ── Her Frame Çalışan Tick ───────────────────────────────────────────────────
function script_tick(sec)
	if not timer_active then return end

	local now_ns   = obs.os_gettime_ns()
	local delta    = now_ns - orig_time
	cur_ns         = cur_time + delta
	local total_sec = math.floor(cur_ns / 1000000000)

	-- 1. YARI SONU (ayarlanabilir, varsayılan 45:00)
	if timer_state == "FIRST_HALF" and total_sec >= first_half_end_sec then
		timer_active = false
		cur_time     = first_half_end_sec * 1000000000
		cur_ns       = cur_time
		timer_state  = "HALF_TIME"
		update_text_source(format_mm_ss(cur_ns))
		obs.script_log(obs.LOG_INFO,
			string.format("[Maç Timer] 1. Yarı bitti → %s. Buton: DEVAM", format_mm_ss(cur_ns)))
		return
	end

	-- 2. YARI SONU (ayarlanabilir, varsayılan 90:00)
	if (timer_state == "SECOND_HALF") and total_sec >= second_half_end_sec then
		timer_active = false
		cur_time     = second_half_end_sec * 1000000000
		cur_ns       = cur_time
		timer_state  = "FULL_TIME"
		update_text_source(format_mm_ss(cur_ns))
		obs.script_log(obs.LOG_INFO,
			string.format("[Maç Timer] Maç bitti → %s. Buton: BAŞLAT", format_mm_ss(cur_ns)))
		return
	end

	update_text_source(format_mm_ss(cur_ns))
end

-- ── Sayaç Başlat / Durdur ────────────────────────────────────────────────────
function start_timer()
	timer_active = true
	orig_time    = obs.os_gettime_ns()
	obs.script_log(obs.LOG_INFO, "[Maç Timer] Başlatıldı: " .. format_mm_ss(cur_time))
end

function stop_timer()
	if timer_active then
		local delta = obs.os_gettime_ns() - orig_time
		cur_time    = cur_time + delta
		cur_ns      = cur_time
	end
	timer_active = false
	obs.script_log(obs.LOG_INFO, "[Maç Timer] Duraklat: " .. format_mm_ss(cur_time))
end

-- ── Aksiyon Butonu Mantığı ───────────────────────────────────────────────────
function on_action_pressed()
	if timer_active then
		-- Çalışıyorsa → DURAKLAT
		stop_timer()
		update_text_source(format_mm_ss(cur_time))
	else
		if timer_state == "FULL_TIME" then
			-- Maç bittiyse → Sıfırla ve yeni maç başlat
			cur_time    = 0
			cur_ns      = 0
			timer_state = "FIRST_HALF"
			start_timer()
			update_text_source("00:00")
		elseif timer_state == "HALF_TIME" then
			-- Devre arasındaysa → 2. Yarıyı başlat
			timer_state = "SECOND_HALF"
			start_timer()
		else
			-- Diğer durumlarda → uygun yarıyı belirleyip başlat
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

-- ── Reset Butonu ─────────────────────────────────────────────────────────────
function on_reset_pressed()
	timer_active = false
	cur_time     = 0
	cur_ns       = 0
	timer_state  = "READY"
	update_text_source("00:00")
	obs.script_log(obs.LOG_INFO, "[Maç Timer] RESET → 00:00")
end

-- ── SET TIME (Süreyi Belirli Bir Noktaya Atlat) ──────────────────────────────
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
	obs.script_log(obs.LOG_INFO, "[Maç Timer] SET TIME → " .. formatted)
end

-- ── Script Açıklaması (OBS Panelinde Görünür) ────────────────────────────────
function script_description()
	local fh = string.format("%d:%02d", math.floor(first_half_end_sec/60), first_half_end_sec%60)
	local sh = string.format("%d:%02d", math.floor(second_half_end_sec/60), second_half_end_sec%60)
	return string.format([[<center><b>⚽ OBS Futbol / Maç Zamanlayıcısı v2.0</b></center>

<p><b>📋 KULLANIM KILAVUZU</b></p>

<p><b>⏱ Durum Akışı:</b><br>
&nbsp;&nbsp;00:00 → <b>BAŞLAT</b> → 1. Yarı sayılır<br>
&nbsp;&nbsp;%s'da otomatik durur (Devre Arası)<br>
&nbsp;&nbsp;<b>DEVAM</b> → 2. Yarı sayılır<br>
&nbsp;&nbsp;%s'da otomatik durur (Maç Sonu)<br>
&nbsp;&nbsp;<b>BAŞLAT</b> → 00:00'dan yeni maç</p>

<p><b>🎮 Butonlar:</b><br>
&nbsp;&nbsp;<b>▶/⏸ BAŞLAT / PAUSE / DEVAM</b> → Duruma göre değişir<br>
&nbsp;&nbsp;<b>⏹ RESET</b> → Süreyi 00:00 yapar, durdurur<br>
&nbsp;&nbsp;<b>⏱ SET</b> → Yazılan süreye atlar (örn: 42:00)</p>

<p><b>⚙️ Yarı Bitiş Süreleri:</b><br>
&nbsp;&nbsp;Aşağıdan 1. ve 2. yarı bitiş sürelerini özelleştirin.<br>
&nbsp;&nbsp;Boş bırakırsanız varsayılan: <b>%s / %s</b></p>

<p><b>⌨️ Kısayol Tuşları:</b><br>
&nbsp;&nbsp;OBS Ayarlar → Kısayollar bölümünden atayabilirsiniz.</p>]], fh, sh, fh, sh)
end

-- ── OBS Ayar Paneli (Properties) ─────────────────────────────────────────────
function script_properties()
	local props = obs.obs_properties_create()

	-- Metin Kaynağı Seçimi
	local p_source = obs.obs_properties_add_list(props, "source",
		"📺  Metin Kaynağı (Text Source):",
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

	-- ── AYARLANABILIR YARI BİTİŞ SÜRELERİ ───────────────────────────────────
	obs.obs_properties_add_text(props, "first_half_end",
		"⏱  1. Yarı Bitiş Süresi (boş=45:00):",
		obs.OBS_TEXT_DEFAULT)

	obs.obs_properties_add_text(props, "second_half_end",
		"⏱  2. Yarı Bitiş Süresi (boş=90:00):",
		obs.OBS_TEXT_DEFAULT)

	obs.obs_properties_add_button(props, "btn_apply_halves",
		"✅  Yarı Sürelerini Uygula", function()
			apply_half_times()
			return true
		end)

	-- Ayırıcı boşluk
	obs.obs_properties_add_text(props, "sep1", "─────────────────────────────", obs.OBS_TEXT_INFO)

	-- ── ANA KONTROL BUTONLARI ─────────────────────────────────────────────────
	obs.obs_properties_add_button(props, "btn_action",
		"▶ / ⏸   [ " .. get_action_button_label() .. " ]", function()
			on_action_pressed()
			return true
		end)

	obs.obs_properties_add_button(props, "btn_reset",
		"⏹  RESET (Süreyi 00:00 Yap)", function()
			on_reset_pressed()
			return true
		end)

	-- ── SET TIME ──────────────────────────────────────────────────────────────
	obs.obs_properties_add_text(props, "set_time_val",
		"✏️  Süre Ayarla (Örn: 42:00):",
		obs.OBS_TEXT_DEFAULT)

	obs.obs_properties_add_button(props, "btn_set_time",
		"⏱  SET (Yazılan Süreyi Uygula)", function()
			parse_and_set_time(set_time_str)
			return true
		end)

	return props
end

-- ── Yarı Sürelerini Uygula ───────────────────────────────────────────────────
function apply_half_times()
	local fh = parse_time_str_to_sec(first_half_end_str, 2700)
	local sh = parse_time_str_to_sec(second_half_end_str, 5400)

	-- Basit doğrulama
	if fh < 60 then fh = 2700 end  -- en az 1 dakika
	if sh <= fh then sh = fh * 2 end  -- 2. yarı > 1. yarı

	first_half_end_sec  = fh
	second_half_end_sec = sh

	local fh_str = string.format("%d:%02d", math.floor(fh/60), fh%60)
	local sh_str = string.format("%d:%02d", math.floor(sh/60), sh%60)
	obs.script_log(obs.LOG_INFO,
		string.format("[Maç Timer] Yarı süreleri güncellendi → 1. Yarı: %s | 2. Yarı: %s", fh_str, sh_str))
end

-- ── Varsayılan Değerler ──────────────────────────────────────────────────────
function script_defaults(settings)
	obs.obs_data_set_default_string(settings, "source", "Timer_Text")
	obs.obs_data_set_default_string(settings, "set_time_val", "42:00")
	obs.obs_data_set_default_string(settings, "first_half_end", "")
	obs.obs_data_set_default_string(settings, "second_half_end", "")
end

-- ── Ayarlar Değiştiğinde ─────────────────────────────────────────────────────
function script_update(settings)
	source_name          = obs.obs_data_get_string(settings, "source")
	set_time_str         = obs.obs_data_get_string(settings, "set_time_val")
	first_half_end_str   = obs.obs_data_get_string(settings, "first_half_end")
	second_half_end_str  = obs.obs_data_get_string(settings, "second_half_end")

	-- Yarı sürelerini anında güncelle
	apply_half_times()

	if cur_time == 0 and not timer_active then
		update_text_source("00:00")
	end
end

-- ── Script Yüklendiğinde ─────────────────────────────────────────────────────
function script_load(settings)
	hotkey_id_action = obs.obs_hotkey_register_frontend(
		"match_timer_action",
		"[Maç Timer] BAŞLAT / PAUSE / DEVAM",
		function(pressed) if pressed then on_action_pressed() end end)

	hotkey_id_reset = obs.obs_hotkey_register_frontend(
		"match_timer_reset",
		"[Maç Timer] RESET (00:00)",
		function(pressed) if pressed then on_reset_pressed() end end)

	hotkey_id_set = obs.obs_hotkey_register_frontend(
		"match_timer_set",
		"[Maç Timer] SET TIME Uygula",
		function(pressed) if pressed then parse_and_set_time(set_time_str) end end)

	obs.script_log(obs.LOG_INFO, "[Maç Timer] Script hazır! v2.0 (TR)")
	update_text_source("00:00")
end
