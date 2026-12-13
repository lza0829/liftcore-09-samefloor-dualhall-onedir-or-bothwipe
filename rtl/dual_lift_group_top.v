`include "liftcore_defs.vh"

module dual_lift_group_top (
    input  wire        clk,
    input  wire        rst_n,
    // 公共厅外呼梯输入（群控派单）
    input  wire [7:0]  shared_hall_up_in,
    input  wire [7:0]  shared_hall_dn_in,
    // 主梯甲输入
    input  wire [2:0]  a_init_floor,
    input  wire [15:0] a_policy_cfg,
    input  wire [7:0]  a_car_call_set,
    input  wire [7:0]  a_car_double_tap,
    input  wire [7:0]  a_weight_pct_in,
    input  wire        a_beam_blocked_in,
    input  wire        a_open_btn_hold,
    input  wire        a_close_btn_pulse,
    input  wire        a_fire_signal_in,
    input  wire        a_overtravel_fault_in,
    input  wire        a_fault_unzone_open,
    input  wire        a_fault_open_move,
    input  wire        a_fault_lock_short,
    input  wire        a_manual_reset,
    // 邻梯乙输入
    input  wire [2:0]  b_init_floor,
    input  wire [15:0] b_policy_cfg,
    input  wire [7:0]  b_car_call_set,
    input  wire [7:0]  b_car_double_tap,
    input  wire [7:0]  b_weight_pct_in,
    input  wire        b_beam_blocked_in,
    input  wire        b_open_btn_hold,
    input  wire        b_close_btn_pulse,
    input  wire        b_fire_signal_in,
    input  wire        b_overtravel_fault_in,
    input  wire        b_fault_unzone_open,
    input  wire        b_fault_open_move,
    input  wire        b_fault_lock_short,
    input  wire        b_manual_reset,
    // 主梯甲输出
    output wire [2:0]  a_cur_floor,
    output wire [1:0]  a_cur_dir,
    output wire [2:0]  a_door_state,
    output wire        a_in_door_zone,
    output wire        a_door_is_locked,
    output wire [1:0]  a_load_grade,
    output wire [1:0]  a_fire_state,
    output wire        a_safety_locked,
    output wire [3:0]  a_safety_fault_code,
    output wire        a_endstop_tripped,
    output wire        a_final_motor_up,
    output wire        a_final_motor_dn,
    output wire        a_final_door_open_drive,
    output wire        a_brake_engaged,
    output wire        a_overload_buzzer,
    output wire        a_nudge_buzzer_on,
    output wire [7:0]  a_hall_up_bmp,
    output wire [7:0]  a_hall_dn_bmp,
    output wire [7:0]  a_car_call_bmp,
    output wire [15:0] a_cnt_floors_moved,
    output wire [15:0] a_cnt_door_stops,
    output wire [15:0] a_cnt_full_bypass,
    output wire [15:0] a_cnt_curtain_saves,
    output wire [15:0] a_cnt_fire_ticks,
    output wire [15:0] a_cnt_safety_trips,
    // 邻梯乙输出
    output wire [2:0]  b_cur_floor,
    output wire [1:0]  b_cur_dir,
    output wire [2:0]  b_door_state,
    output wire        b_in_door_zone,
    output wire        b_door_is_locked,
    output wire [1:0]  b_load_grade,
    output wire [1:0]  b_fire_state,
    output wire        b_safety_locked,
    output wire [3:0]  b_safety_fault_code,
    output wire        b_endstop_tripped,
    output wire        b_final_motor_up,
    output wire        b_final_motor_dn,
    output wire        b_final_door_open_drive,
    output wire        b_brake_engaged,
    output wire        b_overload_buzzer,
    output wire        b_nudge_buzzer_on,
    output wire [7:0]  b_hall_up_bmp,
    output wire [7:0]  b_hall_dn_bmp,
    output wire [7:0]  b_car_call_bmp,
    output wire [15:0] b_cnt_floors_moved,
    output wire [15:0] b_cnt_door_stops,
    output wire [15:0] b_cnt_full_bypass,
    output wire [15:0] b_cnt_curtain_saves,
    output wire [15:0] b_cnt_fire_ticks,
    output wire [15:0] b_cnt_safety_trips
);
    // 群控厅呼分派仲裁：若一梯处于安全链抱闸锁死或满载超载，自动把新增公共外呼全转派给健康邻梯；
    // 两梯均健康时：policy_cfg[8]==0 按楼层距离就近择优分派（距离相同时归主梯甲），policy_cfg[8]==1 按奇偶楼层分区承接
    wire a_unavail = a_safety_locked || a_endstop_tripped || (a_load_grade != `LOAD_NORMAL);
    wire b_unavail = b_safety_locked || b_endstop_tripped || (b_load_grade != `LOAD_NORMAL);

    reg [7:0] a_assigned_up, a_assigned_dn;
    reg [7:0] b_assigned_up, b_assigned_dn;
    reg [3:0] dist_a, dist_b;
    integer f;

    always @(*) begin
        a_assigned_up = 8'd0;
        a_assigned_dn = 8'd0;
        b_assigned_up = 8'd0;
        b_assigned_dn = 8'd0;
        dist_a        = 4'd0;
        dist_b        = 4'd0;

        for (f = 0; f < 8; f = f + 1) begin
            dist_a = (f[2:0] >= a_cur_floor) ? (f[3:0] - {1'b0, a_cur_floor}) : ({1'b0, a_cur_floor} - f[3:0]);
            dist_b = (f[2:0] >= b_cur_floor) ? (f[3:0] - {1'b0, b_cur_floor}) : ({1'b0, b_cur_floor} - f[3:0]);

            if (a_unavail && !b_unavail) begin
                b_assigned_up[f] = shared_hall_up_in[f];
                b_assigned_dn[f] = shared_hall_dn_in[f];
            end else if (b_unavail && !a_unavail) begin
                a_assigned_up[f] = shared_hall_up_in[f];
                a_assigned_dn[f] = shared_hall_dn_in[f];
            end else if (a_policy_cfg[8]) begin
                // 奇偶分区（1/3/5/7楼归主梯甲，2/4/6/8楼归邻梯乙）
                if (f[0] == 1'b0) begin
                    a_assigned_up[f] = shared_hall_up_in[f];
                    a_assigned_dn[f] = shared_hall_dn_in[f];
                end else begin
                    b_assigned_up[f] = shared_hall_up_in[f];
                    b_assigned_dn[f] = shared_hall_dn_in[f];
                end
            end else begin
                if (dist_a <= dist_b) begin
                    a_assigned_up[f] = shared_hall_up_in[f];
                    a_assigned_dn[f] = shared_hall_dn_in[f];
                end else begin
                    b_assigned_up[f] = shared_hall_up_in[f];
                    b_assigned_dn[f] = shared_hall_dn_in[f];
                end
            end
        end
    end

    liftcore_single u_lift_a (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .init_floor              (a_init_floor),
        .policy_cfg              (a_policy_cfg),
        .hall_up_set             (a_assigned_up),
        .hall_dn_set             (a_assigned_dn),
        .car_call_set            (a_car_call_set),
        .car_double_tap          (a_car_double_tap),
        .weight_pct_in           (a_weight_pct_in),
        .beam_blocked_in         (a_beam_blocked_in),
        .open_btn_hold           (a_open_btn_hold),
        .close_btn_pulse         (a_close_btn_pulse),
        .fire_signal_in          (a_fire_signal_in),
        .overtravel_fault_in     (a_overtravel_fault_in),
        .fault_force_unzone_open (a_fault_unzone_open),
        .fault_force_open_move   (a_fault_open_move),
        .fault_lock_short_stuck  (a_fault_lock_short),
        .manual_reset            (a_manual_reset),
        .cur_floor               (a_cur_floor),
        .cur_dir                 (a_cur_dir),
        .door_state              (a_door_state),
        .in_door_zone            (a_in_door_zone),
        .door_is_locked          (a_door_is_locked),
        .load_grade              (a_load_grade),
        .fire_state              (a_fire_state),
        .safety_locked           (a_safety_locked),
        .safety_fault_code       (a_safety_fault_code),
        .endstop_tripped         (a_endstop_tripped),
        .final_motor_up          (a_final_motor_up),
        .final_motor_dn          (a_final_motor_dn),
        .final_door_open_drive   (a_final_door_open_drive),
        .brake_engaged           (a_brake_engaged),
        .overload_buzzer         (a_overload_buzzer),
        .nudge_buzzer_on         (a_nudge_buzzer_on),
        .hall_up_bmp             (a_hall_up_bmp),
        .hall_dn_bmp             (a_hall_dn_bmp),
        .car_call_bmp            (a_car_call_bmp),
        .cnt_floors_moved        (a_cnt_floors_moved),
        .cnt_door_stops          (a_cnt_door_stops),
        .cnt_full_bypass         (a_cnt_full_bypass),
        .cnt_curtain_saves       (a_cnt_curtain_saves),
        .cnt_fire_ticks          (a_cnt_fire_ticks),
        .cnt_safety_trips        (a_cnt_safety_trips)
    );

    liftcore_single u_lift_b (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .init_floor              (b_init_floor),
        .policy_cfg              (b_policy_cfg),
        .hall_up_set             (b_assigned_up),
        .hall_dn_set             (b_assigned_dn),
        .car_call_set            (b_car_call_set),
        .car_double_tap          (b_car_double_tap),
        .weight_pct_in           (b_weight_pct_in),
        .beam_blocked_in         (b_beam_blocked_in),
        .open_btn_hold           (b_open_btn_hold),
        .close_btn_pulse         (b_close_btn_pulse),
        .fire_signal_in          (b_fire_signal_in),
        .overtravel_fault_in     (b_overtravel_fault_in),
        .fault_force_unzone_open (b_fault_unzone_open),
        .fault_force_open_move   (b_fault_open_move),
        .fault_lock_short_stuck  (b_fault_lock_short),
        .manual_reset            (b_manual_reset),
        .cur_floor               (b_cur_floor),
        .cur_dir                 (b_cur_dir),
        .door_state              (b_door_state),
        .in_door_zone            (b_in_door_zone),
        .door_is_locked          (b_door_is_locked),
        .load_grade              (b_load_grade),
        .fire_state              (b_fire_state),
        .safety_locked           (b_safety_locked),
        .safety_fault_code       (b_safety_fault_code),
        .endstop_tripped         (b_endstop_tripped),
        .final_motor_up          (b_final_motor_up),
        .final_motor_dn          (b_final_motor_dn),
        .final_door_open_drive   (b_final_door_open_drive),
        .brake_engaged           (b_brake_engaged),
        .overload_buzzer         (b_overload_buzzer),
        .nudge_buzzer_on         (b_nudge_buzzer_on),
        .hall_up_bmp             (b_hall_up_bmp),
        .hall_dn_bmp             (b_hall_dn_bmp),
        .car_call_bmp            (b_car_call_bmp),
        .cnt_floors_moved        (b_cnt_floors_moved),
        .cnt_door_stops          (b_cnt_door_stops),
        .cnt_full_bypass         (b_cnt_full_bypass),
        .cnt_curtain_saves       (b_cnt_curtain_saves),
        .cnt_fire_ticks          (b_cnt_fire_ticks),
        .cnt_safety_trips        (b_cnt_safety_trips)
    );
endmodule
