enum LK_MODE { Title, Select, Play, Pause, Boon, Dead, Won, Journal, Contract, Lantern }
enum LK_ROOM { Landing, Fight, Cache, Shop, Shrine, Boss, Gauntlet, Relic, Forge, SparkShrine, Armory, SupplyPost, TemperRelay, Duel, Passage }
enum LK_LOOT { Coin, Energy, Heart, Weapon }
enum LK_ENEMY {
    Skulk, Spitter, Charger, Wisp, Boss, Sentry, Leech, Bruiser, Harpoon, Prism, Monk,
    Bulwark, BroodHusk, Bellkeeper, Cauteriser, Threadbinder, Fractureling, FurnaceAnchor
}
// Checkpoints store encounter IDs. Append new types here.
enum LK_FIGHT {
    Ambush, Crossfire, EliteHunt, Rupture, Swarm, ShieldLine, BroodNest, TwinSeals,
    RelayGuard, HeatWorks, ThreadedCrossing, ShatteredColonnade, FloodPulse,
    IndexGuard, Scriptorium, SealedStacks, ScribeEscort, TabletWatch, BrokenAlphabet,
    IntakeWatch, Backwash, SluiceCrew, Spillway, PumpGuard, FloodedForge
}

#macro C_INK $1B1015
#macro C_DEEP $2B191E
#macro C_PANEL $39282C
#macro C_EDGE $574042
#macro C_PAPER $C8E7F5
#macro C_MUTED $AC9D9E
#macro C_GOLD $70C5F4
#macro C_TEAL $B7D567
#macro C_MINT $A9EBAD
#macro C_PINK $7682F4
#macro C_LILAC $E4B39E
#macro C_BLUE $F0BC75
#macro KEEP_LEFT 48
#macro KEEP_RIGHT 432
#macro KEEP_TOP 59
#macro KEEP_BOTTOM 227
#macro KEEP_MID_Y 143
#macro LK_BOSS_INTRO 90
#macro LK_VERSION "1.19.0+dev"

function lk_input() {
    pad = -1;
    for (var _i = 0; _i < gamepad_get_device_count(); _i++) {
        if (gamepad_is_connected(_i)) { pad = _i; break; }
    }
    var _pad = pad >= 0;
    accept_pressed = keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)
        || (_pad && gamepad_button_check_pressed(pad, gp_face1));
    back_pressed = keyboard_check_pressed(vk_escape)
        || (_pad && gamepad_button_check_pressed(pad, gp_start));
    menu_left = keyboard_check_pressed(vk_left) || keyboard_check_pressed(ord("A"))
        || (_pad && gamepad_button_check_pressed(pad, gp_padl));
    menu_right = keyboard_check_pressed(vk_right) || keyboard_check_pressed(ord("D"))
        || (_pad && gamepad_button_check_pressed(pad, gp_padr));
    menu_up = keyboard_check_pressed(vk_up) || keyboard_check_pressed(ord("W"))
        || (_pad && gamepad_button_check_pressed(pad, gp_padu));
    menu_down = keyboard_check_pressed(vk_down) || keyboard_check_pressed(ord("S"))
        || (_pad && gamepad_button_check_pressed(pad, gp_padd));
    menu_vert = menu_up || menu_down;
    move_x = keyboard_check(ord("D")) + keyboard_check(vk_right) - keyboard_check(ord("A")) - keyboard_check(vk_left);
    move_y = keyboard_check(ord("S")) + keyboard_check(vk_down) - keyboard_check(ord("W")) - keyboard_check(vk_up);
    aim_x = 0;
    aim_y = 0;
    if (_pad) {
        move_x += gamepad_axis_value(pad, gp_axislh);
        move_y += gamepad_axis_value(pad, gp_axislv);
        move_x += gamepad_button_check(pad, gp_padr) - gamepad_button_check(pad, gp_padl);
        move_y += gamepad_button_check(pad, gp_padd) - gamepad_button_check(pad, gp_padu);
        aim_x = gamepad_axis_value(pad, gp_axisrh);
        aim_y = gamepad_axis_value(pad, gp_axisrv);
    }
    var _speed = point_distance(0, 0, move_x, move_y);
    if (_speed < 0.20) { move_x = 0; move_y = 0; }
    if (_speed > 1) { move_x /= _speed; move_y /= _speed; }
    if (!mouse_check_button(mb_left)) pointer_fire_blocked = false;
    if (pointer_fire_blocked) pointer_fire = false;
    manual_fire = pointer_fire || point_distance(0, 0, aim_x, aim_y) > 0.28;
    auto_fire_held = keyboard_check(vk_space)
        || (_pad && (gamepad_button_check(pad, gp_shoulderr) || gamepad_button_check(pad, gp_shoulderrb)));
    if (!auto_fire_held) auto_fire_blocked = false;
    explicit_fire_held = pointer_fire || auto_fire_held;
    fire_held = explicit_fire_held || manual_fire;
    if (fire_release_required) {
        fire_release_required = fire_held;
        fire_held = false;
        explicit_fire_held = false;
    }
    skill_pressed = keyboard_check_pressed(ord("Q")) || (_pad && gamepad_button_check_pressed(pad, gp_shoulderl));
    step_pressed = keyboard_check_pressed(vk_shift) || (pointer_inside && mouse_check_button_pressed(mb_right)) || (_pad && gamepad_button_check_pressed(pad, gp_face2));
    interact_pressed = keyboard_check_pressed(ord("E")) || (_pad && gamepad_button_check_pressed(pad, gp_face1));
    swap_pressed = keyboard_check_pressed(vk_tab) || (pointer_inside && (mouse_wheel_up() || mouse_wheel_down()))
        || (_pad && gamepad_button_check_pressed(pad, gp_face3));
}

function lk_save() {
    ini_open("lantern_keep.ini");
    ini_write_real("runs", "best_depth", best_floor);
    ini_write_real("runs", "expanded_wins", wins);
    ini_write_real("settings", "muted", muted);
    ini_write_real("settings", "music_level", music_level);
    ini_write_real("settings", "sfx_level", sfx_level);
    ini_write_real("settings", "tour", tour_next_run);
    ini_write_real("settings", "tour_skipped_seed", tour_skipped_seed);
    ini_write_real("runs", "started", runs_started);
    ini_write_real("runs", "delves_started", delves_started);
    ini_write_real("runs", "archived_kills", total_kills);
    ini_write_real("daily", "date", daily_record_date);
    ini_write_real("daily", "depth", daily_record_depth);
    for (var _i = 0; _i < array_length(contract_best); _i++) {
        ini_write_real("contracts", string(_i), contract_best[_i]);
    }
    for (var _i = 0; _i < array_length(weapon_found); _i++) {
        if (weapon_found[_i]) ini_write_real("armory", string(_i), 1);
    }
    for (var _i = 0; _i < array_length(relic_found); _i++) {
        if (relic_found[_i]) ini_write_real("relics", string(_i), 1);
    }
    for (var _i = 0; _i < array_length(discoveries); _i++) {
        if (discoveries[_i]) ini_write_real("discoveries", string(_i), 1);
    }
    ini_close();
}

function lk_sound(_sound, _pitch = 1) {
    if (muted || sfx_level == 0) return;
    // Instance gain multiplies each sound resource's own mix level.
    var _gain = sfx_level * .25;
    var _priority = 2;
    if (_sound == snd_hurt || _sound == snd_breach || _sound == snd_catch || _sound == snd_charge) {
        _priority = 4;
        mix_recover = max(mix_recover, _sound == snd_charge ? 10 : 17);
    }
    if (_sound == snd_fire) {
        shot_voice = (shot_voice + 1) mod 3;
        if (shot_voice == 1) _sound = snd_flint;
        _gain *= .46;
    } else if (_sound == snd_ratchet) {
        _gain *= .74;
    } else if (_sound == snd_charge || _sound == snd_gate) {
        _gain *= .70;
    } else if (_sound == snd_clear || _sound == snd_wick || _sound == snd_pick && _pitch != 1.32) {
        _gain *= .67;
    } else if (_sound == snd_blade) {
        _gain *= .50;
    } else if (_sound == snd_heavy || _sound == snd_blast) {
        if (tick - sfx_heavy_at < 3) return;
        sfx_heavy_at = tick;
        _gain *= .58;
    } else if (_sound == snd_zap) {
        if (tick - sfx_zap_at < 3) return;
        sfx_zap_at = tick;
        _gain *= .72;
    } else if (_sound == snd_hit) {
        if (tick - sfx_hit_at < 3) return;
        sfx_hit_at = tick;
        _gain *= .48;
    } else if (_sound == snd_kill) {
        if (tick - sfx_kill_at < 3) return;
        sfx_kill_at = tick;
        _gain *= .48;
    } else if (_sound == snd_pick && _pitch == 1.32) {
        // Only coins use this pitch. Never suppress a heart or weapon pickup.
        if (tick - sfx_coin_at < 4) return;
        sfx_coin_at = tick;
        _gain *= .32;
    }
    if (_priority == 2 && mix_recover > 0) _gain *= .76;
    var _instance = audio_play_sound(_sound, _priority, false, _gain);
    if (_instance != -1) audio_sound_pitch(_instance, _pitch);
}

function lk_furnace_air() {
    var _inside = mode == LK_MODE.Play || mode == LK_MODE.Pause || mode == LK_MODE.Boon || mode == LK_MODE.Lantern;
    if (!_inside || muted || sfx_level == 0) {
        if (air_voice != -1) audio_stop_sound(air_voice);
        air_voice = -1;
        air_gain = 0;
        return;
    }
    if (air_voice == -1 || !audio_is_playing(air_voice)) {
        air_voice = audio_play_sound(snd_draught, 1, true, 0);
        air_gain = 0;
    }
    var _level = mode != LK_MODE.Play ? .12 : (cell.clear ? .72 : .25);
    var _target = _level * sfx_level * .25 * (floor_no == 1 || floor_no == 4 ? 1 : .70);
    if (air_voice != -1 && air_gain != _target) {
        air_gain = _target;
        audio_sound_gain(air_voice, air_gain, 450);
    }
}

function lk_guardian_music() {
    switch (lk_guardian_id(cell)) {
        case LK_GUARDIAN.Indexer: return snd_indexer;
        case LK_GUARDIAN.Matron: return snd_matron;
        case LK_GUARDIAN.Split: return snd_split;
        case LK_GUARDIAN.Sluice: return snd_sluice;
    }
    if (floor_no == 4) {
        return [snd_boss_crown, snd_anchors, snd_overload][crown_score];
    }
    return [snd_mossjaw, snd_rootbound, snd_ram, snd_bell_forge, snd_harrow, snd_regent, snd_eel][depth_no];
}

function lk_music() {
    // Pause and reward overlays stay in the run. Journal and keeper selection
    // stay on the current title track, even when the player backs out.
    var _duck = mode == LK_MODE.Pause || mode == LK_MODE.Boon || mode == LK_MODE.Lantern;
    var _playing = mode == LK_MODE.Play || _duck;
    if (title_in_run && !_playing) {
        title_index = (title_index + 1) mod array_length(title_tracks);
        ini_open("lantern_keep.ini");
        ini_write_real("settings", "next_title", (title_index + 1) mod array_length(title_tracks));
        ini_close();
    }
    title_in_run = _playing;
    lk_furnace_air();
    mix_recover = max(0, mix_recover - 1);
    if (muted) {
        for (var _i = 0; _i < array_length(music_voices); _i++) {
            var _voice = music_voices[_i];
            audio_stop_sound(_voice.id);
            if (_voice.layer_id != -1) audio_stop_sound(_voice.layer_id);
        }
        if (array_length(music_voices) > 0) music_voices = [];
        music_fade_in = 0;
        return;
    }

    var _track = title_tracks[title_index];
    var _layer = -1;
    var _combat = false;
    var _guardian = false;
    if (_playing) {
        _guardian = cell.kind == LK_ROOM.Boss && !cell.clear;
        if (_guardian) {
            _track = lk_guardian_music();
        } else {
            _track = music_tracks[floor_no];
            _layer = music_layers[floor_no];
            _combat = !cell.clear;
        }
    }
    var _seconds = clamp(delta_time * .000001, 0, .05);
    var _volume = _duck ? .31 : (mix_recover > 0 ? .50 : (_guardian ? .81 : .68));
    music_gain += clamp(_volume - music_gain, -_seconds * 1.3, _seconds * 1.3);
    var _step = _seconds / (_track == snd_anchors || _track == snd_overload ? .65 : 1.8);
    music_fade_in = min(1, music_fade_in + _step);
    var _power = 0;
    var _found = false;
    for (var _i = array_length(music_voices) - 1; _i >= 0; _i--) {
        var _voice = music_voices[_i];
        var _current = _voice.track == _track;
        _voice.fade = clamp(_voice.fade + (_current ? _step : -_step), 0, 1);
        if ((!_current && _voice.fade == 0) || !audio_is_playing(_voice.id)
            || (_voice.layer_id != -1 && !audio_is_playing(_voice.layer_id))) {
            audio_stop_sound(_voice.id);
            if (_voice.layer_id != -1) audio_stop_sound(_voice.layer_id);
            array_delete(music_voices, _i, 1);
            continue;
        }
        if (_voice.layer_id != -1) {
            _voice.intensity = clamp(_voice.intensity + (_current && _combat ? 2 : -1) * _seconds, 0, 1);
        }
        _found = _found || _current;
        _voice.gain = dsin(_voice.fade * 90);
        _power += sqr(_voice.gain);
    }
    if (!_found) {
        // Start both loops together, even in safe rooms. Protect the pair above SFX.
        var _instance = audio_play_sound(_track, 5, true, 0);
        var _layer_id = _layer == -1 ? -1 : audio_play_sound(_layer, 5, true, 0);
        if (_instance == -1 || (_layer != -1 && _layer_id == -1)) {
            if (_instance != -1) audio_stop_sound(_instance);
            if (_layer_id != -1) audio_stop_sound(_layer_id);
        } else {
            array_push(music_voices, {id: _instance, track: _track, fade: 0, gain: 0, applied: 0,
                layer_id: _layer_id, intensity: 0, layer_applied: 0});
        }
    }
    // Crossfade whole scores, not individual stems. A silent layer costs no headroom.
    var _mix = music_level * .25 * music_gain * dsin(music_fade_in * 90) / sqrt(max(.0001, _power));
    for (var _i = 0; _i < array_length(music_voices); _i++) {
        var _voice = music_voices[_i];
        var _gain = _voice.gain * _mix;
        if (_voice.layer_id != -1) {
            var _pulse = sqr(_voice.intensity) * (3 - 2 * _voice.intensity);
            var _layer_gain = _gain * _pulse;
            if (_layer_gain != _voice.layer_applied) {
                audio_sound_gain(_voice.layer_id, _layer_gain, 22);
                _voice.layer_applied = _layer_gain;
            }
            _gain *= 1 - .1 * _pulse;
        }
        if (_gain != _voice.applied) {
            audio_sound_gain(_voice.id, _gain, 22);
            _voice.applied = _gain;
        }
    }
}

function lk_end_run(_cause = "") {
    mode = _cause == "" ? LK_MODE.Won : LK_MODE.Dead;
    defeat_cause = _cause;
    recap_ready_at = tick + 24;
    if (mode == LK_MODE.Won) wins += 1;
    total_kills += kills;
    lk_save();
    lk_discard_checkpoint();
}

function lk_recap_hover(_index) {
    var _left = 48 + 130 * _index;
    return pointer_inside && point_in_rectangle(pointer_x, pointer_y, _left, 225, _left + 124, 249);
}

function lk_recap_input() {
    // Let the final attack settle. Space is fire, not a recap confirmation.
    if (tick < recap_ready_at) return;
    if (keyboard_check_pressed(ord("R")) || (pad >= 0 && gamepad_button_check_pressed(pad, gp_face4))
        || (pointer_click && lk_recap_hover(0))) {
        lk_begin_run(true);
    } else if (keyboard_check_pressed(vk_enter) || (pad >= 0 && gamepad_button_check_pressed(pad, gp_face1))
        || (pointer_click && lk_recap_hover(1))) {
        mode = LK_MODE.Select;
    } else if (back_pressed || (pointer_click && lk_recap_hover(2))) {
        mode = LK_MODE.Title;
    } else return;
    lk_sound(snd_click);
}

function lk_begin_run(_retry = false) {
    var _hero = heroes[hero_id];
    var _arms = lk_keeper_arms(hero_id, use_alt_loadout);
    var _challenge = _retry ? player.challenge : lk_modifier_choice(chosen_contract, chosen_modifier);
    fire_release_required = fire_held;
    tour_skipped_seed = -1;
    player = {
        px: 240, py: 155, hp: _hero.hp, max_hp: _hero.hp,
        armor: _hero.armor, max_armor: _hero.armor, energy: 100, max_energy: 100,
        regen: 0, hurt: 0, ward: 0, breaker_echo_radius: 0, fire_wait: 0, kick: 0, facing: 1, aim: 0, moving: false,
        skill_wait: 0, skill_time: 0, guard: 0, skill_anim: 0, target: undefined, dash_time: 0, dash_x: 0, dash_y: 0,
        arms: [_arms[0], _arms[1]], alt_kit: _arms[0] != _hero.arms[0], slot: 0, coins: 0, lantern: -1,
        shots_returned: 0, lantern_uses: 0, bond: LK_BOND.None,
        damage_scale: 1, haste: 1, move_pace: _hero.speed,
        relics: array_create(array_length(relic_catalog), 0), knot_spent: false,
        temper: [0, 0], boons: [], tide: 0, fury: 0, traits: [false, false, false],
        charged_shot: false, fire_number: 0, pilgrim_stage: 0,
        tour: {enabled: tour_next_run, seen: 0},
        challenge: _challenge
    };
    lk_armory_restore();
    lk_contract_setup(_retry);
    runs_started += 1;
    if (run_contract == LK_CONTRACT.Delve) delves_started += 1;
    weapon_found[_arms[0]] = true;
    weapon_found[_arms[1]] = true;
    choose_relic = false;
    depth_no = 0;
    floor_no = 0;
    rooms_cleared = 0;
    kills = 0;
    world_tick = 0;
    mode = LK_MODE.Play;
    lk_start_floor();
}

function lk_new_room(_gx, _gy, _kind) {
    return {gx: _gx, gy: _gy, kind: _kind, exits: [-1,-1,-1,-1], visited: false,
        clear: _kind != LK_ROOM.Fight && _kind != LK_ROOM.Boss && _kind != LK_ROOM.Gauntlet && _kind != LK_ROOM.Duel,
        layout: irandom_range(0, 9), seed: irandom_range(20, 9000), props: [], loot: [],
        opened: false, bought: [false, false, false], stock: lk_weapon_stock(_kind == LK_ROOM.Shop ? LK_STOCK.Shop : LK_STOCK.Cache),
        stock_temper: depth_no >= 3 ? irandom_range(1, clamp(floor(depth_no / 2), 1, 3)) : 0,
        encounter: LK_FIGHT.Ambush,
        shrine_used: false};
}

function lk_find_room(_gx, _gy) {
    for (var _i = 0; _i < array_length(dungeon); _i++) {
        if (dungeon[_i].gx == _gx && dungeon[_i].gy == _gy) return _i;
    }
    return -1;
}

function lk_link_room(_from, _kind, _preferred = -1, _exact = false) {
    var _dx = [1, 0, -1, 0];
    var _dy = [0, 1, 0, -1];
    var _parent = dungeon[_from];
    var _start = _preferred >= 0 ? _preferred : irandom(3);
    for (var _i = 0; _i < (_exact ? 1 : 4); _i++) {
        var _dir = (_start + _i) mod 4;
        var _gx = _parent.gx + _dx[_dir];
        var _gy = _parent.gy + _dy[_dir];
        if (lk_find_room(_gx, _gy) != -1) continue;
        var _next = array_length(dungeon);
        var _cell = lk_new_room(_gx, _gy, _kind);
        _parent.exits[_dir] = _next;
        _cell.exits[(_dir + 2) mod 4] = _from;
        array_push(dungeon, _cell);
        return _next;
    }
    return -1;
}

function lk_stage_fights() {
    if (!lk_standard_contract()) return 3 + min(depth_no, 5);
    return [3, 4, 4, 4, 4, 5, 5, 5][depth_no];
}

function lk_stage_biome(_stage) {
    return _stage < 6 ? floor(_stage / 2) : _stage - 3;
}

function lk_build_stage_route() {
    dungeon = [lk_new_room(0, 0, LK_ROOM.Landing)];
    var _forward = irandom(3);
    var _side = (_forward + (irandom(1) == 0 ? 1 : 3)) mod 4;
    var _station = lk_stage_waystation();
    var _length = lk_stage_fights() + (_station >= 0);
    // Keep the first three rooms free for the fork and the inscription trail.
    var _station_index = _station >= 0 ? irandom_range(4, _length) : -1;
    for (var _i = 1; _i <= _length; _i++) {
        lk_link_room(_i - 1, _i == _station_index ? _station : LK_ROOM.Fight, _forward, true);
    }
    var _boss = lk_link_room(_length, LK_ROOM.Boss, _forward, true);
    lk_build_route_choices(_forward, _side);
    var _branches = [LK_ROOM.Shrine, LK_ROOM.Cache, LK_ROOM.Shop];
    if (!lk_has_modifier(LK_OMEN.Frugal) || depth_no mod 2 == 0) array_push(_branches, LK_ROOM.Forge);
    if (depth_no == 0) array_push(_branches, LK_ROOM.Gauntlet);
    else array_push(_branches, LK_ROOM.SparkShrine);
    for (var _j = 0; _j < array_length(_branches); _j++) {
        var _start = irandom(_length);
        for (var _i = 0; _i <= _length; _i++) {
            if (lk_link_room((_start + _i) mod (_length + 1), _branches[_j]) >= 0) break;
        }
    }
    lk_assign_guardian(dungeon[_boss]);
    // Only original reward rooms can lead to a second one. Trial relics stay behind their trial.
    var _original_rooms = array_length(dungeon);
    for (var _i = 0; _i < _original_rooms; _i++) {
        var _kind = dungeon[_i].kind;
        if ((lk_is_shrine(_kind) || _kind == LK_ROOM.Relic) && irandom(1) == 0) lk_link_room(_i, _kind);
    }
}

function lk_build_stage_map() {
    lk_build_stage_route();
    lk_deal_encounters();
}

function lk_start_floor() {
    var _progress = lk_route_progress();
    if (_progress.stage != depth_no) _progress.variant = 0;
    floor_no = lk_stage_biome(depth_no);
    if (run_contract == LK_CONTRACT.Daily) random_set_seed(run_seed + depth_no * 8731);
    lk_build_stage_map();
    lk_contract_record();
    lk_save();
    lk_enter_room(0, -1);
    if (_progress.variant > 0) lk_discover(3 + _progress.variant);
    lk_save_checkpoint();
}

function lk_add_prop(_cell, _x, _y, _kind) {
    array_push(_cell.props, {px: _x, py: _y, kind: _kind, radius: _kind == 1 ? 11 : 8,
        hp: _kind == 1 ? -1 : 2, alive: true});
}

function lk_furnish(_cell) {
    if (_cell.kind == LK_ROOM.Boss) {
        if (lk_furnish_guardian(_cell)) return;
        if (floor_no == 4) {
            lk_add_prop(_cell, 161, 112, 1);
            lk_add_prop(_cell, 319, 174, 1);
        } else {
            lk_add_prop(_cell, 116, 142, 1);
            lk_add_prop(_cell, 364, 142, 1);
        }
        return;
    }
    if (_cell.kind == LK_ROOM.Duel) {
        lk_add_prop(_cell, 162, 160, 1);
        lk_add_prop(_cell, 318, 124, 1);
        return;
    }
    if (_cell.kind != LK_ROOM.Fight && _cell.kind != LK_ROOM.Gauntlet) return;
    if (lk_furnish_objective_room(_cell)) return;
    if (_cell.encounter == LK_FIGHT.EliteHunt) {
        lk_add_prop(_cell, 115, 99, 1);
        lk_add_prop(_cell, 365, 99, 1);
        lk_add_prop(_cell, 115, 190, 1);
        lk_add_prop(_cell, 365, 190, 1);
        return;
    }
    if (_cell.encounter == LK_FIGHT.Rupture) {
        var _stagger = _cell.seed mod 2 * 17;
        for (var _i = 0; _i < 3; _i++) {
            lk_add_prop(_cell, 143 + _i * 22, 119 - _stagger, 1);
            lk_add_prop(_cell, 337 - _i * 22, 167 + _stagger, 1);
        }
        return;
    }
    switch (_cell.layout) {
        case 0:
            lk_add_prop(_cell, 156, 105, 1);
            lk_add_prop(_cell, 324, 185, 1);
            lk_add_prop(_cell, 179, 112, 0);
            lk_add_prop(_cell, 303, 177, 2);
            break;
        case 1:
            lk_add_prop(_cell, 124, 185, 0);
            lk_add_prop(_cell, 141, 185, 2);
            lk_add_prop(_cell, 354, 103, 0);
            lk_add_prop(_cell, 372, 108, 2);
            break;
        case 2:
            lk_add_prop(_cell, 168, 97, 1);
            lk_add_prop(_cell, 315, 97, 1);
            lk_add_prop(_cell, 168, 191, 1);
            lk_add_prop(_cell, 315, 191, 1);
            lk_add_prop(_cell, 240, 143, 2);
            break;
        case 3:
            lk_add_prop(_cell, 225, 142, 2);
            lk_add_prop(_cell, 242, 142, 0);
            lk_add_prop(_cell, 259, 142, 2);
            lk_add_prop(_cell, 242, 160, 0);
            break;
        case 4:
            lk_add_prop(_cell, 112, 94, 2);
            lk_add_prop(_cell, 368, 193, 2);
            lk_add_prop(_cell, 207, 109, 1);
            lk_add_prop(_cell, 272, 176, 1);
            break;
        case 5:
            lk_add_prop(_cell, 126, 145, 1);
            lk_add_prop(_cell, 352, 145, 1);
            lk_add_prop(_cell, 142, 149, 0);
            lk_add_prop(_cell, 336, 149, 0);
            break;
        case 6:
            for (var _i = 0; _i < 3; _i++) {
                lk_add_prop(_cell, 152 + _i * 14, 98 + _i * 16, 1);
                lk_add_prop(_cell, 328 - _i * 14, 190 - _i * 16, 1);
            }
            break;
        case 7:
            lk_add_prop(_cell, 230, 109, 1);
            lk_add_prop(_cell, 250, 179, 1);
            lk_add_prop(_cell, 119, 173, 2);
            lk_add_prop(_cell, 361, 111, 2);
            break;
        case 8:
            for (var _i = 0; _i < 4; _i++) {
                lk_add_prop(_cell, 98 + _i * 17, 105, _i mod 3);
                lk_add_prop(_cell, 382 - _i * 17, 186, _i mod 3);
            }
            break;
        case 9:
            lk_add_prop(_cell, 204, 128, 1);
            lk_add_prop(_cell, 276, 159, 1);
            lk_add_prop(_cell, 216, 151, 0);
            lk_add_prop(_cell, 264, 134, 2);
            break;
    }
}

function lk_enter_room(_index, _entry) {
    cell_index = _index;
    cell = dungeon[_index];
    keeper_dx = 0;
    keeper_dy = 0;
    enemies = [];
    shots = [];
    fields = [];
    low_light_spent = false;
    lk_armory_restore();
    particles = [];
    floaters = [];
    wave = 0;
    wave_count = cell.kind == LK_ROOM.Boss || cell.kind == LK_ROOM.Duel ? 1 : (cell.kind == LK_ROOM.Gauntlet ? 3
        : ((depth_no > 0 || _index mod 3 != 1) ? 2 : 1));
    if (cell.kind == LK_ROOM.Fight && (lk_route_role(cell) == LK_ROUTE_ROOM.Low
        || cell.encounter == LK_FIGHT.EliteHunt || cell.encounter == LK_FIGHT.Swarm
        || cell.encounter >= LK_FIGHT.ShieldLine)) wave_count = 1;
    if (lk_moss_reinforcements()) wave_count = 2;
    lk_reset_room_objective();
    hazard_wait = lk_rupture_room() ? 108 + cell.seed mod 36 : 145 + cell.seed mod 68;
    if (cell.kind == LK_ROOM.Fight && cell.encounter == LK_FIGHT.FloodPulse) hazard_wait = 78;
    if (lk_volley_room()) hazard_wait = 85 + cell.seed mod 32;
    hazard_side = cell.seed mod 2;
    hazard_event = 0;
    wall_volley = undefined;
    wave_wait = -1;
    shaking = 0;
    hit_stop = 0;
    buffered_skill = false;
    buffered_step = false;
    buffered_swap = false;
    buffered_interact = false;
    charge_sound_at = -30;
    flash_screen = 0;
    room_fade = 13;
    door_cooldown = 19;
    player.px = 240;
    player.py = 183;
    player.dash_time = 0;
    step_left = 0;
    step_wait = 0;
    step_caught = 0;
    return_flash_until = 0;
    step_angle = 0;
    player.tide = 0;
    player.target = undefined;
    player.hurt = max(22, player.hurt);
    armor_repair_span = LK_ARMOR_FIRST_REPAIR;
    if (!cell.clear && player.armor < player.max_armor && lk_combat_armor_enabled()) {
        lk_armor_timer(LK_ARMOR_FIRST_REPAIR);
    }
    switch (_entry) {
        case 0: player.px = 403; player.py = KEEP_MID_Y; break;
        case 1: player.py = 205; break;
        case 2: player.px = 77; player.py = KEEP_MID_Y; break;
        case 3: player.py = 81; break;
    }
    lk_lantern_reset();
    if (!cell.visited) {
        if (!cell.clear && cell.kind == LK_ROOM.Fight && lk_boon_rank(LK_BOON.Pilgrim)
            && (!variable_struct_exists(player, "pilgrim_stage") || player.pilgrim_stage != lk_run_depth())) {
            player.pilgrim_stage = lk_run_depth();
            player.energy = min(player.max_energy, player.energy + 12);
        }
        cell.visited = true;
        lk_furnish(cell);
        if (depth_no > 0 && cell.kind == LK_ROOM.Landing) lk_unstable_roll();
    }
    banner = lk_room_name(cell.kind);
    lk_tour_enter();
    banner_time = 105;
    boss_intro = 0;
    guardian_started_at = world_tick;
    guardian_hits = 0;
    crown_score = 0;
    if (!cell.clear) {
        auto_fire_blocked = false;
        if (cell.kind == LK_ROOM.Boss) {
            boss_intro = LK_BOSS_INTRO;
            banner_time = 0;
            player.moving = false;
            lk_spawn_wave();
        } else {
            wave_wait = 30;
        }
    }
}

function lk_is_shrine(_kind) {
    return _kind == LK_ROOM.Shrine || _kind == LK_ROOM.SparkShrine;
}

function lk_room_name(_kind) {
    var _route = lk_route_room_name(cell);
    if (_route != "") return _route;
    switch (_kind) {
        case LK_ROOM.Landing: return lk_route_stage_name();
        case LK_ROOM.Fight: return ["AMBUSH", "CROSSFIRE", "ELITE HUNT", "RUPTURE", "SWARM",
            "SHIELD LINE", "BROOD NEST", "TWIN SEALS", "RELAY GUARD", "HEAT WORKS",
            "THREADED CROSSING", "SHATTERED COLONNADE", "FLOOD PULSE"][cell.encounter];
        case LK_ROOM.Cache: return "SUPPLY CACHE";
        case LK_ROOM.Shop: return "TINKER'S SHOP";
        case LK_ROOM.Shrine: return "SHRINE OF ASH";
        case LK_ROOM.SparkShrine: return "SHRINE OF SPARKS";
        case LK_ROOM.Gauntlet: return "GAUNTLET";
        case LK_ROOM.Relic: return "RELIQUARY";
        case LK_ROOM.Forge: return "TEMPER FORGE";
        case LK_ROOM.Armory: return "SALVAGE RACK";
        case LK_ROOM.SupplyPost: return "KEEPER'S STORES";
        case LK_ROOM.TemperRelay: return "TEMPER RELAY";
        case LK_ROOM.Duel: return "ELITE DUEL";
        case LK_ROOM.Boss: return lk_guardian_name(cell);
    }
    return "";
}

function lk_door_open(_dir) {
    return cell.clear && cell.exits[_dir] >= 0 && lk_route_door_available(_dir);
}

function lk_keep_bounds(_x, _y, _r, _through_doors) {
    if (_x - _r < KEEP_LEFT && !(_through_doors && lk_door_open(2) && abs(_y - KEEP_MID_Y) < 14)) return false;
    if (_x + _r > KEEP_RIGHT && !(_through_doors && lk_door_open(0) && abs(_y - KEEP_MID_Y) < 14)) return false;
    if (_y - _r < KEEP_TOP && !(_through_doors && lk_door_open(3) && abs(_x - 240) < 16)) return false;
    if (_y + _r > KEEP_BOTTOM && !(_through_doors && lk_door_open(1) && abs(_x - 240) < 16)) return false;
    return true;
}

function lk_prop_at(_x, _y, _r) {
    for (var _i = 0; _i < array_length(cell.props); _i++) {
        var _p = cell.props[_i];
        if (_p.alive && point_distance(_p.px, _p.py, _x, _y) < _p.radius + _r) return _p;
    }
    return undefined;
}

function lk_move(_body, _dx, _dy, _r, _player = false) {
    // A keeper loaded inside the stall from an older save can still walk out.
    if (cell.kind == LK_ROOM.Shop && !lk_shop_solid(_body.px, _body.py, _r)) {
        if (lk_shop_solid(_body.px + _dx, _body.py, _r)) _dx = 0;
        if (lk_shop_solid(_body.px + _dx, _body.py + _dy, _r)) _dy = 0;
    }
    _player = _player && door_cooldown <= 0;
    var _x = _body.px + _dx;
    var _y = _body.py + _dy;
    if (lk_keep_bounds(_x, _body.py, _r, _player) && is_undefined(lk_prop_at(_x, _body.py, _r))) _body.px = _x;
    if (lk_keep_bounds(_body.px, _y, _r, _player) && is_undefined(lk_prop_at(_body.px, _y, _r))) _body.py = _y;
}

function lk_door_assist() {
    // Only correct a straight outward walk. Leave wall-following and diagonals alone.
    if (door_cooldown > 0) return;
    if (move_y == 0 && move_x != 0 && abs(player.py - KEEP_MID_Y) <= 27) {
        var _near = move_x > 0 ? player.px >= KEEP_RIGHT - 15 : player.px <= KEEP_LEFT + 15;
        if (_near && lk_door_open(move_x > 0 ? 0 : 2)) {
            lk_move(player, 0, clamp(KEEP_MID_Y - player.py, -2, 2), 5, true);
        }
    } else if (move_x == 0 && move_y != 0 && abs(player.px - 240) <= 27) {
        var _near = move_y > 0 ? player.py >= KEEP_BOTTOM - 15 : player.py <= KEEP_TOP + 15;
        if (_near && lk_door_open(move_y > 0 ? 1 : 3)) {
            lk_move(player, clamp(240 - player.px, -2, 2), 0, 5, true);
        }
    }
}

function lk_check_door() {
    if (!cell.clear || door_cooldown > 0) return false;
    var _dir = -1;
    if (player.px >= KEEP_RIGHT + 6) _dir = 0;
    if (player.py >= KEEP_BOTTOM + 6) _dir = 1;
    if (player.px <= KEEP_LEFT - 6) _dir = 2;
    if (player.py <= KEEP_TOP - 8) _dir = 3;
    if (_dir == -1 || !lk_door_open(_dir)) return false;
    var _next = cell.exits[_dir];
    if (!dungeon[_next].clear) lk_save_checkpoint();
    lk_enter_room(_next, (_dir + 2) mod 4);
    if (cell.clear) lk_save_checkpoint();
    return true;
}

function lk_drop(_kind, _x, _y, _value, _temper = -1, _fit = LK_FIT.None) {
    if (_temper < 0) {
        _temper = 0;
        if (_kind == LK_LOOT.Weapon && depth_no >= 3) {
            _temper = clamp(floor((depth_no - 1) / 2), 1, 3);
            if (irandom(2) == 0) _temper = max(1, _temper - 1);
        }
    }
    var _loot = {kind: _kind, px: _x, py: _y, value: _value, temper: _temper, fit: _fit,
        wait: 16, phase: irandom(99), alive: true};
    array_push(cell.loot, _loot);
    return _loot;
}

#macro LK_STALL_X 109
#macro LK_STALL_Y 72
#macro LK_CASE_X 281
#macro LK_CASE_Y 115

function lk_shop_solid(_x, _y, _r) {
    return point_in_rectangle(_x, _y, LK_STALL_X + 10 - _r, LK_STALL_Y + 43 - _r, LK_STALL_X + 160 + _r, LK_STALL_Y + 79 + _r)
        || point_in_rectangle(_x, _y, LK_CASE_X + 4 - _r, LK_CASE_Y + 24 - _r, LK_CASE_X + (depth_no == 0 ? 51 : 99) + _r, LK_CASE_Y + 43 + _r);
}

function lk_shop_item(_i) {
    var _name = weapons[cell.stock].name + (cell.stock_temper > 0 ? " +" + string(cell.stock_temper) : "");
    var _names = ["TONIC", "ENERGY CELL", _name];
    var _prices = [5, 4, 10 + floor_no * 3 + cell.stock_temper * 2];
    return {px: LK_STALL_X + 30 + 52 * _i, py: LK_STALL_Y + 82, name: _names[_i], price: _prices[_i]};
}

function lk_shop_commission(_relic) {
    var _catalog = _relic ? relic_catalog : boons;
    var _sales = variable_struct_exists(cell, "commissions") ? cell.commissions : 0;
    var _price = (_relic ? 70 : 45) + 20 * _sales;
    var _offer = {kind: "commission", relic: _relic, id: -1, price: _price, tint: C_MUTED,
        px: LK_CASE_X + (_relic ? 77 : 27), py: LK_CASE_Y + 46, label: "ALL RANKS OWNED", detail: ""};
    // Browsing or reloading never rerolls stock. Skip rewards capped elsewhere in the run.
    var _count = array_length(_catalog);
    for (var _i = 0; _i < _count; _i++) {
        var _id = (cell.seed + 7 * _sales + _i) mod _count;
        var _item = _catalog[_id];
        var _rank = lk_reward_rank(_relic, _id);
        if (_rank >= _item.max_rank) continue;
        _offer.id = _id;
        _offer.tint = _item.tint;
        _offer.label = _item.name + (_rank > 0 ? " R" + string(_rank + 1) : "") + " / " + string(_price) + "G";
        _offer.detail = lk_reward_note(_item, _rank + 1);
        break;
    }
    return _offer;
}

function lk_interaction() {
    var _reach = 23;
    var _route = lk_route_nearby();
    if (!is_undefined(_route)) return _route;
    if (!cell.clear && wave > 0) {
        for (var _i = 0; _i < array_length(room_seals); _i++) {
            var _seal = room_seals[_i];
            if (!_seal.used && point_distance(player.px, player.py, _seal.px, _seal.py) < _reach) {
                return {kind: "seal", target: _seal, label: "CLOSE SEAL"};
            }
        }
    }
    var _near = undefined;
    var _distance = _reach;
    for (var _i = 0; _i < array_length(cell.loot); _i++) {
        var _loot = cell.loot[_i];
        if (!_loot.alive || _loot.kind != LK_LOOT.Weapon || _loot.wait > 0) continue;
        var _range = point_distance(player.px, player.py, _loot.px, _loot.py);
        if (_range < _distance) {
            _distance = _range;
            _near = lk_weapon_pickup(_loot);
        }
    }
    if (cell.kind == LK_ROOM.Cache && !cell.opened && point_distance(player.px, player.py, 240, 137) < _reach) {
        return {kind: "chest", label: "OPEN CHEST"};
    }
    if (cell.kind == LK_ROOM.Shop) {
        for (var _i = 0; _i < (depth_no > 0 ? 2 : 1); _i++) {
            var _offer = lk_shop_commission(_i == 1);
            if (point_distance(player.px, player.py, _offer.px, _offer.py) < _reach) return _offer;
        }
        for (var _i = 0; _i < 3; _i++) {
            var _item = lk_shop_item(_i);
            if (!cell.bought[_i] && point_distance(player.px, player.py, _item.px, _item.py) < _distance) {
                return {kind: "shop", index: _i, label: _item.name + " / " + string(_item.price) + "G",
                    detail: _i == 2 ? lk_weapon_details(cell.stock, cell.stock_temper, true) : ""};
            }
        }
    }
    if (lk_is_waystation(cell.kind) && !cell.opened) {
        for (var _i = 0; _i < 2; _i++) {
            var _offer = lk_waystation_offer(_i);
            if (point_distance(player.px, player.py, _offer.px, _offer.py) < _reach) return _offer;
        }
    }
    if (lk_is_shrine(cell.kind) && !cell.shrine_used && point_distance(player.px, player.py, 240, 137) < _reach) {
        return {kind: "shrine", label: cell.kind == LK_ROOM.SparkShrine ? "CHOOSE A SPARK BOON" : "CHOOSE A BOON"};
    }
    if (cell.kind == LK_ROOM.Relic && !cell.opened && point_distance(player.px, player.py, 240, 137) < _reach) {
        return {kind: "relic", label: "CLAIM A RELIC"};
    }
    if (cell.kind == LK_ROOM.Forge) {
        for (var _i = 0; _i < 3; _i++) {
            var _offer = lk_forge_offer(_i);
            if (point_distance(player.px, player.py, _offer.px, _offer.py) < _reach) return _offer;
        }
    }
    if (cell.kind == LK_ROOM.Boss && cell.clear && point_distance(player.px, player.py, 240, 113) < 25) {
        return {kind: "portal", label: depth_no != array_length(stage_names) - 1 ? "DESCEND" :
            (run_contract == LK_CONTRACT.Endless ? "DESCEND AGAIN" : "RESTORE THE LANTERN")};
    }
    return _near;
}

function lk_interact(_action) {
    if (is_undefined(_action)) return;
    var _sound = snd_pick;
    switch (_action.kind) {
        case "route":
            lk_route_interact(_action);
            return;
        case "seal":
            _action.target.used = true;
            seals_left -= 1;
            lk_ring(_action.target.px, _action.target.py, C_MINT, 30, 24);
            lk_sparks(_action.target.px, _action.target.py - 5, C_MINT, 12, 1.6);
            lk_sound(snd_gate, 1.2);
            return;
        case "weapon":
            var _loot = _action.target;
            var _old = player.arms[player.slot];
            var _temper = player.temper[player.slot];
            var _fit = player.attachments[player.slot];
            lk_equip_weapon(player.slot, _loot.value, _loot.temper,
                variable_struct_exists(_loot, "fit") ? _loot.fit : LK_FIT.None);
            if (variable_struct_exists(_loot, "choice") && _loot.choice) {
                // Honor a weapon pair already offered in a 1.7 checkpoint.
                if (variable_struct_exists(_loot, "lead_recipe") && !dungeon[2].clear) {
                    dungeon[2].hunt_weapon = fusion_recipes[_loot.lead_recipe][1];
                }
                lk_finish_choice(_loot);
            }
            _loot.value = _old;
            _loot.temper = _temper;
            _loot.fit = _fit;
            _loot.wait = 25;
            break;
        case "chest":
            cell.opened = true;
            _sound = snd_chest;
            var _weapon = lk_cache_partner();
            if (_weapon < 0) _weapon = lk_weapon_stock(LK_STOCK.Cache, cell.seed, player.arms[0], -1, player.arms[1]);
            var _other = lk_weapon_stock(LK_STOCK.Cache, cell.seed * 13, player.arms[0], lk_armory_group(_weapon), player.arms[1]);
            var _first_drop = lk_drop(LK_LOOT.Weapon, 182, 141, _weapon);
            var _second_drop = lk_drop(LK_LOOT.Weapon, 298, 141, _other);
            _first_drop.choice = true;
            _second_drop.choice = true;
            lk_drop(LK_LOOT.Energy, 259, 148, 20);
            lk_drop(LK_LOOT.Coin, 220, 149, 3);
            lk_sparks(240, 134, C_GOLD, 25, 2);
            break;
        case "commission":
            if (cell.kind != LK_ROOM.Shop || (_action.relic && depth_no == 0)) return;
            var _offer = lk_shop_commission(_action.relic);
            if (_offer.id < 0 || _offer.id != _action.id || _offer.price != _action.price) return;
            if (player.coins < _offer.price) {
                lk_floater(_offer.px, _offer.py - 14, "NEED " + string(_offer.price) + "G", C_PINK);
                return;
            }
            player.coins -= _offer.price;
            cell.commissions = variable_struct_exists(cell, "commissions") ? cell.commissions + 1 : 1;
            if (_offer.relic) lk_take_relic(_offer.id);
            else lk_take_boon(_offer.id);
            return;
        case "shop":
            var _index = _action.index;
            var _item = lk_shop_item(_index);
            if (player.coins < _item.price) {
                lk_floater(_item.px, _item.py - 12, "NEED " + string(_item.price) + "G", C_PINK);
                return;
            }
            if (_index == 0 && player.hp == player.max_hp || _index == 1 && player.energy == player.max_energy) {
                lk_floater(_item.px, _item.py - 12, "ALREADY FULL", C_MUTED);
                return;
            }
            player.coins -= _item.price;
            cell.bought[_index] = true;
            if (_index == 0) player.hp = min(player.max_hp, player.hp + 3);
            if (_index == 1) player.energy = min(player.max_energy, player.energy + 40);
            if (_index == 2) {
                lk_drop(LK_LOOT.Weapon, _item.px, _item.py + 13, player.arms[player.slot],
                    player.temper[player.slot], player.attachments[player.slot]);
                lk_equip_weapon(player.slot, cell.stock, cell.stock_temper);
            }
            break;
        case "shrine":
            boon_options = lk_shrine_pair();
            if (array_length(boon_options) == 0) {
                cell.shrine_used = true;
                lk_drop(LK_LOOT.Coin, 240, 137, 8);
                break;
            }
            choose_relic = false;
            selected = 0;
            mode = LK_MODE.Boon;
            break;
        case "relic":
            boon_options = lk_reward_choices(true);
            if (array_length(boon_options) == 0) {
                cell.opened = true;
                lk_drop(LK_LOOT.Coin, 240, 137, 8);
                break;
            }
            selected = 0;
            choose_relic = true;
            mode = LK_MODE.Boon;
            _sound = snd_relic;
            break;
        case "forge":
            if (!_action.usable) return;
            if (!lk_temper_changed()) return;
            _sound = snd_relic;
            break;
        case "fitting":
            if (!lk_claim_fit(_action.fit)) return;
            _sound = snd_relic;
            break;
        case "fusion":
            if (!lk_claim_fusion()) return;
            _sound = snd_relic;
            break;
        case "waystation":
            if (!lk_claim_waystation(_action.index)) return;
            break;
        case "portal":
            _sound = snd_portal;
            if (depth_no == array_length(stage_names) - 1 && run_contract != LK_CONTRACT.Endless) {
                lk_end_run();
            } else {
                depth_no += 1;
                if (depth_no >= array_length(stage_names)) {
                    depth_no = 0;
                    run_cycle += 1;
                }
                lk_portal_recover();
                lk_start_floor();
            }
            break;
    }
    lk_sound(_sound);
    if (mode == LK_MODE.Play && _action.kind != "portal") lk_save_checkpoint();
}

function lk_portal_recover() {
    player.energy = min(player.max_energy, player.energy + 30);
    if (run_contract != LK_CONTRACT.Iron) {
        player.hp = min(player.max_hp, player.hp + (run_contract == LK_CONTRACT.Delve ? 1 : 2));
    }
    player.armor = player.max_armor;
}

#macro LK_COAL_HEART_SCALE 1.20

function lk_take_boon(_boon) {
    if (lk_is_shrine(cell.kind)) cell.shrine_used = true;
    var _old_cooldown = lk_skill_cooldown();
    array_push(player.boons, _boon);
    switch (_boon) {
        case LK_BOON.Armor: player.max_armor += 1; player.armor = player.max_armor; break;
        case LK_BOON.Health: player.max_hp += 2; player.hp = min(player.max_hp, player.hp + 3); break;
        case LK_BOON.Damage: player.damage_scale *= LK_COAL_HEART_SCALE; break;
        case LK_BOON.Haste: player.haste *= 1.20; break;
        case LK_BOON.Energy: player.max_energy += 30; player.energy = player.max_energy; break;
        case LK_BOON.Speed: player.move_pace *= 1.15; break;
        case LK_BOON.Warm: player.traits[0] = true; break;
        case LK_BOON.Edge: player.traits[1] = true; break;
        case LK_BOON.Volley: player.traits[2] = true; break;
    }
    if (_boon == LK_BOON.StillWick) {
        player.skill_wait = round(player.skill_wait * lk_skill_cooldown() / _old_cooldown);
    }
    mode = LK_MODE.Play;
    lk_sparks(240, 127, boons[_boon].tint, 24, 2);
    lk_sound(snd_clear);
    lk_save_checkpoint();
}
