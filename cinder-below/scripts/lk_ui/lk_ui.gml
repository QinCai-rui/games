function lk_text(_label, _x, _y, _color = C_PAPER, _big = false) {
    var _step = _big ? 9 : 6;
    var _alpha = draw_get_alpha();
    _x = round(_x);
    _y = round(_y);
    for (var _i = 1; _i <= string_length(_label); _i++) {
        var _c = ord(string_char_at(_label, _i)) - 32;
        if (_c > 0 && _c < 96) {
            var _left = (_c mod 16) * 10;
            var _top = (floor(_c / 16) + (_big ? 6 : 0)) * 12;
            draw_sprite_part_ext(spr_font, 0, _left, _top, 10, 12, _x, _y, 1, 1, _color, _alpha);
        }
        _x += _step;
    }
}

function lk_text_center(_label, _x, _y, _color = C_PAPER, _big = false) {
    lk_text(_label, _x - string_length(_label) * (_big ? 9 : 6) * .5, _y, _color, _big);
}

function lk_text_right(_label, _x, _y, _color = C_PAPER) {
    lk_text(_label, _x - string_length(_label) * 6, _y, _color);
}

function lk_ornament(_x1, _y, _x2, _color) {
    lk_line(_x1 + 5, _y, _x2 - 5, _y, _color);
    lk_diamond(_x1, _y, 2, _color);
    lk_diamond(_x2, _y, 2, _color);
}

function lk_panel(_x1, _y1, _x2, _y2, _selected = false, _accent = C_GOLD) {
    lk_rect(_x1 + 2, _y1 + 3, _x2 + 2, _y2 + 3, C_INK);
    lk_rect(_x1, _y1, _x2, _y2, _selected ? $382933 : C_DEEP);
    lk_border(_x1, _y1, _x2, _y2, _selected ? _accent : C_EDGE);
    if (_selected) {
        lk_rect(_x1, _y1, _x1 + 5, _y1 + 1, _accent);
        lk_rect(_x2 - 5, _y2 - 1, _x2, _y2, _accent);
    }
}

function lk_button(_label, _x1, _yt, _x2, _hot) {
    var _yb = _yt + 24;
    lk_panel(_x1, _yt, _x2, _yb, _hot, C_GOLD);
    lk_text_center(_label, (_x1 + _x2) * .5, _yt + 6, _hot ? C_PAPER : C_MUTED);
    if (_hot) {
        lk_diamond(_x1 + 10, _yt + 12, 2, C_GOLD);
        lk_diamond(_x2 - 10, _yt + 12, 2, C_GOLD);
    }
}

function lk_draw_menu() {
    draw_sprite(spr_cover, 0, 0, 0);
    for (var _i = 0; _i < 21; _i++) {
        var _x = 271 + ((_i * 23 + floor(tick / (4 + _i mod 5))) mod 184);
        var _y = 62 + ((_i * 19 - floor(tick / 6) + 360000) mod 163);
        draw_set_alpha(.2 + .25 * abs(dsin(tick * 3 + _i * 25)));
        lk_rect(_x, _y, _x + (_i mod 4 == 0), _y, C_GOLD);
    }
    draw_set_alpha(1);
    if (mode == LK_MODE.Title) {
        lk_ornament(32, 43, 63, C_GOLD);
        draw_sprite(spr_wordmark, 0, 25, 47);
        lk_text("RELIGHT THE KEEP.", 32, 156, C_MUTED);
        if (checkpoint_available) {
            lk_button("CONTINUE RUN", 32, 181, 177, true);
            lk_button(pad >= 0 ? "X  NEW RUN" : "N  NEW RUN", 32, 209, 177, false);
        } else {
            lk_button("ENTER THE KEEP", 32, 181, 177, true);
            lk_text("ENTER OR CLICK TO BEGIN", 32, 213, C_MUTED);
        }
        gpu_set_blendmode(bm_add);
        lk_light(358, 168, 66, C_GOLD, .36 + dsin(tick * 5) * .07, 1.13);
        lk_light(267, 171, 26, C_GOLD, .25 + dsin(tick * 15) * .10);
        lk_light(434, 176, 26, C_GOLD, .28 + dsin(tick * 11) * .10);
        gpu_set_blendmode(bm_normal);
        lk_shadow(361, 194, 15);
        lk_actor(0, 0, 359, 193, 1, 2);
        lk_button(pad >= 0 ? "B  CONTRACTS" : "R  CONTRACTS", 337, 181, 447, true);
        lk_button("J  JOURNAL", 337, 209, 447, false);
        lk_ornament(32, 240, 448, C_EDGE);
        lk_text("M  " + (muted ? "UNMUTE" : "MUTE"), 32, 247, C_MUTED);
        lk_text("F11 FULLSCREEN", 128, 247, C_MUTED);
        lk_text("F10 " + (integer_scaling ? "INTEGER" : "FIT"), 232, 247, C_MUTED);
        if (best_floor > 0) lk_text_right("DEEPEST  " + string(best_floor) + " / " + string(array_length(stage_names)), 448, 247, C_MUTED);
        lk_text_right(LK_VERSION, 448, 258, C_MUTED);
        return;
    }

    draw_set_alpha(.78);
    lk_rect(0, 0, 479, 269, C_INK);
    draw_set_alpha(1);
    var _contract = contracts[chosen_contract];
    lk_ornament(95, 18, 185, C_EDGE);
    lk_text_center(_contract.name, 240, 12, _contract.tint);
    lk_ornament(295, 18, 385, C_EDGE);
    lk_text_center("CHOOSE A KEEPER", 240, 31, C_PAPER, true);
    if (hero_id == 0) {
        var _goal = "FELL MOSSJAW WITHOUT TAKING A HIT TO UNLOCK THE NAIL DRIVER KIT.";
        if (discoveries[LK_UNTOUCHED_ROOTS]) _goal = chosen_contract == LK_CONTRACT.Daily
            ? "NAIL DRIVER KIT UNLOCKED. DAILY USES THE ORIGINAL KIT." : "MOSSJAW MASTERY: NAIL DRIVER KIT UNLOCKED.";
        lk_text_center(_goal, 240, 51, C_GOLD);
    }
    for (var _i = 0; _i < array_length(heroes); _i++) {
        var _x = 36 + 103 * (_i mod 4);
        var _y = 70 + 64 * floor(_i / 4);
        var _hero = heroes[_i];
        var _active = _i == hero_id;
        lk_panel(_x, _y, _x + 99, _y + 59, _active, _hero.tint);
        lk_glow(_x + 17, _y + 29, 17, _hero.tint, _active ? .48 : .24);
        lk_shadow(_x + 16, _y + 47, 9);
        lk_hero_sprite(_i, _active && tick mod 80 > 71 ? 3 : 0, _x + 15, _y + 47, 1, 1.10);
        lk_text(_hero.name, _x + 32, _y + 8, _active ? C_PAPER : C_MUTED);
        lk_text(_hero.skill, _x + 32, _y + 21, _hero.tint);
        lk_text("HP" + string(_hero.hp) + "  ARM" + string(_hero.armor), _x + 32, _y + 34, C_MUTED);
        lk_text("PACE " + string_format(_hero.speed, 0, 1), _x + 32, _y + 46, C_MUTED);
    }
    var _keeper = heroes[hero_id];
    var _arms = lk_keeper_arms(hero_id, use_alt_loadout);
    lk_text_center(_keeper.note, 240, 199, C_PAPER);
    lk_text_center(weapons[_arms[0]].name + "  /  " + weapons[_arms[1]].name, 240, 211, C_MUTED);
    lk_text_center((pad >= 0 ? "Y" : "H") + (tour_next_run ? "  GUIDED TOUR ON" : "  GUIDED TOUR OFF"),
        240, 221, tour_next_run ? C_GOLD : C_MUTED);
    lk_button("DESCEND", 167, 232, 313, true);
    if (lk_keeper_has_alt_kit(hero_id)) {
        var _kit = use_alt_loadout ? "ORIGINAL KIT" : (hero_id == 0 ? "NAIL DRIVER" : "ALT KIT");
        lk_button((pad >= 0 ? "X " : "TAB ") + _kit, 321, 232, 445, true);
    }
    if (checkpoint_available) lk_text_center("STARTING OVER REPLACES YOUR SAVE", 240, 257, C_GOLD);
    lk_text(pad >= 0 ? "START BACK" : "ESC BACK", 36, 237, C_MUTED);
    lk_text(pad >= 0 ? "B CONTRACT" : "R CONTRACT", 36, 251, C_MUTED);
}

function lk_meter(_label, _x, _y, _width, _amount, _limit, _color, _segments, _refill = 0) {
    lk_text(_label, _x, _y - 4, _color);
    var _left = _x + 25;
    lk_rect(_left, _y, _left + _width, _y + 4, C_PANEL);
    if (_amount > 0) {
        lk_rect(_left, _y, _left + round(_width * clamp(_amount / _limit, 0, 1)), _y + 3, _color);
    }
    if (_segments) {
        for (var _i = 1; _i < _limit; _i++) {
            var _at = _left + round(_width * _i / _limit);
            lk_rect(_at, _y, _at, _y + 4, C_DEEP);
        }
    }
    if (_refill > 0 && _amount < _limit) {
        var _from = round(_width * _amount / _limit) + 1;
        var _to = round(_width * (_amount + 1) / _limit) - 1;
        var _fill = floor((_to - _from + 1) * _refill);
        if (_fill > 0) {
            lk_rect(_left + _from, _y + 3, _left + _from + _fill - 1, _y + 3, merge_color(C_PANEL, _color, .53));
        }
    }
}

function lk_map_visible_rooms() {
    var _visible = array_create(array_length(dungeon), false);
    for (var _i = 0; _i < array_length(dungeon); _i++) {
        var _room = dungeon[_i];
        if (!_room.visited && _i != cell_index) continue;
        _visible[_i] = true;
        for (var _dir = 0; _dir < 4; _dir++) {
            var _next = _room.exits[_dir];
            if (_next >= 0) _visible[_next] = true;
        }
    }
    return _visible;
}

function lk_map_bounds(_visible) {
    var _bounds = {left: cell.gx, right: cell.gx, top: cell.gy, bottom: cell.gy};
    for (var _i = 0; _i < array_length(dungeon); _i++) {
        if (!_visible[_i]) continue;
        var _room = dungeon[_i];
        _bounds.left = min(_bounds.left, _room.gx);
        _bounds.right = max(_bounds.right, _room.gx);
        _bounds.top = min(_bounds.top, _room.gy);
        _bounds.bottom = max(_bounds.bottom, _room.gy);
    }
    return _bounds;
}

function lk_map_pitch(_bounds, _width, _height) {
    return floor(min(_width / max(1, _bounds.right - _bounds.left),
        _height / max(1, _bounds.bottom - _bounds.top)));
}

function lk_minimap_layout() {
    // Keep the map inside the original top-right HUD space.
    var _left = 371;
    var _right = 469;
    var _top = 3;
    var _bottom = 28;
    var _padding = 3;
    var _width = _right - _left - _padding * 2;
    var _height = _bottom - _top - _padding * 2;
    var _visible = lk_map_visible_rooms();
    var _bounds = lk_map_bounds(_visible);
    var _pitch = lk_map_pitch(_bounds, _width, _height);
    // Focus on nearby rooms when the whole explored route would erase corridor gaps.
    var _minimum_pitch = 8;
    if (_pitch < _minimum_pitch) {
        var _columns = floor(_width / (2 * _minimum_pitch));
        var _rows = floor(_height / (2 * _minimum_pitch));
        for (var _i = 0; _i < array_length(dungeon); _i++) {
            var _room = dungeon[_i];
            _visible[_i] = _visible[_i] && abs(_room.gx - cell.gx) <= _columns && abs(_room.gy - cell.gy) <= _rows;
        }
        _bounds = lk_map_bounds(_visible);
        _pitch = lk_map_pitch(_bounds, _width, _height);
    }
    _pitch = min(10, _pitch);
    return {
        visible: _visible,
        pitch: _pitch,
        radius: floor(_pitch * .35),
        x: round((_left + _right - (_bounds.left + _bounds.right) * _pitch) * .5),
        y: round((_top + _bottom - (_bounds.top + _bounds.bottom) * _pitch) * .5)
    };
}

function lk_backtrack_room(_room) {
    // Safe rooms are clear before the first visit. Keep their destination names.
    return _room.clear && (_room.kind == LK_ROOM.Fight || _room.kind == LK_ROOM.Gauntlet
        || _room.kind == LK_ROOM.Duel);
}

function lk_map_room_color(_room) {
    if (lk_backtrack_room(_room) || _room.kind == LK_ROOM.Landing) return C_MUTED;
    if (_room.kind == LK_ROOM.Fight && _room.visited && !_room.clear) return C_PINK;
    return lk_route_room_color(_room);
}

function lk_minimap() {
    var _layout = lk_minimap_layout();
    for (var _i = 0; _i < array_length(dungeon); _i++) {
        if (!_layout.visible[_i]) continue;
        var _room = dungeon[_i];
        var _x = _layout.x + _room.gx * _layout.pitch;
        var _y = _layout.y + _room.gy * _layout.pitch;
        for (var _dir = 0; _dir < 4; _dir++) {
            var _next = _room.exits[_dir];
            if (_next <= _i || !_layout.visible[_next]) continue;
            var _target = dungeon[_next];
            var _locked = !lk_route_entry_available(_room) || !lk_route_entry_available(_target);
            var _active = _i == cell_index || _next == cell_index;
            var _tint = _locked ? C_GOLD : (_active ? C_TEAL : C_MUTED);
            var _tx = _layout.x + _target.gx * _layout.pitch;
            var _ty = _layout.y + _target.gy * _layout.pitch;
            lk_rect(min(_x, _tx), min(_y, _ty), max(_x, _tx) + (_x == _tx), max(_y, _ty) + (_y == _ty), _tint);
        }
    }
    for (var _i = 0; _i < array_length(dungeon); _i++) {
        if (!_layout.visible[_i]) continue;
        var _room = dungeon[_i];
        var _x = _layout.x + _room.gx * _layout.pitch;
        var _y = _layout.y + _room.gy * _layout.pitch;
        var _color = lk_map_room_color(_room);
        var _current = _i == cell_index;
        var _r = _layout.radius;
        lk_rect(_x - _r, _y - _r, _x + _r, _y + _r, _room.visited ? merge_color(C_DEEP, _color, .52) : C_INK);
        lk_border(_x - _r, _y - _r, _x + _r, _y + _r, _current ? C_TEAL : _color);
        if (_current) lk_diamond(_x, _y, _r - 1, C_PAPER);
    }
}

function lk_draw_hud() {
    lk_rect(0, 0, 479, 30, C_INK);
    lk_line(0, 30, 479, 30, C_EDGE);
    lk_meter("HP", 12, 5, 53, player.hp, player.max_hp, C_PINK, true);
    var _armor_refill = !cell.clear && lk_combat_armor_enabled()
        ? clamp(1 - player.regen / armor_repair_span, 0, 1) : 0;
    lk_meter("ARM", 12, 15, 53, player.armor, player.max_armor, C_TEAL, true, _armor_refill);
    var _mantle = lk_relic_rank(LK_RELIC.Mantle);
    if (_mantle > 0) {
        lk_text("WARD", 12, 20, C_GOLD);
        for (var _i = 0; _i < _mantle; _i++) lk_diamond(40 + _i * 8, 25, 3, _i < player.ward ? C_GOLD : C_EDGE);
    }
    lk_meter("EN", 102, 5, 41, player.energy, player.max_energy, C_BLUE, false);
    lk_loot_icon(LK_LOOT.Coin, 106, 15, 0);
    lk_text(string(player.coins), 115, 10, C_GOLD);
    if (lk_active_weapon() != player.arms[player.slot]) lk_text("LOW EN: PISTOL", 94, 20, C_PINK);
    var _boss_room = !cell.clear && cell.kind == LK_ROOM.Boss;
    var _hunt = !cell.clear && hunt_type != LK_HUNT.None;
    if (!_boss_room && !_hunt) lk_text_center(lk_route_stage_name(), 250, 3, C_PAPER, true);
    var _depth = run_contract == LK_CONTRACT.Endless ? "DEPTH " + string(lk_run_depth()) : "DEPTH "
        + string(depth_no + 1) + " / " + string(array_length(stage_names));
    if (_hunt) {
        lk_text_center(lk_hunt_label(hunt_type), 266, 2, C_GOLD);
        var _score = hunt_type == LK_HUNT.Captain ? "" : string(hunt_count) + "/3  ";
        lk_text_center(_score + "OR CLEAR THE ROOM", 266, 16, C_PAPER);
    } else if (!_boss_room) lk_text_center(_depth, 250, 19, C_MUTED);
    if (!_boss_room) lk_minimap();

    lk_rect(0, 246, 479, 269, C_INK);
    lk_line(0, 246, 479, 246, C_EDGE);
    var _relay = lk_relay_ready();
    for (var _i = 0; _i < 2; _i++) {
        var _x = 8 + _i * 105;
        var _w = weapons[player.arms[_i]];
        var _active = _i == player.slot;
        if (!_active && (_relay || relay_loaded || relay_flash_until > world_tick)) {
            var _fired = relay_flash_until > world_tick;
            var _pulse = _fired ? (relay_flash_until - world_tick) / 30 : .5 + .5 * dsin(world_tick * 10);
            var _move = lk_relay_name(player.arms[_relay ? _i : player.slot]);
            var _label = _relay ? (pad >= 0 ? "X " : "TAB ") + _move : _move + (_fired ? "!" : " READY");
            lk_rect(_x, 250, _x + 101, 266, merge_color(C_PANEL, C_GOLD, _pulse * (_fired ? .55 : .15)));
            lk_border(_x, 250, _x + 101, 266, C_GOLD);
            lk_diamond(_x + 10, 258, 3, C_GOLD);
            lk_text_center(_label, _x + 53, 252, _fired ? C_PAPER : C_GOLD);
            if (_relay) lk_rect(_x + 5, 264, _x + 5 + floor(91 * (relay_until - world_tick) / 120), 264, C_GOLD);
            continue;
        }
        lk_rect(_x, 250, _x + 101, 266, _active ? C_PANEL : C_DEEP);
        if (_active) lk_line(_x, 250, _x + 101, 250, _w.color);
        var _limit = lk_forged_charge_limit(player.arms[_i]);
        if (_active && _limit > 0 && variable_struct_exists(player, "forged_charge") && player.forged_charge > 0) {
            var _full = player.forged_charge >= _limit;
            lk_text_center(_full ? "RELEASE!" : "HOLD / RELEASE", _x + 51, 251, _full ? C_GOLD : C_PAPER);
            lk_rect(_x + 4, 263, _x + 4 + floor(93 * player.forged_charge / _limit), 264, _full ? C_GOLD : C_TEAL);
            continue;
        }
        lk_text(string(_i + 1), _x + 3, 253, _active ? _w.color : C_MUTED);
        var _name = string_length(_w.name) <= 14 ? _w.name : string_copy(_w.name, 1, 13) + ".";
        lk_text(_name, _x + 12, 252, _active ? C_PAPER : C_MUTED);
        if (player.attachments[_i] > 0) lk_rect(_x + 12, 263, _x + 20, 263, fittings[player.attachments[_i]].tint);
        for (var _j = 0; _j < player.temper[_i]; _j++) lk_diamond(_x + 91 - _j * 6, 263, 2, C_GOLD);
    }
    var _skill = heroes[hero_id].skill;
    var _skill_info = (pad >= 0 ? "LB " : "Q ") + _skill;
    var _skill_tint = heroes[hero_id].tint;
    if (player.skill_wait > 0) _skill_info += " " + string(ceil(player.skill_wait / 60)) + "S";
    if (lantern_proc_until > world_tick) {
        var _item = lanterns[player.lantern];
        lk_glow(280, 256, 10, _item.tint, .9);
        lk_diamond(232, 256, 3, _item.tint);
        lk_text(_item.name, 241, 251, _item.tint);
    } else lk_text(_skill_info, 228, 251, player.skill_wait > 0 ? C_MUTED : _skill_tint);
    var _ready = clamp(1 - player.skill_wait / lk_skill_cooldown(), 0, 1);
    lk_rect(228, 263, 333, 264, C_PANEL);
    if (_ready > 0) lk_rect(228, 263, 228 + floor(_ready * 105), 264, _skill_tint);
    if (return_flash_until > world_tick) {
        lk_glow(370, 256, 10, C_GOLD, 1.2);
        lk_diamond(343, 256, 3, C_MINT);
        lk_text("RETURN x" + string(min(4, step_caught)), 349, 251, C_GOLD);
    } else lk_text(pad >= 0 ? "B: Dodge" : "SHIFT: Dodge", 340, 251, step_wait > 0 ? C_MUTED : C_GOLD);
    var _step_ready = clamp(1 - step_wait / 96, 0, 1);
    var _dodge_width = pad >= 0 ? 54 : 70;
    lk_rect(340, 263, 340 + _dodge_width, 264, C_PANEL);
    if (_step_ready > 0) lk_rect(340, 263, 340 + floor(_step_ready * _dodge_width), 264, C_GOLD);
    lk_text_right(pad >= 0 ? "START: Pause" : "ESC: Pause", 476, 251, C_MUTED);

    if (boss_intro > 0) {
        var _tint = lk_theme_tint(floor_no);
        lk_panel(100, 148, 380, 213, true, _tint);
        lk_text_center("GUARDIAN " + string(depth_no + 1) + " / " + string(array_length(boss_names)),
            240, 153, _tint);
        lk_text_center(lk_guardian_name(cell), 240, 167, C_PAPER, true);
        lk_ornament(130, 184, 350, _tint);
        lk_text_center(lk_guardian_title(cell), 240, 190, C_PAPER);
        if (boss_intro <= LK_BOSS_INTRO - 24) {
            lk_text_center(pad >= 0 ? "A TO SKIP" : "E TO SKIP", 240, 218, C_MUTED);
        }
        return;
    }
    if (_boss_room) {
        for (var _i = 0; _i < array_length(enemies); _i++) {
            var _boss = enemies[_i];
            if (_boss.kind != LK_ENEMY.Boss || !_boss.alive) continue;
            lk_text_center(lk_guardian_name(cell), 265, 0, _boss.color);
            lk_rect(187, 12, 343, 15, C_PANEL);
            lk_rect(187, 12, 187 + floor(156 * max(0, _boss.hp / _boss.max_hp)), 14, _boss.color);
            var _ability = lk_boss_ability(_boss);
            var _open = _boss.breach_until - world_tick;
            if (_open > 0) {
                lk_rect(187, 16, 187 + floor(156 * min(1, _open / 66)), 16, C_MINT);
                if (_ability == "") _ability = "GUARD BROKEN";
            } else if (_ability == "" && world_tick >= _boss.counter_ready && lk_relay_ready()) {
                _ability = pad >= 0 ? "X + FIRE TO BREAK" : "TAB + FIRE TO BREAK";
            }
            var _anchors = floor_no == 4 && _boss.final_phase == 1 ? lk_crown_anchors() : 0;
            if (_anchors > 0) lk_text_right(string(_anchors) + (_anchors == 1 ? " ANCHOR" : " ANCHORS"), 446, 19, C_GOLD);
            if (_ability != "") lk_text_center(_ability, 275, 18, _open > 0 ? C_MINT : C_GOLD);
            break;
        }
    }
    if (seals_left > 0) {
        lk_rect(63, 35, 205, 52, C_INK);
        lk_line(63, 51, 205, 51, C_LILAC);
        lk_text_center("STEP THROUGH SEALS " + string(2 - seals_left) + "/2", 134, 38, C_LILAC);
    } else if (banner_time > 0 && !_hunt) {
        draw_set_alpha(min(1, banner_time / 20));
        var _w = max(104, string_length(banner) * 7 + 20);
        var _banner_x = _boss_room ? 346 : 134;
        lk_rect(_banner_x - _w / 2, 35, _banner_x + _w / 2, 52, C_INK);
        lk_line(_banner_x - _w / 2, 51, _banner_x + _w / 2, 51, C_EDGE);
        lk_text_center(banner, _banner_x, 38, cell.clear ? C_GOLD : C_PAPER, false);
        draw_set_alpha(1);
    }
    if (lantern_wait > 0 || mode == LK_MODE.Lantern) return;
    var _tour = lk_tour_prompt();
    var _action = lk_interaction();
    if (!is_undefined(_action)) {
        var _text = (pad >= 0 ? "A" : "E") + "  " + _action.label;
        var _detail = variable_struct_exists(_action, "detail") ? _action.detail : "";
        var _compare = "";
        var _fuse = "";
        if (_action.kind == "weapon") {
            var _slot = player.slot;
            var _old = player.arms[_slot];
            _compare = "OUT: " + weapons[_old].name + "  " + lk_weapon_details(_old, player.temper[_slot], true, player.attachments[_slot]);
            _detail = "IN: " + _detail + "  / " + lk_relay_name(_action.target.value);
            if (variable_struct_exists(_action, "recipe")) {
                _fuse = (pad >= 0 ? "LB" : "Q") + "  FUSE WITH " + weapons[player.arms[_action.fuse_slot]].name
                    + " FOR " + weapons[LK_FUSION_FIRST + _action.recipe].name + " / 9G";
            }
        }
        var _w = max(string_length(_text), string_length(_detail), string_length(_compare), string_length(_fuse)) * 6 + 14;
        var _height = _fuse != "" ? 48 : (_compare != "" ? 36 : (_detail == "" ? 12 : 24));
        var _x = clamp(round(player.px), _w / 2 + 9, 471 - _w / 2);
        var _y = clamp(round(player.py) + 8, 57, (_tour == "" ? 241 : 230) - _height);
        lk_rect(_x - _w / 2, _y, _x + _w / 2, _y + _height, C_INK);
        lk_text_center(_text, _x, _y + 1, C_GOLD);
        if (_detail != "") lk_text_center(_detail, _x, _y + 12, C_PAPER);
        if (_compare != "") lk_text_center(_compare, _x, _y + 23, C_MUTED);
        if (_fuse != "") lk_text_center(_fuse, _x, _y + 35, C_LILAC);
    } else if (cell.clear && mode == LK_MODE.Play) lk_draw_route_hint();
    if (_tour != "") lk_draw_tour(_tour);
    if (!variable_struct_exists(player, "tour") && cell.kind == LK_ROOM.Landing && depth_no == 0 && world_tick < 520) {
        var _tip = pad >= 0 ? "LEFT STICK MOVE   RT FIRE   LB SKILL   X SWAP"
            : "WASD MOVE   SPACE AUTO-AIM   LMB AIM/FIRE   TAB SWAP";
        lk_text_center(_tip, 240, 181, C_PAPER);
    }
}

function lk_door_tag(_room) {
    if (lk_backtrack_room(_room)) return "BACK";
    var _bonus = lk_imprint_hint(_room);
    if (_bonus != "") return _bonus;
    switch (lk_route_role(_room)) {
        case LK_ROUTE_ROOM.High: return "ELITE";
        case LK_ROUTE_ROOM.Low: return "SIDE";
        case LK_ROUTE_ROOM.Fork: return "SAFE";
        case LK_ROUTE_ROOM.Shortcut: return "SHORTCUT";
        case LK_ROUTE_ROOM.Toll: return _room.toll_paid ? "PAID" : "TOLL";
        case LK_ROUTE_ROOM.Trial: return "TRIAL";
        case LK_ROUTE_ROOM.CircuitReward: return lk_route_entry_available(_room) ? "RELIC" : "SEALED";
    }
    switch (_room.kind) {
        case LK_ROOM.Fight: return _room.encounter == LK_FIGHT.EliteHunt ? "ELITE" : "FIGHT";
        case LK_ROOM.Cache: return "CACHE";
        case LK_ROOM.Shop: return "SHOP";
        case LK_ROOM.Shrine: return "SHRINE";
        case LK_ROOM.SparkShrine: return "SPARK";
        case LK_ROOM.Boss: return "GUARDIAN";
        case LK_ROOM.Gauntlet: return "GAUNTLET";
        case LK_ROOM.Duel: return "DUEL";
        case LK_ROOM.Relic: return "RELIC";
        case LK_ROOM.Forge: return "FORGE";
        case LK_ROOM.Armory: return "ARMORY";
        case LK_ROOM.SupplyPost: return "STORES";
        case LK_ROOM.TemperRelay: return "TEMPER";
    }
    return "SAFE";
}

function lk_draw_route_hint() {
    var _door = -1;
    var _distance = 43;
    for (var _dir = 0; _dir < 4; _dir++) {
        var _next = cell.exits[_dir];
        if (_next < 0 || lk_route_role(dungeon[_next]) == LK_ROUTE_ROOM.None) continue;
        var _x = [426, 240, 54, 240][_dir];
        var _y = [143, 222, 143, 65][_dir];
        var _range = point_distance(player.px, player.py, _x, _y);
        if (_range >= _distance) continue;
        _distance = _range;
        _door = _dir;
    }
    for (var _dir = 0; _dir < 4; _dir++) {
        var _next = cell.exits[_dir];
        if (_next < 0) continue;
        var _room = dungeon[_next];
        var _label = _dir == _door ? lk_route_door_hint(_dir) : lk_door_tag(_room);
        var _half = string_length(_label) * 3 + 3;
        var _x = [415 - _half, 240, 65 + _half, 240][_dir];
        var _y = [138, 201, 138, 71][_dir];
        // Slide along the wall rather than covering the keeper, weapon or gate.
        if (abs(_x - player.px) < _half + 25 && _y < player.py + 8 && _y + 12 > player.py - 27) {
            if (_dir mod 2 == 0) _y = player.py < KEEP_MID_Y ? 166 : 101;
            else _x += (player.px < 240 ? 1 : -1) * (_half + 30);
        }
        // Let discovery messages pass in front of a gate without obscuring the text.
        var _covered = false;
        for (var _i = 0; _i < array_length(floaters); _i++) {
            var _f = floaters[_i];
            if (abs(_f.py - _y) < 13 && abs(_f.px - _x) < _half + string_length(_f.label) * 3) {
                _covered = true;
                break;
            }
        }
        if (_covered) continue;
        draw_set_alpha(.62);
        lk_rect(_x - _half, _y, _x + _half, _y + 11, C_INK);
        draw_set_alpha(1);
        lk_text_center(_label, _x + 1, _y + 1, C_INK);
        if (_room.visited && _dir != _door) draw_set_alpha(.80);
        lk_text_center(_label, _x, _y, lk_map_room_color(_room));
        draw_set_alpha(1);
    }
}

function lk_pause_inventory(_relic, _top) {
    var _catalog = _relic ? relic_catalog : boons;
    var _hover = undefined;
    var _count = 0;
    lk_text(_relic ? "RELICS" : "BOONS", 199, _top - 13, _relic ? C_LILAC : C_GOLD);
    for (var _i = 0; _i < array_length(_catalog); _i++) {
        var _rank = lk_reward_rank(_relic, _i);
        if (_rank == 0) continue;
        var _item = _catalog[_i];
        var _x = 199 + (_count mod 4) * 56;
        var _y = _top + floor(_count / 4) * 12;
        var _active = pointer_inside && pointer_x >= _x && pointer_x <= _x + 53
            && pointer_y >= _y && pointer_y <= _y + 11;
        lk_panel(_x, _y, _x + 53, _y + 11, _active, _item.tint);
        lk_text(_item.short, _x + 3, _y + 1, _item.tint);
        if (_item.max_rank > 1) lk_text_right(string(_rank), _x + 51, _y + 1, C_PAPER);
        if (_active) {
            var _label = _item.name + (_item.max_rank > 1 ? " / RANK " + string(_rank) : "");
            var _note = _relic && _i == LK_RELIC.Knot && player.knot_spent
                ? "THE REVIVE HAS ALREADY BEEN USED." : lk_reward_note(_item, _rank);
            if (!_relic && _i <= LK_BOON.Speed && _rank > 1) _note = "EACH RANK: " + _note;
            _hover = {label: _label, note: _note, tint: _item.tint};
        }
        _count += 1;
    }
    if (_count == 0) lk_text("NONE YET", 199, _top + 1, C_MUTED);
    return _hover;
}

#macro LK_MUSIC_X 180
#macro LK_SFX_X 315
#macro LK_VOLUME_WIDTH 22
#macro LK_VOLUME_TOP 36
#macro LK_VOLUME_BOTTOM 50

function lk_volume_hover(_x) {
    if (!pointer_inside || pointer_y < LK_VOLUME_TOP || pointer_y > LK_VOLUME_BOTTOM) return -1;
    var _segment = floor((pointer_x - _x) / LK_VOLUME_WIDTH);
    return _segment >= 0 && _segment <= 4 ? _segment : -1;
}

function lk_volume_input(_x, _level, _less, _more, _pad_less, _pad_more) {
    if (pointer_click) {
        var _segment = lk_volume_hover(_x);
        if (_segment >= 0) return _segment;
    }
    var _down = keyboard_check_pressed(ord(_less)) || (pad >= 0 && gamepad_button_check_pressed(pad, _pad_less));
    var _up = keyboard_check_pressed(ord(_more)) || (pad >= 0 && gamepad_button_check_pressed(pad, _pad_more));
    return clamp(_level + _up - _down, 0, 4);
}

function lk_draw_volume(_x, _label, _keys, _level, _color) {
    lk_text(_label, _x, 24, _color);
    lk_text_right(_keys, _x + 5 * LK_VOLUME_WIDTH, 24, C_PAPER);
    var _hover = lk_volume_hover(_x);
    for (var _i = 0; _i <= 4; _i++) {
        var _left = _x + _i * LK_VOLUME_WIDTH;
        var _right = _left + LK_VOLUME_WIDTH - 3;
        lk_rect(_left, LK_VOLUME_TOP, _right, LK_VOLUME_BOTTOM, C_DEEP);
        if (_i == 0) {
            lk_text_center("0", (_left + _right) * .5, LK_VOLUME_TOP + 2, _level == 0 ? _color : C_MUTED);
        } else {
            lk_rect(_left + 2, LK_VOLUME_TOP + 3, _right - 2, LK_VOLUME_BOTTOM - 3, _i <= _level ? _color : C_EDGE);
        }
        if (_hover == _i) lk_border(_left, LK_VOLUME_TOP, _right, LK_VOLUME_BOTTOM, C_PAPER);
    }
}

function lk_draw_pause() {
    lk_panel(40, 19, 440, 251, true, C_GOLD);
    lk_text("PAUSED", 55, 31, C_PAPER, true);
    lk_draw_volume(LK_MUSIC_X, "MUSIC", pad >= 0 ? "J/K  PAD L/R" : "J/K", music_level, C_TEAL);
    lk_draw_volume(LK_SFX_X, "SFX", pad >= 0 ? "N/L  PAD D/U" : "N/L", sfx_level, C_GOLD);
    lk_ornament(55, 56, 425, C_EDGE);
    lk_line(188, 64, 188, 243, C_EDGE);
    lk_text("ENTER / ESC RESUME", 55, 64, C_GOLD);
    var _save_hint = cell.clear ? (pad >= 0 ? "Y SAVE AND EXIT" : "S SAVE AND EXIT") : "SAVES BETWEEN ROOMS";
    lk_text(_save_hint, 55, 78, cell.clear ? C_GOLD : C_MUTED);
    lk_text("Q RETURN TO TITLE", 55, 92, C_MUTED);
    lk_text("M " + (muted ? "UNMUTE" : "MUTE"), 55, 106, muted ? C_GOLD : C_MUTED);
    lk_text(contracts[run_contract].name, 55, 123, contracts[run_contract].tint);
    lk_text("WEAPONS / HOVER", 55, 140, C_GOLD);
    var _hover = lk_pause_inventory(true, 77);
    var _boon_hover = lk_pause_inventory(false, 130);
    if (!is_undefined(_boon_hover)) _hover = _boon_hover;
    for (var _i = 0; _i < 2; _i++) {
        var _id = player.arms[_i];
        var _weapon = weapons[_id];
        var _rank = player.temper[_i];
        var _y = 153 + _i * 17;
        var _active = pointer_inside && pointer_x >= 54 && pointer_x <= 177
            && pointer_y >= _y && pointer_y <= _y + 14;
        lk_panel(54, _y, 177, _y + 14, _active, _weapon.color);
        var _name = string_length(_weapon.name) <= 15 ? _weapon.name : string_copy(_weapon.name, 1, 14) + ".";
        lk_text(string(_i + 1) + " " + _name, 57, _y + 2, _weapon.color);
        if (_rank > 0) lk_text_right("+" + string(_rank), 174, _y + 2, C_GOLD);
        var _fit = player.attachments[_i];
        if (_fit > 0) lk_rect(56, _y + 13, 72, _y + 13, fittings[_fit].tint);
        if (_active) {
            _hover = {label: _weapon.name + (_fit > 0 ? " / " + fittings[_fit].name : " / TEMPER " + string(_rank)),
                note: _fit > 0 ? fittings[_fit].note : lk_weapon_details(_id, _rank, true) + ".",
                tint: _weapon.color};
        }
    }
    var _fuse = lk_fusion_index();
    if (_fuse >= 0) {
        lk_text("FORGE RECIPE READY", 55, 191, C_LILAC);
        lk_text(weapons[LK_FUSION_FIRST + _fuse].name, 55, 203, C_PAPER);
    } else {
        lk_text("RELAY: HIT THEN SWAP", 55, 191, C_GOLD);
        lk_text("FREE SHOT + " + lk_relay_name(player.arms[1 - player.slot]), 55, 203, C_PAPER);
    }
    lk_text("F11 SCREEN   F10 " + (integer_scaling ? "INT" : "FIT"), 55, 219, C_MUTED);
    if (player.wind_rank + player.spark_rank > 0) {
        lk_text("RELAY BOLT " + string(player.spark_rank) + "  STEP " + string(player.wind_rank), 55, 232, C_MINT);
    } else lk_text(LK_VERSION, 55, 232, C_MUTED);
    lk_panel(199, 195, 427, 244);
    if (is_undefined(_hover) && player.lantern >= 0) {
        lk_lantern_reminder();
    } else if (is_undefined(_hover)) {
        lk_text_center("HOVER OVER AN ITEM FOR DETAILS", 313, 214, C_MUTED);
    } else {
        var _lines = lk_text_lines(_hover.note, 36);
        var _top = 213 - array_length(_lines) * LK_TEXT_LEADING * .5;
        lk_text_center(_hover.label, 313, _top, _hover.tint);
        lk_draw_text_lines(_lines, 313, _top + 12, C_PAPER);
    }
}

function lk_draw_overlay() {
    draw_set_alpha(.73);
    lk_rect(0, 0, 479, 269, C_INK);
    draw_set_alpha(1);
    if (mode == LK_MODE.Pause) {
        lk_draw_pause();
        return;
    }
    if (mode == LK_MODE.Lantern) {
        lk_lantern_cards();
        return;
    }
    if (mode == LK_MODE.Boon) {
        var _layout = lk_reward_card_layout();
        var _heading_y = min(77, _layout.top - 24);
        lk_panel(49, _heading_y - 16, 431, 210, true, C_LILAC);
        var _heading = choose_relic ? "CLAIM A RELIC" : (cell.kind == LK_ROOM.SparkShrine ? "CHOOSE A SPARK BOON" : "CHOOSE A BOON");
        lk_text_center(_heading, 240, _heading_y, C_PAPER, true);
        for (var _i = 0; _i < array_length(_layout.cards); _i++) {
            var _card = _layout.cards[_i];
            var _center = _card.x + 86;
            var _top = _layout.top;
            lk_panel(_card.x, _top, _card.x + LK_CARD_WIDTH, LK_CARD_BOTTOM, _i == selected, _card.item.tint);
            lk_text(_card.rank > 0 ? "RANK " + string(_card.rank + 1) : "NEW", _card.x + 7, _top + 4, C_MUTED);
            lk_glow(_center, _top + 16, 15, _card.item.tint, .36);
            lk_diamond(_center, _top + 16, 6, _card.item.tint);
            lk_diamond(_center, _top + 16, 2, C_PAPER);
            lk_text_center(_card.item.name, _center, _top + 26, _card.item.tint);
            lk_draw_text_lines(_card.lines, _center, _top + 40, C_PAPER);
        }
        lk_text_center("A / D  SELECT     ENTER  TAKE", 240, 189, C_MUTED);
        return;
    }
    lk_draw_recap();
}

function lk_recap_tip() {
    switch (defeat_cause) {
        case "HOSTILE BOLT": return "STEP INTO INCOMING SHOTS TO SEND THEM BACK.";
        case "GROUND BLAST": return "LEAVE THE MARKED CIRCLE BEFORE IT FILLS.";
        case "CROSSFIRE LANE": return "CROSS THE DASHED LINE BEFORE IT LIGHTS UP.";
        case "CHARGE": return "WAIT FOR THE CHARGE TO LINE UP, THEN STEP SIDEWAYS.";
    }
    return "KEEP MOVING AS YOU FIRE. STEP PAST FOES BEFORE THEY CLOSE IN.";
}

function lk_recap_stat(_value, _label, _y) {
    lk_text_right(string(_value), 194, _y, C_GOLD);
    lk_text(_label, 205, _y, C_PAPER);
}

function lk_draw_recap() {
    var _win = mode == LK_MODE.Won;
    var _color = _win ? C_GOLD : C_PINK;
    lk_panel(48, 12, 432, 214, true, _color);
    lk_ornament(64, 29, 151, _color);
    lk_ornament(329, 29, 416, _color);
    lk_text_center(_win ? "THE KEEP IS LIT" : "THE LANTERN FELL", 240, 22, _color, true);
    var _contract = contracts[run_contract];
    var _rules = player.challenge == LK_OMEN.None ? "" : "  /  " + modifier_catalog[player.challenge][0];
    lk_text_center(_contract.name + _rules, 240, 40, _contract.tint);

    // Frame the ledger with the two travellers, or an unlit lantern before the first clear.
    var _hero = heroes[hero_id];
    var _lit = player.lantern >= 0;
    var _tint = _lit ? lanterns[player.lantern].tint : C_MUTED;
    lk_rect(54, 56, 426, 162, C_INK);
    for (var _i = 0; _i < 2; _i++) {
        var _x = _i == 0 ? 104 : 376;
        var _glint = _i == 0 ? _hero.tint : _tint;
        lk_glow(_x, 101, 45, _glint, .52);
        for (var _j = 0; _j < 8; _j++) {
            var _spark = tick + _j * 71;
            draw_set_alpha(.55 + .4 * dsin(_spark * 3));
            lk_diamond(_x + (32 + _j * 7 mod 13) * (_j mod 2 ? 1 : -1),
                136 - (_spark div 3) mod 73, 1 + (_j mod 3 == 0), _glint);
        }
        draw_set_alpha(1);
    }
    lk_shadow(104, 137, 25);
    lk_hero_sprite(hero_id, 0, 104, 137, 1, 3);
    lk_text_center(_hero.name, 104, 145, _hero.tint);
    if (_lit) {
        lk_lantern_sprite(player.lantern, 376, 101 + round(dsin(tick * 4) * 2), true);
    } else {
        lk_lantern_layer([-5, -8, [
            "....22....", "...2..2...", "...2..2...", "....22....", "...2332...",
            "..223322..", ".23333332.", "..211112..", "..211112..", "..211112..",
            "..211112..", "..211112..", "..211112..", ".23333332.", "..222222..", "....22...."
        ]], 376, 101, 4, [0, C_DEEP, C_EDGE, C_MUTED]);
    }
    lk_text_center(_lit ? lanterns[player.lantern].name : "UNLIT", 376, 145, _tint);
    lk_text_center("DEPTH " + string(lk_run_depth()) + " / " + lk_route_stage_name(), 240, 64, C_GOLD);
    lk_ornament(164, 82, 316, C_EDGE);
    lk_recap_stat(kills, kills == 1 ? "ENEMY DEFEATED" : "ENEMIES DEFEATED", 90);
    lk_recap_stat(rooms_cleared, rooms_cleared == 1 ? "ROOM CLEARED" : "ROOMS CLEARED", 107);
    lk_recap_stat(player.shots_returned, player.shots_returned == 1 ? "SHOT RETURNED" : "SHOTS RETURNED", 124);
    lk_recap_stat(player.lantern_uses, player.lantern_uses == 1 ? "LANTERN TRIGGER" : "LANTERN TRIGGERS", 141);

    if (_win) {
        var _feat = player.hp == player.max_hp ? "FINISHED AT FULL HEALTH" : "SURVIVED WITH " + string(player.hp) + " HP";
        lk_text_center("8 GUARDIANS FELLED  /  " + _feat, 240, 172, C_GOLD);
        lk_text_center(weapons[player.arms[0]].name + "  +  " + weapons[player.arms[1]].name, 240, 190, C_PAPER);
    } else {
        var _loss = "FELL TO " + defeat_cause;
        for (var _i = 0; _i < array_length(enemies); _i++) {
            var _boss = enemies[_i];
            if (!_boss.alive || _boss.kind != LK_ENEMY.Boss) continue;
            _loss += "  /  " + lk_guardian_name(cell) + " AT " + string(ceil(100 * _boss.hp / _boss.max_hp)) + "% HP";
            break;
        }
        lk_text_center(_loss, 240, 172, _color);
        lk_text_center(lk_recap_tip(), 240, 190, C_PAPER);
    }
    var _ready = tick >= recap_ready_at;
    lk_button(pad >= 0 ? "Y  QUICK RETRY" : "R  QUICK RETRY", 48, 225, 172,
        _ready && !lk_recap_hover(1) && !lk_recap_hover(2));
    lk_button(pad >= 0 ? "A  NEW KEEPER" : "ENTER NEW KEEPER", 178, 225, 302, _ready && lk_recap_hover(1));
    lk_button(pad >= 0 ? "START  TITLE" : "ESC  TITLE", 308, 225, 432, _ready && lk_recap_hover(2));
}

function lk_text_lines(_note, _limit) {
    var _words = string_split(_note, " ");
    var _lines = [];
    var _line = "";
    for (var _i = 0; _i < array_length(_words); _i++) {
        var _word = _words[_i];
        if (_line != "" && string_length(_line) + string_length(_word) + 1 > _limit) {
            array_push(_lines, _line);
            _line = _word;
        } else {
            _line += (_line == "" ? "" : " ") + _word;
        }
    }
    array_push(_lines, _line);
    return _lines;
}

#macro LK_TEXT_LEADING 10
#macro LK_CARD_WIDTH 171
#macro LK_CARD_BOTTOM 178

function lk_draw_text_lines(_lines, _x, _y, _color) {
    for (var _i = 0; _i < array_length(_lines); _i++) {
        lk_text_center(_lines[_i], _x, _y + _i * LK_TEXT_LEADING, _color);
    }
}

function lk_reward_card_layout() {
    var _cards = [];
    var _rows = 2;
    for (var _i = 0; _i < array_length(boon_options); _i++) {
        var _id = boon_options[_i];
        var _item = choose_relic ? relic_catalog[_id] : boons[_id];
        var _rank = lk_reward_rank(choose_relic, _id);
        var _lines = lk_text_lines(lk_reward_note(_item, _rank + 1), 26);
        _rows = max(_rows, array_length(_lines));
        array_push(_cards, {x: 61 + _i * 187, item: _item, rank: _rank, lines: _lines});
    }
    // Leave 40 pixels for the icon and name, and 7 below the last line.
    return {cards: _cards, top: LK_CARD_BOTTOM - 47 - _rows * LK_TEXT_LEADING};
}

function lk_journal_count() {
    switch (journal_tab) {
        case 0: return array_length(weapons);
        case 1: return array_length(relic_catalog);
        case 2: return array_length(fusion_recipes);
        case 3: return array_length(discoveries);
    }
    return 1;
}

function lk_journal_step() {
    if (back_pressed || keyboard_check_pressed(ord("J"))) {
        mode = LK_MODE.Title;
        return;
    }
    if (swap_pressed || menu_vert) {
        journal_tab = (journal_tab + (menu_up ? 4 : 1)) mod 5;
        journal_item = 0;
        lk_sound(snd_click);
    }
    if (pointer_click && pointer_y >= 59 && pointer_y < 79 && pointer_x >= 47 && pointer_x < 434) {
        journal_tab = clamp(floor((pointer_x - 47) / 77), 0, 4);
        journal_item = 0;
        lk_sound(snd_click);
    }
    var _limit = lk_journal_count();
    if (menu_left || menu_right) journal_item = (journal_item + (menu_left ? _limit - 1 : 1)) mod _limit;
    if (!pointer_click || pointer_x < 49 || pointer_x >= 431 || journal_tab == 4) return;
    if (journal_tab == 0 && pointer_y >= 167 && pointer_y <= 188) {
        if (pointer_x >= 172 && pointer_x <= 308) journal_item = journal_item < 21 ? 21 : 0;
    } else if (journal_tab <= 1 && pointer_y >= 88 && pointer_y < 166) {
        var _item = 21 * floor(journal_item / 21) + 7 * floor((pointer_y - 88) / 26)
            + min(6, floor((pointer_x - 49) / 54));
        if (_item < _limit) journal_item = _item;
    } else if (journal_tab == 2 && pointer_y >= 88 && pointer_y < 193) {
        journal_item = 2 * floor((pointer_y - 88) / 35) + (pointer_x >= 240);
    } else if (journal_tab == 3 && pointer_y >= 88 && pointer_y < 167) {
        journal_item = 4 * floor((pointer_y - 88) / 20) + min(3, floor((pointer_x - 49) / 95));
    }
}

function lk_draw_journal_recipes() {
    for (var _i = 0; _i < array_length(fusion_recipes); _i++) {
        var _x = 49 + 193 * (_i mod 2);
        var _y = 88 + 35 * floor(_i / 2);
        var _result = LK_FUSION_FIRST + _i;
        var _tint = weapons[_result].color;
        var _pair = fusion_recipes[_i];
        lk_panel(_x, _y, _x + 187, _y + 31, _i == journal_item, _tint);
        lk_weapon_draw(_result, _x + 12, _y + 17, 18, .80);
        lk_text(weapons[_result].name, _x + 36, _y + 3, _tint);
        lk_text(weapons[_pair[0]].name, _x + 36, _y + 13, C_MUTED);
        lk_text("+ " + weapons[_pair[1]].name, _x + 36, _y + 22, C_MUTED);
    }
    var _found = discoveries[6 + journal_item];
    lk_text_center(lk_weapon_details(LK_FUSION_FIRST + journal_item), 240, 198, C_PAPER);
    lk_text_center("HOLD BOTH AT A FORGE. FUSE FOR 9G.", 240, 210, _found ? C_GOLD : C_MUTED);
}

function lk_draw_journal_discoveries() {
    for (var _i = 0; _i < array_length(discoveries); _i++) {
        var _x = 49 + 95 * (_i mod 4);
        var _y = 88 + floor(_i / 4) * 20;
        var _found = discoveries[_i];
        var _tint = _i >= 12 ? C_GOLD : (_i >= 6 ? C_LILAC : C_TEAL);
        lk_panel(_x, _y, _x + 91, _y + 16, _i == journal_item, _found ? _tint : C_MUTED);
        lk_diamond(_x + 11, _y + 8, 3, _found ? _tint : C_EDGE);
        lk_text(_i >= 12 ? "MASTERY" : (_i >= 6 ? "FUSION" : "ROUTE"), _x + 21, _y + 3, _found ? _tint : C_MUTED);
    }
    var _entry = discovery_catalog[journal_item];
    lk_text_center(_entry[0], 240, 174, discoveries[journal_item] ? C_GOLD : C_MUTED);
    lk_text_center(_entry[1], 240, 187, C_PAPER);
    var _unlock = [
        "NAIL DRIVER BLUEPRINT", "", "HOLLOW BELL BLUEPRINT", "",
        "CINDER THREAD BLUEPRINT / ALCHEMIST KIT", "GRAVEHOOK BLUEPRINT / TIDECALLER KIT",
        "FRUGAL FORGE MODIFIER", "SEEP FLASK BLUEPRINT / UNSTABLE ARSENAL MODIFIER", "",
        "COPPER KITE BLUEPRINT", "", "", "WARDEN'S NAIL DRIVER KIT / BRITTLE WARD MODIFIER",
        "SPLIT LANTERN BLUEPRINT / OUTRIDER KIT / DEEP OMEN MODIFIER", "SILTCASTER BLUEPRINT", ""
    ][journal_item];
    if (_unlock != "") lk_text_center(_unlock, 240, 203, discoveries[journal_item] ? C_GOLD : C_MUTED);
}

function lk_draw_journal() {
    draw_sprite(spr_cover, 0, 0, 0);
    draw_set_alpha(.81);
    lk_rect(0, 0, 479, 269, C_INK);
    draw_set_alpha(1);
    lk_panel(35, 18, 445, 250, true);
    lk_text_center("KEEPER'S JOURNAL", 240, 29, C_PAPER, true);
    var _tabs = ["ARMORY", "RELICS", "RECIPES", "SECRETS", "RECORDS"];
    for (var _i = 0; _i < array_length(_tabs); _i++) {
        var _x = 47 + _i * 77;
        lk_panel(_x, 58, _x + 74, 79, _i == journal_tab, C_GOLD);
        lk_text_center(_tabs[_i], _x + 37, 63, _i == journal_tab ? C_GOLD : C_MUTED);
    }
    if (journal_tab < 2) {
        var _arms = journal_tab == 0;
        var _flags = _arms ? weapon_found : relic_found;
        var _page = floor(journal_item / 21);
        var _start = _page * 21;
        var _count = 0;
        for (var _i = 0; _i < array_length(_flags); _i++) if (_flags[_i]) _count += 1;
        for (var _i = _start; _i < min(_start + 21, array_length(_flags)); _i++) {
            var _local = _i - _start;
            var _x = 49 + (_local mod 7) * 54;
            var _y = 88 + floor(_local / 7) * 26;
            var _tint = _arms ? weapons[_i].color : relic_catalog[_i].tint;
            lk_panel(_x, _y, _x + 49, _y + 22, _i == journal_item, _flags[_i] ? _tint : C_MUTED);
            if (_flags[_i]) {
                if (_arms) lk_weapon_draw(_i, _x + 19, _y + 12, 15, 1);
                else {
                    lk_diamond(_x + 24, _y + 11, 5, _tint);
                    lk_diamond(_x + 24, _y + 11, 2, C_PAPER);
                }
            } else {
                lk_diamond(_x + 24, _y + 11, 3, C_EDGE);
            }
        }
        var _label = _flags[journal_item] ? (_arms ? weapons[journal_item].name : relic_catalog[journal_item].name)
            : "UNDISCOVERED";
        var _hint = _arms && journal_item >= LK_FUSION_FIRST ? "COMBINE ITS INGREDIENTS AT A FORGE." : "LOOK FOR IT IN THE KEEP.";
        var _note = _flags[journal_item] ? (_arms ? lk_weapon_details(journal_item) : relic_catalog[journal_item].note) : _hint;
        if (_arms) {
            lk_panel(172, 167, 308, 188, false, C_EDGE);
            lk_text_center("<  PAGE " + string(_page + 1) + " / 2  >", 240, 172, C_GOLD);
        }
        var _lines = lk_text_lines(_note, string_length(_note) > 64 ? 40 : 64);
        lk_text_center(_label, 240, array_length(_lines) > 1 ? 194 : 199, C_PAPER);
        lk_draw_text_lines(_lines, 240, array_length(_lines) > 1 ? 207 : 212, C_MUTED);
        lk_text_right(string(_count) + " / " + string(array_length(_flags)), 429, 232, C_GOLD);
    } else if (journal_tab == 2) lk_draw_journal_recipes();
    else if (journal_tab == 3) lk_draw_journal_discoveries();
    else {
        lk_text_center("RUNS STARTED   " + string(runs_started), 240, 100, C_PAPER);
        lk_text_center("DEEPEST STAGE  " + string(best_floor), 240, 126, C_PAPER);
        lk_text_center("CLEARS         " + string(wins), 240, 152, C_GOLD);
        lk_text_center("FOES DEFEATED  " + string(total_kills), 240, 178, C_PAPER);
    }
    lk_text("ESC BACK", 49, 232, C_MUTED);
    lk_text_center("TAB CHANGE SECTION", 240, 232, C_MUTED);
}
