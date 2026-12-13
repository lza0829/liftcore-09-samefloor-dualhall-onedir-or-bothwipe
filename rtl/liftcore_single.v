`include "liftcore_defs.vh"

module liftcore_single (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [2:0]  init_floor,
    input  wire [15:0] policy_cfg,
    input  wire [7:0]  hall_up_set,
    input  wire [7:0]  hall_dn_set,
    input  wire [7:0]  car_call_set,
    input  wire [7:0]  car_double_tap,
    input  wire [7:0]  weight_pct_in,
    input  wire        beam_blocked_in,
    input  wire        open_btn_hold,
    input  wire        close_btn_pulse,
    input  wire        fire_signal_in,
    input  wire        overtravel_fault_in,
    input  wire        fault_force_unzone_open,
    input  wire        fault_force_open_move,
    input  wire        fault_lock_short_stuck,
    input  wire        manual_reset,
    output wire [2:0]  cur_floor,
    output reg  [1:0]  cur_dir,
    output wire [2:0]  door_state,
    output wire        in_door_zone,
    output wire        door_is_locked,
    output wire [1:0]  load_grade,
    output wire [1:0]  fire_state,
    output wire        safety_locked,
    output wire [3:0]  safety_fault_code,
    output wire        endstop_tripped,
    output wire        final_motor_up,
    output wire        final_motor_dn,
    output wire        final_door_open_drive,
    output wire        brake_engaged,
    output wire        overload_buzzer,
    output wire        nudge_buzzer_on,
    output wire [7:0]  hall_up_bmp,
    output wire [7:0]  hall_dn_bmp,
    output wire [7:0]  car_call_bmp,
    output wire [15:0] cnt_floors_moved,
    output wire [15:0] cnt_door_stops,
    output wire [15:0] cnt_full_bypass,
    output wire [15:0] cnt_curtain_saves,
    output wire [15:0] cnt_fire_ticks,
    output wire [15:0] cnt_safety_trips
);
    wire [1:0] next_dir;
    wire       stop_here_req;
    wire       clear_car_here;
    wire       clear_up_here;
    wire       clear_dn_here;
    wire       bypass_hall_event;
    wire [3:0] travel_sub_tick;
    wire       floor_arrived_pulse;
    wire       full_load_bypass;
    wire       overload_hold_door;
    wire       reopen_trigger;
    wire       nudge_mode_req;
    wire       stuck_open_req;
    wire [3:0] block_streak_cnt;
    wire       cand_door_open_act;
    wire       stop_serviced_pulse;
    wire       fire_active;
    wire [2:0] fire_target_floor;
    wire       wipe_calls_pulse;
    wire       fire_force_close;
    wire       fire_keep_base_open;
    wire       idle_homing_req;
    wire [7:0] idle_quiet_ticks;
    wire       allow_motor_up;
    wire       allow_motor_dn;
    wire       top_limit_active;
    wire       bot_limit_active;
    wire       safety_hit_now;

    wire do_stop_open = in_door_zone && stop_here_req && !safety_locked;
    wire do_clear_car = do_stop_open && clear_car_here;
    wire do_clear_up  = do_stop_open && clear_up_here;
    wire do_clear_dn  = do_stop_open && clear_dn_here;

    wire any_pending_call = (hall_up_bmp != 8'd0) || (hall_dn_bmp != 8'd0) || (car_call_bmp != 8'd0);
    wire same_floor_rehall = hall_up_set[cur_floor] || hall_dn_set[cur_floor];

    // 轿厢方向状态寄存器：仅在平层或空闲时切换方向，层间行驶途中保持当前方向至下一平层
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cur_dir <= `DIR_IDLE;
        end else if (safety_locked) begin
            cur_dir <= `DIR_IDLE;
        end else if (in_door_zone && door_is_locked) begin
            cur_dir <= next_dir;
        end else if (in_door_zone && !door_is_locked && (next_dir != `DIR_IDLE)) begin
            cur_dir <= next_dir;
        end
    end

    wire req_move_up = door_is_locked && !do_stop_open && !overload_hold_door &&
                       ((in_door_zone ? next_dir : cur_dir) == `DIR_UP);
    wire req_move_dn = door_is_locked && !do_stop_open && !overload_hold_door &&
                       ((in_door_zone ? next_dir : cur_dir) == `DIR_DOWN);

    call_bitmap_reg u_calls (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .hall_up_set             (hall_up_set),
        .hall_dn_set             (hall_dn_set),
        .car_call_set            (car_call_set),
        .car_double_tap          (car_double_tap),
        .cur_floor               (cur_floor),
        .in_door_zone            (in_door_zone),
        .clear_cur_car           (do_clear_car),
        .clear_cur_up            (do_clear_up),
        .clear_cur_dn            (do_clear_dn),
        .wipe_all_calls          (wipe_calls_pulse),
        .full_load_active        (full_load_bypass),
        .policy_full_wipe_hall   (policy_cfg[0]),
        .policy_allow_cancel_car (policy_cfg[3]),
        .hall_up_bmp             (hall_up_bmp),
        .hall_dn_bmp             (hall_dn_bmp),
        .car_call_bmp            (car_call_bmp)
    );

    look_dir_scanner u_scanner (
        .cur_floor               (cur_floor),
        .cur_dir                 (cur_dir),
        .hall_up_bmp             (hall_up_bmp),
        .hall_dn_bmp             (hall_dn_bmp),
        .car_call_bmp            (car_call_bmp),
        .full_load_active        (full_load_bypass),
        .fire_active             (fire_active),
        .fire_target_floor       (fire_target_floor),
        .idle_homing_req         (idle_homing_req),
        .policy_far_rev_turn_now (policy_cfg[4]),
        .next_dir                (next_dir),
        .stop_here_req           (stop_here_req),
        .clear_car_here          (clear_car_here),
        .clear_up_here           (clear_up_here),
        .clear_dn_here           (clear_dn_here),
        .bypass_hall_event       (bypass_hall_event)
    );

    limit_endstop_guard u_endstop (
        .clk                      (clk),
        .rst_n                    (rst_n),
        .cur_floor                (cur_floor),
        .req_motor_up             (req_move_up),
        .req_motor_dn             (req_move_dn),
        .overtravel_fault_in      (overtravel_fault_in),
        .manual_reset             (manual_reset),
        .policy_endstop_lock_halt (policy_cfg[11]),
        .allow_motor_up           (allow_motor_up),
        .allow_motor_dn           (allow_motor_dn),
        .top_limit_active         (top_limit_active),
        .bot_limit_active         (bot_limit_active),
        .endstop_tripped          (endstop_tripped)
    );

    load_weigh_unit u_weigh (
        .weight_pct_in             (weight_pct_in),
        .door_is_locked            (door_is_locked),
        .policy_inmotion_over_halt (policy_cfg[12]),
        .load_grade                (load_grade),
        .full_load_bypass          (full_load_bypass),
        .overload_hold_door        (overload_hold_door),
        .overload_buzzer           (overload_buzzer)
    );

    curtain_reopen_ctrl u_curtain (
        .clk                         (clk),
        .rst_n                       (rst_n),
        .door_state                  (door_state),
        .beam_blocked_in             (beam_blocked_in),
        .fire_force_close            (fire_force_close),
        .policy_longblock_stuck_open (policy_cfg[1]),
        .reopen_trigger              (reopen_trigger),
        .nudge_mode_req              (nudge_mode_req),
        .stuck_open_req              (stuck_open_req),
        .block_streak_cnt            (block_streak_cnt)
    );

    door_lock_fsm u_door (
        .clk                       (clk),
        .rst_n                     (rst_n),
        .in_door_zone              (in_door_zone),
        .stop_open_req             (do_stop_open),
        .open_btn_hold             (open_btn_hold),
        .close_btn_pulse           (close_btn_pulse),
        .same_floor_rehall         (same_floor_rehall),
        .overload_hold_door        (overload_hold_door),
        .reopen_trigger            (reopen_trigger),
        .nudge_mode_req            (nudge_mode_req),
        .stuck_open_req            (stuck_open_req),
        .fire_keep_base_open       (fire_keep_base_open),
        .safety_locked             (safety_locked),
        .manual_reset              (manual_reset),
        .policy_cap_open_hold      (policy_cfg[7]),
        .policy_late_rehall_reopen (policy_cfg[9]),
        .door_state                (door_state),
        .door_is_locked            (door_is_locked),
        .cand_door_open_act        (cand_door_open_act),
        .nudge_buzzer_on           (nudge_buzzer_on),
        .stop_serviced_pulse       (stop_serviced_pulse)
    );

    fire_homing_ctrl u_fire (
        .clk                   (clk),
        .rst_n                 (rst_n),
        .fire_signal_in        (fire_signal_in),
        .cur_floor             (cur_floor),
        .cur_dir               (cur_dir),
        .in_door_zone          (in_door_zone),
        .door_state            (door_state),
        .policy_fire_near_evac (policy_cfg[2]),
        .fire_state            (fire_state),
        .fire_active           (fire_active),
        .fire_target_floor     (fire_target_floor),
        .wipe_calls_pulse      (wipe_calls_pulse),
        .fire_force_close      (fire_force_close),
        .fire_keep_base_open   (fire_keep_base_open)
    );

    idle_park_timer u_idle (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .cur_dir                 (cur_dir),
        .door_is_locked          (door_is_locked),
        .cur_floor               (cur_floor),
        .any_pending_call        (any_pending_call),
        .fire_active             (fire_active),
        .safety_locked           (safety_locked),
        .policy_idle_return_base (policy_cfg[5]),
        .idle_homing_req         (idle_homing_req),
        .idle_quiet_ticks        (idle_quiet_ticks)
    );

    safety_chain_monitor u_safety (
        .clk                        (clk),
        .rst_n                      (rst_n),
        .in_door_zone               (in_door_zone),
        .door_is_locked             (door_is_locked),
        .cand_door_open_act         (cand_door_open_act),
        .cand_motor_up              (allow_motor_up),
        .cand_motor_dn              (allow_motor_dn),
        .fault_force_unzone_open    (fault_force_unzone_open),
        .fault_force_open_move      (fault_force_open_move),
        .fault_lock_short_stuck     (fault_lock_short_stuck),
        .manual_reset               (manual_reset),
        .policy_short_check_on_move (policy_cfg[6]),
        .safety_hit_now             (safety_hit_now),
        .safety_locked              (safety_locked),
        .safety_fault_code          (safety_fault_code),
        .final_motor_up             (final_motor_up),
        .final_motor_dn             (final_motor_dn),
        .final_door_open_drive      (final_door_open_drive),
        .brake_engaged              (brake_engaged)
    );

    shaft_pos_tracker u_shaft (
        .clk                 (clk),
        .rst_n               (rst_n),
        .init_floor          (init_floor),
        .motor_up_en         (final_motor_up),
        .motor_dn_en         (final_motor_dn),
        .cur_floor           (cur_floor),
        .travel_sub_tick     (travel_sub_tick),
        .in_door_zone        (in_door_zone),
        .floor_arrived_pulse (floor_arrived_pulse)
    );

    lift_telemetry u_telem (
        .clk                 (clk),
        .rst_n               (rst_n),
        .floor_arrived_pulse (floor_arrived_pulse),
        .stop_serviced_pulse (stop_serviced_pulse),
        .bypass_hall_event   (bypass_hall_event),
        .reopen_trigger      (reopen_trigger),
        .fire_active         (fire_active),
        .safety_hit_now      (safety_hit_now),
        .cnt_floors_moved    (cnt_floors_moved),
        .cnt_door_stops      (cnt_door_stops),
        .cnt_full_bypass     (cnt_full_bypass),
        .cnt_curtain_saves   (cnt_curtain_saves),
        .cnt_fire_ticks      (cnt_fire_ticks),
        .cnt_safety_trips    (cnt_safety_trips)
    );
endmodule
