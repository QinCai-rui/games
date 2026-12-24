function lk_field(_x, _y, _kind, _wait, _power, _radius, _color, _hostile = false, _angle = 0, _weapon_id = -1) {
    var _duration = [142, 22, 185, 6, 0, 16, 150, 2, 117][_kind];
    if (_weapon_id == LK_ARM.Kite) _duration = 154;
    if (_weapon_id == LK_ARM.Spark) _duration = 151;
    if (_hostile && _kind == 1) _wait += 6;
    var _field = {px: clamp(_x, KEEP_LEFT + 8, KEEP_RIGHT - 8), py: clamp(_y, KEEP_TOP + 8, KEEP_BOTTOM - 8),
        kind: _kind, life: _duration + _wait, duration: _duration, radius: _radius, reach: _radius,
        power: _power, color: _color, hostile: _hostile, shot_angle: _angle, windup: _wait, weapon_id: _weapon_id,
        cadence: _weapon_id == LK_ARM.Kite ? 15 : (_weapon_id == LK_ARM.Spark ? 36 : 28),
        stacks: 1, tick: 0, hit_list: []};
    lk_armory_field(_field);
    array_push(fields, _field);
    return _field;
}

function lk_lane(_x, _y, _end_x, _end_y, _width, _wait, _duration, _power, _color,
    _owner = undefined, _first = undefined, _second = undefined) {
    array_push(fields, {px: _x, py: _y, end_x: _end_x, end_y: _end_y, radius: _width,
        windup: _wait, duration: _duration, life: _duration + _wait, power: _power,
        kind: 4, hostile: true, color: _color, owner: _owner, first: _first, second: _second});
}

function lk_lane_step(_lane, _age) {
    if (!is_undefined(_lane.owner) && !_lane.owner.alive) return false;
    if (!is_undefined(_lane.first)) {
        if (!_lane.first.alive || !_lane.second.alive) return false;
        _lane.px = _lane.first.px;
        _lane.py = _lane.first.py;
        _lane.end_x = _lane.second.px;
        _lane.end_y = _lane.second.py;
    }
    if (_age == 0) lk_sound(snd_zap, .84);
    if (_age >= 0) {
        var _dx = _lane.end_x - _lane.px;
        var _dy = _lane.end_y - _lane.py;
        var _projection = ((player.px - _lane.px) * _dx + (player.py - _lane.py) * _dy);
        var _t = clamp(_projection / max(1, _dx * _dx + _dy * _dy), 0, 1);
        if (point_distance(player.px, player.py, _lane.px + _t * _dx, _lane.py + _t * _dy) <= _lane.radius) {
            lk_player_hurt(_lane.power, "CROSSFIRE LANE");
        }
    }
    return true;
}

function lk_field_step(_field) {
    _field.life -= 1;
    if (_field.life < 0) return false;
    var _age = _field.duration - _field.life;
    if (_field.kind == 4) return lk_lane_step(_field, _age);
    if (_age < 0) return true;
    if (_field.kind >= LK_FORGED_FIELD.Ring) return lk_forged_field_step(_field, _age);
    if (_field.kind == 2) {
        if (_age mod _field.cadence == 0 && !lk_forged_beacon_tick(_field)) lk_beacon_tick(_field);
        return true;
    }
    if (_field.kind == 3) {
        if (_age == 0) {
            lk_shot(true, _field.px, _field.py, _field.shot_angle, 7.7, _field.power, _field.color, LK_SHOT.Echo);
            lk_sound(snd_fire, 1.37);
        }
        return true;
    }
    if (_age == 0) {
        lk_ring(_field.px, _field.py, _field.color, _field.radius + 6, 21);
        lk_sparks(_field.px, _field.py - 6, _field.color, 16, 2);
        lk_sound(_field.hostile ? snd_heavy : snd_zap, _field.kind == 0 ? .84 : 1);
        if (_field.kind == 1) shaking = max(shaking, 4);
    }
    if (_age mod 27 != 0) return true;
    if (_field.hostile) {
        if (point_distance(player.px, player.py, _field.px, _field.py) < _field.radius + 3) {
            lk_player_hurt(_field.power, "GROUND BLAST");
        }
        return true;
    }
    for (var _i = 0; _i < array_length(enemies); _i++) {
        var _enemy = enemies[_i];
        if (point_distance(_enemy.px, _enemy.py, _field.px, _field.py) >= _field.radius + _enemy.radius) continue;
        if (_field.kind == 0) lk_slow_enemy(_enemy, 38);
        var _direction = point_direction(_field.px, _field.py, _enemy.px, _enemy.py);
        lk_enemy_damage(_enemy, _field.power, _direction, true);
    }
    return true;
}

function lk_lane_draw(_lane, _xx, _yy, _age) {
    var _x = _lane.px + _xx;
    var _y = _lane.py + _yy;
    var _end_x = _lane.end_x + _xx;
    var _end_y = _lane.end_y + _yy;
    var _progress = clamp(1 + _age / _lane.windup, 0, 1);
    draw_set_color(_lane.color);
    draw_set_alpha(_age < 0 ? .12 + _progress * .23 : .44);
    draw_line_width(_x, _y, _end_x, _end_y, _lane.radius * 2);
    draw_set_color(merge_color(_lane.color, C_PAPER, .46));
    draw_set_alpha(_age < 0 ? .62 : .95);
    var _n = max(1, ceil(point_distance(_x, _y, _end_x, _end_y) / 12));
    for (var _i = 0; _i < _n; _i++) {
        var _start = (_i + (world_tick mod 12) / 24) / _n;
        var _end = min(1, _start + .58 / _n);
        draw_line_width(lerp(_x, _end_x, _start), lerp(_y, _end_y, _start),
            lerp(_x, _end_x, _end), lerp(_y, _end_y, _end), _age < 0 ? 1 : 3);
    }
    draw_set_alpha(1);
}

function lk_field_draw(_field, _xx, _yy) {
    var _x = round(_field.px + _xx);
    var _y = round(_field.py + _yy);
    var _age = _field.duration - _field.life;
    if (_field.kind == 4) { lk_lane_draw(_field, _xx, _yy, _age); return; }
    if (lk_forged_field_draw(_field, _x, _y, _age)) return;
    var _r = _field.radius;
    var _edge = _field.hostile ? _r + 3 : _r;
    var _height = _field.hostile ? _edge : _r * .64;
    var _color = _field.color;
    var _warning = _age < 0;
    if (_field.kind == 2) {
        lk_diamond(_x, _y - 6, 5, _color);
        lk_line(_x - 5, _y, _x, _y - 5, C_PAPER);
        lk_line(_x, _y - 5, _x + 5, _y, C_PAPER);
        if (_age > 0) lk_glow(_x, _y - 7, 15, _color, .36);
        return;
    }
    if (_field.kind == 3) {
        lk_diamond(_x, _y - 6, _warning ? 2 : 4, C_LILAC);
        return;
    }
    if (_warning && _field.hostile) {
        var _progress = 1 + _age / _field.windup;
        var _fill = _edge * _progress;
        draw_set_color(_color);
        draw_set_alpha(.10 + _progress * .19);
        draw_circle(_x, _y, _edge, false);
        draw_set_alpha(.45 + _progress * .40);
        if (_fill > 1) draw_circle(_x, _y, _fill, true);
        draw_set_color(merge_color(_color, C_PAPER, .38));
        draw_circle(_x, _y, _edge, true);
        lk_line(_x - 4, _y, _x + 4, _y, C_PAPER);
        lk_line(_x, _y - 4, _x, _y + 4, C_PAPER);
        draw_set_alpha(1);
        return;
    }
    if (_warning) {
        draw_set_alpha(.34 + abs(dsin(world_tick * 11)) * .34);
        draw_set_color(_color);
        draw_ellipse(_x - _edge, _y - _height, _x + _edge, _y + _height, true);
        lk_diamond(_x, _y, 3, _color);
        draw_set_alpha(1);
        return;
    }
    var _opacity = min(1, _field.life / 20);
    gpu_set_blendmode(bm_add);
    lk_light(_x, _y - 1, _r * 1.6, _color, (_field.kind == 0 ? .36 : .7) * _opacity, .69);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(.53 * _opacity);
    draw_set_color(_color);
    draw_ellipse(_x - _edge, _y - _height, _x + _edge, _y + _height, true);
    if (_field.kind == 0) {
        for (var _i = 0; _i < 9; _i++) {
            var _rad = (_i * 13 mod _r) * .85;
            var _a = world_tick * (2 + (_i mod 3)) + _i * 89;
            var _bx = _x + lengthdir_x(_rad, _a);
            var _by = _y + lengthdir_y(_rad * .6, _a);
            lk_rect(_bx, _by, _bx + 1, _by + 1, _i mod 3 == 0 ? C_PAPER : _color);
        }
    } else {
        var _size = min(_r, max(2, 11 - _age));
        lk_diamond(_x, _y - max(0, 9 - _age), _size, C_PAPER);
        lk_line(_x + 4, _y - 12, _x + 17, _y - 44, _color);
    }
    draw_set_alpha(1);
}

function lk_guard_shot(_b) {
    if (player.guard <= 0 || mode != LK_MODE.Play) return false;
    if (point_distance(_b.px, _b.py, player.px, player.py) >= 22 + _b.radius) return false;
    var _toward = point_direction(player.px, player.py, _b.px, _b.py);
    if (abs(angle_difference(_toward, player.aim)) > 85) return false;
    _b.friendly = true;
    _b.color = C_BLUE;
    _b.damage = 3;
    _b.speed = max(4.8, _b.speed * 1.3);
    _b.angle = _toward;
    _b.life = 60;
    lk_sparks(_b.px, _b.py - 6, C_BLUE, 5, 1.5);
    if (world_tick mod 3 == 0) lk_sound(snd_shield, 1.25);
    return true;
}

function lk_arc_fx(_x, _y, _to_x, _to_y, _color) {
    array_push(particles, {px: _x, py: _y - 6, tx: _to_x, ty: _to_y - 6, dx: 0, dy: 0,
        life: 11, max_life: 11, color: _color, size: 0, kind: 4, angle: irandom(360)});
}

function lk_arc_draw(_effect, _xx, _yy) {
    var _px = _effect.px + _xx;
    var _py = _effect.py + _yy;
    var _angle = point_direction(_effect.px, _effect.py, _effect.tx, _effect.ty);
    for (var _i = 1; _i <= 5; _i++) {
        var _t = _i / 5;
        var _bend = _i < 5 ? dsin(_effect.angle + _i * 109) * 5 : 0;
        var _x = lerp(_effect.px, _effect.tx, _t) + lengthdir_x(_bend, _angle + 90) + _xx;
        var _y = lerp(_effect.py, _effect.ty, _t) + lengthdir_y(_bend, _angle + 90) + _yy;
        draw_set_color(_effect.color);
        draw_line_width(_px, _py, _x, _y, 3);
        lk_line(_px, _py, _x, _y, C_PAPER);
        _px = _x;
        _py = _y;
    }
}

function lk_chain(_angle, _power) {
    var _xx = player.px;
    var _yy = player.py;
    var _marked = [];
    for (var _order = 0; _order < 4; _order++) {
        var _best = _order == 0 ? 118 : 66;
        var _target = undefined;
        for (var _i = 0; _i < array_length(enemies); _i++) {
            var _enemy = enemies[_i];
            if (!_enemy.alive || _enemy.emerge > 9 || array_contains(_marked, _enemy)) continue;
            var _gap = point_distance(_xx, _yy, _enemy.px, _enemy.py);
            if (_gap >= _best || !lk_line_clear(_xx, _yy, _enemy.px, _enemy.py)) continue;
            if (_order == 0 && abs(angle_difference(point_direction(_xx, _yy, _enemy.px, _enemy.py), _angle)) > 47) continue;
            _best = _gap;
            _target = _enemy;
        }
        if (is_undefined(_target)) {
            if (_order == 0) lk_arc_fx(_xx, _yy, _xx + lengthdir_x(47, _angle), _yy + lengthdir_y(47, _angle), C_BLUE);
            break;
        }
        array_push(_marked, _target);
        lk_arc_fx(_xx, _yy, _target.px, _target.py, C_BLUE);
        lk_enemy_damage(_target, max(2, _power - _order * 2), point_direction(_xx, _yy, _target.px, _target.py), true);
        _xx = _target.px;
        _yy = _target.py;
    }
    lk_sound(snd_zap, random_range(.92, 1.05));
}

function lk_disc_turn(_b) {
    if (_b.returning) return;
    _b.returning = true;
    _b.hit_list = [];
    _b.speed = max(5, _b.speed + .45);
    if (lk_armory_attachment_is(LK_FIT.Return)) {
        _b.speed *= 1.24;
        _b.damage = ceil(_b.damage * 1.3);
    }
}

function lk_lead(_enemy, _speed) {
    var _time = min(31, point_distance(_enemy.px, _enemy.py, player.px, player.py) / _speed);
    return point_direction(_enemy.px, _enemy.py, player.px + move_x * player.move_pace * _time * .50,
        player.py + move_y * player.move_pace * _time * .50);
}

// Commit to one intercept before the warning. A turn or stop after the lock spoils it.
function lk_lock_ahead(_enemy, _speed, _windup) {
    var _x = player.px;
    var _y = player.py;
    repeat (3) {
        var _travel = max(0, point_distance(_enemy.px, _enemy.py, _x, _y) - _enemy.radius) / _speed;
        _x = clamp(player.px + keeper_dx * (_windup + _travel), KEEP_LEFT + 5, KEEP_RIGHT - 5);
        _y = clamp(player.py + keeper_dy * (_windup + _travel), KEEP_TOP + 5, KEEP_BOTTOM - 5);
    }
    return point_direction(_enemy.px, _enemy.py, _x, _y);
}

function lk_charge_step(_e) {
    var _speed = lk_enemy_pace(_e, LK_CHARGE_SPEED) * (_e.slow > 0 ? .53 : 1);
    var _x = _e.px + lengthdir_x(_speed, _e.angle);
    var _y = _e.py + lengthdir_y(_speed, _e.angle);
    if (!lk_keep_bounds(_x, _y, _e.radius, false) || !is_undefined(lk_prop_at(_x, _y, _e.radius))) {
        _e.dash = 0;
        lk_ring(_e.px, _e.py, _e.color, _e.radius + 9, 12);
        return true;
    }
    _e.px = _x;
    _e.py = _y;
    _e.dash -= 1;
    return false;
}

function lk_ram_shell(_e) {
    return depth_no == 2 && _e.guardian == LK_GUARDIAN.Original && _e.tell > 0 && _e.attack mod 3 == 1
        && world_tick >= _e.breach_until;
}

function lk_blink_pending(_e) {
    return _e.tell > 0 && _e.guardian == LK_GUARDIAN.Original
        && ((depth_no == 4 && _e.attack mod 3 == 0) || (depth_no == 5 && _e.attack mod 3 == 1));
}

// Teleports show the landing and lock the volley before the player evades.
function lk_mark_blink(_e, _angle, _radius) {
    _e.echo_x = _e.px;
    _e.echo_y = _e.py;
    for (var _i = 0; _i < 5; _i++) {
        var _a = _angle + [0, 45, -45, 90, -90][_i];
        var _x = clamp(player.px + lengthdir_x(_radius, _a), KEEP_LEFT + 24, KEEP_RIGHT - 24);
        var _y = clamp(player.py + lengthdir_y(_radius, _a), KEEP_TOP + 24, KEEP_BOTTOM - 24);
        if (!is_undefined(lk_prop_at(_x, _y, _e.radius)) || point_distance(_x, _y, player.px, player.py) < 60) continue;
        _e.echo_x = _x;
        _e.echo_y = _y;
        break;
    }
    _e.echo_angle = point_direction(_e.echo_x, _e.echo_y, player.px, player.py);
    lk_ring(_e.echo_x, _e.echo_y, C_LILAC, 24, _e.tell);
}

function lk_blink_strike(_e, _count, _color) {
    // Occupying the mark prevents the jump. Don't materialise on the keeper.
    if (point_distance(_e.echo_x, _e.echo_y, player.px, player.py) < 27) {
        _e.breach_until = max(_e.breach_until, world_tick + 54);
        lk_floater(_e.px, _e.py - 22, "BLINK DENIED", C_MINT);
        lk_sound(snd_breach);
        return;
    }
    var _origin = {px: _e.px, py: _e.py, radius: _e.radius};
    lk_arc_fx(_e.px, _e.py, _e.echo_x, _e.echo_y, C_LILAC);
    _e.px = _e.echo_x;
    _e.py = _e.echo_y;
    lk_enemy_burst(_e, _count, _e.echo_angle, 12, 3.52, _color);
    if (depth_no == 4 && _e.enraged) lk_enemy_burst(_origin, 3, _e.angle, 21, 2.3, C_PINK);
    lk_sound(snd_zap, .78);
}

function lk_champion_step(_e, _toward, _range) {
    var _enraged = _e.enraged;
    if (_e.transition > 0) { _e.transition -= 1; return; }
    if (_e.dash > 0) {
        if (depth_no == 0) {
            if (lk_charge_step(_e)) {
                // Bait Mossjaw into cover to cancel the ring and get a safe melee opening.
                _e.transition = 54;
                // A successful bait always pays off, even if Relay is cooling down.
                _e.breach_until = max(_e.breach_until, world_tick + 54);
                lk_sound(snd_breach, .91);
                _e.cool = 74;
                lk_sparks(_e.px, _e.py - 5, C_GOLD, 16, 1.8);
                lk_sound(snd_blast, .73);
                return;
            }
        } else {
            lk_enemy_walk(_e, 3.25 + floor_no * .26, _e.angle);
            _e.dash -= 1;
        }
        if (_e.dash mod 3 == 0) lk_sparks(_e.px, _e.py - 4, _e.color, 3, 1.35);
        if (_e.dash == 0) {
            lk_enemy_burst(_e, 8 + floor_no * 2, _e.angle, 360 / (8 + floor_no * 2), 2.46, C_PINK);
            lk_ring(_e.px, _e.py, _e.color, 39, 20);
            shaking = max(shaking, 6);
            lk_sound(snd_blast, .84);
        }
        return;
    }
    if (_e.echo > 0) {
        _e.echo -= 1;
        if (_e.echo == 0) {
            lk_enemy_burst(_e, 3, _e.angle + 24, 11, 2.95, C_PINK);
            lk_sound(snd_heavy, .92);
        }
    }
    if (_e.tell > 0) {
        if (_e.tell != 1) return;
        var _move = _e.attack mod lk_boss_rotation(_e);
        switch (floor_no) {
            case 0:
                if (_move == 0) {
                    _e.dash = LK_CHARGE_STEPS;
                    lk_sound(snd_dash, .72);
                } else if (_move == 1) {
                    lk_enemy_burst(_e, 7, _e.angle, 15, 2.61, C_PINK);
                } else if (_move == 2) {
                    // Cut across the keeper's path once, leaving space between the staggered roots.
                    var _speed = point_distance(0, 0, keeper_dx, keeper_dy);
                    var _heading = _speed > .1 ? point_direction(0, 0, keeper_dx, keeper_dy) : _e.angle;
                    lk_bomb_trail(_heading + 90, 3, 16, C_TEAL, 32, min(28, 52 / max(.1, _speed)));
                } else {
                    // Both waves leave the same escape corridor along the locked aim.
                    for (var _wave = 0; _wave < 2; _wave++) {
                        var _reach = 50 + 39 * _wave;
                        for (var _i = 1; _i < 6; _i++) {
                            var _a = _e.angle + _i * 60;
                            lk_field(_e.px + lengthdir_x(_reach, _a), _e.py + lengthdir_y(_reach, _a),
                                1, 28 + 31 * _wave, 2, 16 + _wave * 4, _wave == 0 ? C_MINT : C_TEAL, true);
                        }
                    }
                }
                break;
            case 1:
                if (_move == 0) {
                    lk_bomb_trail(_e.angle + 90, 4, 17, C_GOLD);
                } else if (_move == 1) {
                    if (world_tick < _e.breach_until) {
                        _e.shell_hits = 0;
                        _e.transition = 36;
                        lk_floater(_e.px, _e.py - 22, "MISFIRE", C_MINT);
                        lk_sound(snd_ratchet, .64);
                        break;
                    }
                    // Hits on the closed shell load extra shrapnel. Keep the same escape gap.
                    var _count = 12 + _e.shell_hits * 2;
                    lk_enemy_burst(_e, _count, _e.angle + 180, (360 * 11 / 14) / (_count - 1), 2.28, C_PINK, LK_SHOT.Blast);
                    _e.shell_hits = 0;
                    lk_sound(snd_mortar);
                } else {
                    lk_enemy_burst(_e, 3, _e.angle - 24, 11, 2.95, C_GOLD);
                    _e.echo = _enraged ? 13 : 18;
                }
                break;
            case 2:
                if (_move == 0) {
                    lk_blink_strike(_e, 5, C_LILAC);
                } else if (_move == 1) {
                    lk_enemy_burst(_e, 9, _e.angle + 18, 40, 2.42, C_LILAC, LK_SHOT.Ricochet);
                } else {
                    for (var _i = 0; _i < 4; _i++) {
                        var _a = _e.attack * 20 + _i * 90;
                        lk_field(player.px + lengthdir_x(31, _a), player.py + lengthdir_y(31, _a),
                            1, 31 + _i * 5, 2, _enraged ? 27 : 22, C_LILAC, true);
                    }
                }
                break;
        }
        _e.attack += 1;
        _e.cool = _enraged ? 40 : 54;
        return;
    }
    if (_e.cool <= 0) {
        // Lock the phase before the tell so the move can't change during its windup.
        _e.enraged = _e.hp <= _e.max_hp * .51;
        _e.angle = lk_lead(_e, 3.1);
        _e.tell = _e.enraged ? 22 : 29;
        if (depth_no == 2 && _e.attack mod 3 == 1) _e.tell = 42;
        if (depth_no == 4 && _e.attack mod 3 == 0) {
            _e.tell = 38;
            lk_mark_blink(_e, _toward, 84);
        }
        if (depth_no == 0) {
            var _move = _e.attack mod lk_boss_rotation(_e);
            if (_move == 0) _e.angle = lk_lock_ahead(_e, lk_enemy_pace(_e, LK_CHARGE_SPEED), _e.tell);
            if (_move == 1) {
                // The thorns fan toward the old position as roots erupt in the running lane.
                var _wait = _e.tell + (_e.enraged ? 11 : 19);
                lk_field(player.px + keeper_dx * _wait, player.py + keeper_dy * _wait, 1, _wait - 6, 2, 23, C_TEAL, true);
            }
        }
        lk_charge_sound(_e);
        lk_ring(_e.px, _e.py, _e.color, 25, _e.tell);
    } else if (_range > 45) {
        lk_enemy_walk(_e, 1.05 + floor_no * .16, _toward + dsin(world_tick * 4) * 21);
    }
}
