// Keep the companion and activation total on the keeper; motion and cooldowns are room-local.
enum LK_LANTERN { Bellfin, Fox, Moth, Beetle }
enum LK_BOND { None, Thread, Echo }

function lk_bond_due() {
    return player.bond == LK_BOND.None && player.lantern >= 0
        && (lk_run_depth() > 1 || (cell.kind == LK_ROOM.Boss && cell.clear));
}

function lk_lantern_reset() {
    lantern_wait = 0;
    var _side = player.px < KEEP_LEFT + 48 ? 1 : (player.px > KEEP_RIGHT - 48 ? -1 : -player.facing);
    lantern_angle = point_direction(0, 0, 34 * _side, player.py < KEEP_TOP + 30 ? 19 : -19);
    lantern_x = player.px + lengthdir_x(39, lantern_angle);
    lantern_y = player.py + lengthdir_y(39, lantern_angle);
    lantern_vx = 0;
    lantern_vy = 0;
    lantern_rest = 0;
    lantern_flash = 0;
    lantern_proc_until = 0;
    lantern_volley = 0;
    lantern_armed = false;
    lantern_ready_at = 0;
    bond_until = 0;
    bond_next = 0;
    thread_flash_until = 0;
    bond_hits = [];
}

function lk_lantern_proc() {
    player.lantern_uses++;
    lantern_proc_until = world_tick + 30;
    lantern_flash = 12;
}

function lk_lantern_offer() {
    if (!cell.clear || rooms_cleared == 0 || (player.lantern >= 0 && !lk_bond_due())) return false;
    // Let rewards fly in, but don't allow movement, interactions or a door transition.
    if (lantern_wait > 0) {
        lantern_wait--;
        lk_update_loot();
        lk_update_effects();
        return true;
    }
    // Twelve ordered pairs; no roll or saved offer needed, including on Daily.
    var _first = run_seed mod 4;
    var _offset = 1 + (run_seed div 4) mod 3;
    lantern_options = player.lantern >= 0 ? [LK_BOND.Thread, LK_BOND.Echo] : [_first, (_first + _offset) mod 4];
    selected = 0;
    mode = LK_MODE.Lantern;
    return true;
}

#macro LK_LANTERN_TOP 55
#macro LK_LANTERN_BOTTOM 211
#macro LK_LANTERN_HALF 92

function lk_lantern_center(_index) {
    return 140 + _index * 200;
}

function lk_lantern_choose() {
    if (menu_left || menu_right) {
        selected = 1 - selected;
        lk_sound(snd_click);
    }
    // accept_pressed also contains Space, which players hold for fire.
    var _take = interact_pressed || keyboard_check_pressed(vk_enter);
    if (pointer_click && pointer_y >= LK_LANTERN_TOP && pointer_y <= LK_LANTERN_BOTTOM) {
        for (var _i = 0; _i < 2; _i++) {
            if (abs(pointer_x - lk_lantern_center(_i)) <= LK_LANTERN_HALF) {
                selected = _i;
                _take = true;
            }
        }
    }
    if (!_take) return;
    pointer_fire_blocked = pointer_fire;
    if (player.lantern < 0) {
        player.lantern = lantern_options[selected];
        banner = lanterns[player.lantern].name + " JOINS YOU";
    } else {
        player.bond = lantern_options[selected];
        banner = lk_bond_name(player.bond);
    }
    lk_lantern_reset();
    lantern_flash = 15;
    banner_time = 90;
    mode = LK_MODE.Play;
    lk_sound(snd_wick);
    lk_save_checkpoint();
}

function lk_lantern_growth() {
    var _depth = lk_run_depth();
    return (_depth >= 3) + (_depth >= 6);
}

function lk_lantern_power(_id) {
    var _item = lanterns[_id];
    return _item.base + _item.gain * lk_lantern_growth();
}

function lk_lantern_catch() {
    if (player.lantern != LK_LANTERN.Bellfin || cell.clear) return;
    var _count = lk_lantern_power(player.lantern);
    player.energy = min(player.max_energy, player.energy + _count);
    for (var _i = 0; _i < _count; _i++) {
        lk_shot(true, player.px, player.py, player.aim + _i * 360 / _count, 5.8, 3, C_BLUE, LK_SHOT.Pierce);
    }
    lk_lantern_proc();
}

function lk_lantern_step_origin() {
    if (!cell.clear && player.bond != LK_BOND.None) {
        lantern_x = player.px;
        lantern_y = player.py;
        lantern_vx = 0;
        lantern_vy = 0;
        bond_until = world_tick + 120;
        bond_hits = [];
    }
    if (player.lantern != LK_LANTERN.Fox || cell.clear) return;
    // The friendly starfall field telegraphs once and bursts once.
    lk_field(player.px, player.py, 1, 24, lk_lantern_power(player.lantern), 38, C_GOLD);
    lk_lantern_proc();
}

function lk_bond_name(_bond) {
    return _bond == LK_BOND.Thread ? "SUN THREAD" : "ECHO POST";
}

// Sweep the thread across a pack. Each enemy can be cut once per placement.
function lk_bond_sweep() {
    var _dx = player.px - lantern_x;
    var _dy = player.py - lantern_y;
    var _len = sqr(_dx) + sqr(_dy);
    if (_len < 64) return;
    for (var _i = 0; _i < array_length(enemies); _i++) {
        var _e = enemies[_i];
        if (!_e.alive || _e.emerge > 9 || array_contains(bond_hits, _e)) continue;
        var _t = clamp(((_e.px - lantern_x) * _dx + (_e.py - lantern_y) * _dy) / _len, 0, 1);
        if (point_distance(_e.px, _e.py, lantern_x + _t * _dx, lantern_y + _t * _dy) > _e.radius + 2) continue;
        array_push(bond_hits, _e);
        thread_flash_until = world_tick + 14;
        lk_slow_enemy(_e, 60);
        lk_enemy_damage(_e, 9 + 3 * lk_lantern_growth(), point_direction(lantern_x, lantern_y, _e.px, _e.py), true);
        lk_ring(_e.px, _e.py, C_GOLD, 14, 12);
        if (array_length(bond_hits) == 1) lk_sound(snd_wick, 1.5);
    }
}

// A pin behind cover gives a second angle, not another copy of every pellet.
function lk_bond_echo() {
    if (player.bond != LK_BOND.Echo || cell.clear || world_tick >= bond_until || world_tick < bond_next) return;
    var _target = lk_lantern_target(lantern_x, lantern_y, 480);
    if (is_undefined(_target)) return;
    var _angle = point_direction(lantern_x, lantern_y, _target.px, _target.py);
    var _echo = lk_shot(true, lantern_x, lantern_y, _angle, 6, 4 + lk_lantern_growth(), C_LILAC, LK_SHOT.Relay);
    _echo.pierce = 1;
    bond_next = world_tick + 24;
    lantern_flash = 6;
}

function lk_lantern_target(_x, _y, _range, _skip = undefined) {
    var _target = undefined;
    for (var _i = 0; _i < array_length(enemies); _i++) {
        var _e = enemies[_i];
        if (!_e.alive || _e.emerge > 9 || _e == _skip) continue;
        var _distance = point_distance(_x, _y, _e.px, _e.py);
        if (_distance >= _range) continue;
        _range = _distance;
        _target = _e;
    }
    return _target;
}

function lk_lantern_swap() {
    if (!lantern_armed || cell.clear || world_tick < lantern_ready_at) return;
    var _x = lantern_x;
    var _y = lantern_y;
    var _target = undefined;
    // Swaps happen outside weapon resolution, so the arc has no armory_source.
    for (var _i = 0; _i < 2; _i++) {
        _target = lk_lantern_target(_x, _y, _i == 0 ? 136 : 90, _target);
        if (is_undefined(_target)) break;
        if (_i == 0) {
            lantern_armed = false;
            lantern_ready_at = world_tick + 120;
            lk_lantern_proc();
            lk_sound(snd_zap);
        }
        lk_arc_fx(_x, _y, _target.px, _target.py, C_LILAC);
        lk_enemy_damage(_target, lk_lantern_power(player.lantern),
            point_direction(_x, _y, _target.px, _target.py), true);
        _x = _target.px;
        _y = _target.py;
    }
}

function lk_lantern_drift() {
    // Follow travel, not aim. Bank around the keeper instead of changing shoulders on every shot.
    var _id = player.lantern;
    var _beat = world_tick * (1.8 + .24 * _id) + 83 * _id;
    if (abs(keeper_dx) + abs(keeper_dy) > .1) {
        lantern_rest = 0;
        var _trail = point_direction(0, 0, -keeper_dx, -keeper_dy) + (_id mod 2 == 0 ? 31 : -31);
        lantern_angle += clamp(angle_difference(_trail, lantern_angle), -4, 4);
    } else lantern_rest = min(60, lantern_rest + 1);

    var _idle = lantern_rest / 60;
    var _angle = lantern_angle + dsin(_beat) * (6 + 21 * _idle);
    var _radius = 36 + 6 * _idle + 4 * dcos(_beat * .69);
    var _tx = player.px + lengthdir_x(_radius, _angle);
    var _ty = player.py + lengthdir_y(_radius, _angle) + 3 * dsin(_beat * 2);
    // Steer away from the wall before the resting spot collapses onto the keeper.
    if (_tx < KEEP_LEFT + 6 || _tx > KEEP_RIGHT - 6 || _ty < KEEP_TOP + 6 || _ty > KEEP_BOTTOM - 6) {
        lantern_angle += clamp(angle_difference(point_direction(player.px, player.py, 240, KEEP_MID_Y), lantern_angle), -6, 6);
    }
    var _dx = lantern_x - player.px;
    var _dy = lantern_y - player.py;
    var _distance = sqrt(_dx * _dx + _dy * _dy);
    var _push = max(0, 29 - _distance) * .095 / max(1, _distance);
    var _spring = _id == LK_LANTERN.Moth ? .031 : .023;
    lantern_vx = lantern_vx * .78 + (_tx - lantern_x) * _spring + _dx * _push;
    lantern_vy = lantern_vy * .78 + (_ty - lantern_y) * _spring + _dy * _push;
    var _speed = sqrt(sqr(lantern_vx) + sqr(lantern_vy));
    var _limit = clamp(3.6 + (_distance - 60) * .06, 3.6, 8);
    var _scale = min(1, _limit / max(.01, _speed));
    lantern_vx *= _scale;
    lantern_vy *= _scale;
    lantern_x = clamp(lantern_x + lantern_vx, KEEP_LEFT + 4, KEEP_RIGHT - 4);
    lantern_y = clamp(lantern_y + lantern_vy, KEEP_TOP + 4, KEEP_BOTTOM - 4);
}

function lk_lantern_follow() {
    if (player.lantern < 0) return;
    if (cell.clear) bond_until = 0;
    if (world_tick < bond_until) {
        if (player.bond == LK_BOND.Thread) lk_bond_sweep();
    } else {
        lk_lantern_drift();
    }
    lantern_flash = max(0, lantern_flash - 1);
    if (lantern_volley <= 0 || cell.clear) return;
    lantern_volley--;
    if (lantern_volley mod 30 != 0) return;
    var _target = player.target;
    if (is_undefined(_target) || !_target.alive || _target.emerge > 9) {
        _target = lk_lantern_target(lantern_x, lantern_y, 480);
    }
    if (is_undefined(_target)) return;
    var _angle = point_direction(lantern_x, lantern_y, _target.px, _target.py);
    lk_shot(true, lantern_x, lantern_y, _angle, 7, lk_lantern_power(player.lantern), C_MINT, LK_SHOT.Pierce);
    // Count a volley once, and only if at least one bolt found a target.
    if (!lantern_fired) {
        lantern_fired = true;
        lk_lantern_proc();
    } else lantern_flash = 9;
}

function lk_lantern_lines(_id) {
    var _n = string(lk_lantern_power(_id));
    switch (_id) {
        case LK_LANTERN.Bellfin:
            return ["CATCH A SHOT WITH STEP", "TO FIRE " + _n + " PIERCING SHARDS", "AND RESTORE " + _n + " EN."];
        case LK_LANTERN.Fox:
            return ["STEP LEAVES A FLAME.", "AFTER 0.4S IT BURSTS FOR", _n + " DAMAGE TO NEARBY FOES."];
        case LK_LANTERN.Moth:
            return ["SWAP AFTER A WEAPON HIT", "TO ZAP UP TO TWO FOES.", _n + " DAMAGE EACH / 2S RECHARGE"];
        case LK_LANTERN.Beetle:
            return ["YOUR SKILL CALLS 3S OF", "AUTO-AIMED PIERCING BOLTS.", _n + " DAMAGE EVERY 0.5S"];
    }
}

function lk_lantern_reminder() {
    var _item = lanterns[player.lantern];
    var _growth = lk_lantern_growth();
    var _next = _growth == 2 ? "MAX" : "GROWS AT DEPTH " + (_growth == 0 ? "3" : "6");
    if (player.bond != LK_BOND.None) _next = lk_bond_name(player.bond);
    lk_text_center(_item.name + "  /  " + _next, 313, 198, _item.tint);
    lk_draw_text_lines(lk_lantern_lines(player.lantern), 313, 211, C_PAPER);
}

function lk_lantern_cards() {
    var _bond = player.lantern >= 0;
    lk_rect(58, 10, 422, 47, C_INK);
    lk_text_center(_bond ? "BIND THE FLAME" : "LIGHT THE LANTERN", 240, 15, C_GOLD, true);
    lk_ornament(68, 22, 148, C_GOLD);
    lk_ornament(332, 22, 412, C_GOLD);
    lk_text_center(_bond ? "STEP TO PLANT YOUR LANTERN FOR 2 SECONDS" : "CHOOSE ONE COMPANION FOR THIS RUN", 240, 34, C_PAPER);
    for (var _i = 0; _i < 2; _i++) {
        var _id = _bond ? player.lantern : lantern_options[_i];
        var _tint = _bond ? (_i == 0 ? C_GOLD : C_LILAC) : lanterns[_id].tint;
        var _x = lk_lantern_center(_i);
        var _hot = selected == _i;
        var _left = _x - LK_LANTERN_HALF;
        var _right = _x + LK_LANTERN_HALF;
        lk_panel(_left, LK_LANTERN_TOP, _right, LK_LANTERN_BOTTOM, _hot, _tint);
        if (_hot) {
            lk_border(_left - 2, LK_LANTERN_TOP - 2, _right + 2, LK_LANTERN_BOTTOM + 2, _tint);
            lk_diamond(_x, LK_LANTERN_BOTTOM, 5, _tint);
            lk_diamond(_x, LK_LANTERN_BOTTOM, 2, C_INK);
        }
        lk_rect(_left + 4, 59, _right - 4, 131, merge_color(C_INK, _tint, _hot ? .12 : .05));
        lk_glow(_x, 96, 42, _tint, _hot ? .64 : .34);
        for (var _j = 0; _j < 10; _j++) {
            var _spark = tick + 91 * _j;
            var _sx = _x + (45 + _j * 17 mod 32) * (_j mod 2 == 0 ? 1 : -1);
            draw_set_alpha(.5 + .4 * dsin(_spark * 3));
            lk_diamond(_sx, 123 - (_spark div 3) mod 54, 1 + (_j mod 3 == 0), _tint);
        }
        draw_set_alpha(1);
        if (_bond) {
            var _arc = round(dsin(tick * 3) * 23);
            if (_i == 0) {
                lk_line(_x - 34, 96, _x + 48, 96 + _arc, C_GOLD);
                lk_diamond(_x + 48, 96 + _arc, 6, C_GOLD);
                lk_diamond(_x + 48, 96 + _arc, 3, C_PAPER);
            } else {
                for (var _k = 0; _k < 3; _k++) {
                    var _sx = _x - 12 + (tick * 2 + 28 * _k) mod 84;
                    lk_line(_sx - 8, 96, _sx, 96, _tint);
                    lk_diamond(_sx, 96, 3, C_PAPER);
                }
            }
        }
        lk_lantern_sprite(_id, _x - (_bond ? 34 : 0), 95 + round(dsin(tick * 4 + _i * 90) * 2), true);
        lk_text_center(_bond ? lk_bond_name(lantern_options[_i]) : lanterns[_id].name, _x, 137, _tint, true);
        lk_ornament(_x - 55, 155, _x + 55, _hot ? _tint : C_EDGE);
        var _lines = lk_lantern_lines(_id);
        if (_bond) _lines = _i == 0 ? ["SWEEP THE TETHER THROUGH", "FOES TO SLOW AND CUT EACH", "ONCE FOR " + string(9 + 3 * lk_lantern_growth()) + " DAMAGE."]
            : ["FIRE TO MAKE YOUR LANTERN", "PIERCE FROM A SECOND ANGLE.", string(4 + lk_lantern_growth()) + " DAMAGE / 0.4S RECHARGE"];
        for (var _j = 0; _j < 3; _j++) lk_text_center(_lines[_j], _x, 162 + _j * 13, C_PAPER);
    }
    lk_rect(82, 219, 398, 255, C_INK);
    lk_text_center(_bond ? "KEEP YOUR COMPANION AND ADD ONE POWER" : "GROWS AT DEPTHS 3 AND 6", 240, 222, C_MUTED);
    lk_text_center(pad >= 0 ? "D-PAD  SELECT      A  LIGHT" : "A / D  SELECT     ENTER / E  LIGHT     OR CLICK", 240, 240, C_GOLD);
}

// Each portrait and miniature has a moving back layer (fins, tail or wings)
// and a fixed front. Coordinates are in sprite pixels relative to its centre.
function lk_lantern_catalog() {
    var _items = [
        {name: "BELLFIN", tint: C_BLUE, accent: C_TEAL, base: 8, gain: 2,
            back: [-8, 1, [
                ".443..3..3..344.", "..543.4..4.345..", "...54.3..3.45...",
                "...84.4..4.48...", "..84..5..5..48..", "..4..84..48..4..",
                ".5...4....4...5.", "....5......5...."]],
            front: [-10, -9, [
                "........1111........", "......11855811......", ".....1856654481.....",
                "....185654444481....", "...18554447444481...", "...15444476744441...",
                "..1844334474433441..", ".818431134443113418.", "85443161233216134458",
                ".854331122221133458.", "..8554433333344558..", "...18855444455881...",
                "......18855881......", "........1661........"]],
            tiny_back: [-4, 1, ["4.3..3.4", ".45..54.", "4.3..3.4", "..5..5.."]],
            tiny: [-5, -5, ["...8558...", "..564444..", ".55477443.", ".44144143.", "8441331448", ".85544558.", "...8668..."]] },
        {name: "KILN FOX", tint: $60A4FF, accent: C_PINK, base: 7, gain: 3,
            back: [-12, -6, [
                "....61.....", "...651.....", "..6651.....", ".66551.....",
                ".655551....", "15544751...", "154444751..", "154484471..",
                "1844884471.", ".1843884471", "..18333881.", "...111111.."]],
            front: [-5, -9, [
                ".1..........1.", ".41........14.", ".471......174.", ".481411114184.",
                ".482444444284.", ".443445544344.", ".434447744434.", "14421144112441",
                "15416144161451", ".556116611655.", "..1566116651..", "...14655641...",
                "...18477481...", "..184476741...", "..143456431...", "..183455481...",
                "...16611661...", "....11..11...."]],
            tiny_back: [-5, -3, [".6..", "65..", "654.", "444.", "8444", ".388"]],
            tiny: [-2, -5, ["4.....4", "47...74", "4447444", "4114114", "5611165", ".56165.", ".44744.", ".38583.", ".6...6."]] },
        {name: "STORM MOTH", tint: C_LILAC, accent: C_BLUE, base: 6, gain: 2,
            back: [-12, -7, [
                "4554................4554", "854454............454458", "38444554........45544483",
                "338334454......454433833", ".342238454....454832243.", ".8427638454..4548367248.",
                "..432238484..484832234..", "..834483343..343384438..", "...83344533..33544338...",
                ".....255342..243552.....", "....8454833..3384548....", "...8433834....4383348...",
                "...8327344....4437238...", "...833248......842338...", "....8448........8448....",
                "....84............48...."]],
            front: [-5, -9, [
                ".7......7.", "..6....6..", "...5..5...", "....11....", "...1661...",
                "..125521..", "..161161..", "...1881...", "...5775...", "...1661...",
                "...2442...", "...1661...", "....33....", "....88....", "....55....", "....7....."]],
            tiny_back: [-5, -3, ["54......45", "484....484", "3744..4473", ".384..483.", "..44..44..", ".438..834.", ".84....48."]],
            tiny: [-2, -5, ["7..7", ".66.", ".33.", ".66.", ".77.", ".55.", ".33.", ".66."]] },
        {name: "BRIAR BEETLE", tint: C_MINT, accent: C_TEAL, base: 3, gain: 1,
            back: [-10, -4, [
                "..54............45..", "18548..........84581", ".18448........84481.",
                "..18848......84881..", "....184......481....", ".81.184......481.18.",
                "..18188......88181..", "...181........181...", "....18........81....",
                "...81..........18...", "..84............48.."]],
            front: [-7, -9, [
                "...7......7...", "..17......71..", "..176....671..", "..1277..7721..",
                "...12811821...", "....133331....", "...12833821...", "...16122161...",
                "..1122112211..", ".145547745541.", ".454416614454.", "15443177134451",
                "14483122138441", "14834122143841", ".834412214438.", ".183312213381.",
                "..1881221881..", "....111111...."]],
            tiny_back: [-5, -2, ["48......84", ".48....84.", "..........", ".83....38.", "8........8"]],
            tiny: [-4, -5, [".7....7.", ".176671.", "..1881..", ".161161.", ".455554.", "54477445", "43811834", ".481184.", "..3113.."]] }
    ];
    for (var _i = 0; _i < array_length(_items); _i++) {
        var _item = _items[_i];
        var _c = _item.tint;
        _item.palette = [0, C_INK, merge_color(C_INK, _c, .24), merge_color(C_INK, _c, .6),
            _c, merge_color(_c, C_PAPER, .55), C_PAPER, C_GOLD, _item.accent];
    }
    return _items;
}

function lk_lantern_layer(_layer, _x, _y, _scale, _palette) {
    _x += _layer[0] * _scale;
    _y += _layer[1] * _scale;
    var _rows = _layer[2];
    for (var _r = 0; _r < array_length(_rows); _r++) {
        var _row = _rows[_r];
        var _len = string_length(_row);
        for (var _i = 1; _i <= _len; _i++) {
            var _pixel = string_char_at(_row, _i);
            if (_pixel == ".") continue;
            var _left = _x + (_i - 1) * _scale;
            while (_i < _len && string_char_at(_row, _i + 1) == _pixel) _i++;
            lk_rect(_left, _y, _x + _i * _scale - 1, _y + _scale - 1, _palette[ord(_pixel) - 48]);
        }
        _y += _scale;
    }
}

function lk_lantern_sprite(_id, _x, _y, _portrait) {
    var _item = lanterns[_id];
    var _scale = _portrait ? 3 : 1;
    var _clock = _portrait ? tick : world_tick;
    var _beat = round(dsin(_clock * (_id == LK_LANTERN.Moth ? 16 : 7))) * _scale;
    var _fins = _id == LK_LANTERN.Bellfin;
    lk_lantern_layer(_portrait ? _item.back : _item.tiny_back,
        _x + (_fins ? _beat : 0), _y + (_fins ? 0 : _beat), _scale, _item.palette);
    lk_lantern_layer(_portrait ? _item.front : _item.tiny, _x, _y, _scale, _item.palette);
}

function lk_lantern_draw(_xx, _yy) {
    var _x = round(lantern_x + _xx);
    var _y = round(lantern_y + _yy) - 5;
    var _tint = lanterns[player.lantern].tint;
    var _flare = lantern_flash / 12;
    if (world_tick < bond_until && !cell.clear) {
        var _thread = player.bond == LK_BOND.Thread;
        var _color = _thread ? C_GOLD : C_LILAC;
        var _px = player.px + _xx;
        var _py = player.py + _yy - 5;
        if (_thread) {
            var _lit = world_tick < thread_flash_until;
            var _edge = _lit ? C_GOLD : C_INK;
            var _ox = abs(_px - _x) < abs(_py - _y) ? 1 : 0;
            var _oy = 1 - _ox;
            lk_line(_x - _ox, _y - _oy, _px - _ox, _py - _oy, _edge);
            lk_line(_x + _ox, _y + _oy, _px + _ox, _py + _oy, _edge);
            lk_line(_x, _y, _px, _py, _lit ? C_PAPER : C_GOLD);
            if (_lit) {
                var _pulse = (thread_flash_until - world_tick) / 14;
                lk_diamond(lerp(_x, _px, _pulse), lerp(_y, _py, _pulse), 4, C_PAPER);
            }
        }
        for (var _i = 0; _i < 6; _i++) {
            var _t = ((bond_until - world_tick + _i * 20) mod 120) / 120;
            lk_diamond(lerp(_x, _px, _t), lerp(_y, _py, _t), 1, _thread ? C_PAPER : _color);
        }
        for (var _i = 0; _i < ceil((bond_until - world_tick) / 15); _i++) {
            lk_diamond(_x + lengthdir_x(10, _i * 45), _y + lengthdir_y(10, _i * 45), 1, _color);
        }
    }
    if (lantern_proc_until > world_tick) {
        var _fade = (lantern_proc_until - world_tick) / 30;
        var _radius = round(25 - _fade * 15);
        lk_glow(_x, _y, _radius + 7, _tint, _fade);
        draw_set_alpha(_fade);
        draw_circle(_x, _y, _radius, true);
        for (var _i = 0; _i < 4; _i++) {
            var _angle = world_tick * 4 + _i * 90;
            lk_diamond(_x + lengthdir_x(_radius, _angle), _y + lengthdir_y(_radius, _angle), 2, C_PAPER);
        }
        draw_set_alpha(1);
    }
    lk_glow(_x, _y, 10 + _flare * 6, _tint, (cell.clear ? .52 : .28) + _flare);
    lk_lantern_sprite(player.lantern, _x, _y, false);
    if (lantern_flash > 0) {
        draw_set_alpha(min(1, _flare));
        lk_diamond(_x, _y, 5, C_PAPER);
        draw_set_alpha(1);
    }
    if (!cell.clear && lantern_armed && world_tick >= lantern_ready_at) {
        lk_diamond(_x, _y - 8, 2 + (world_tick mod 24 < 6), C_GOLD);
        lk_rect(_x, _y - 8, _x, _y - 8, C_PAPER);
    }
}
