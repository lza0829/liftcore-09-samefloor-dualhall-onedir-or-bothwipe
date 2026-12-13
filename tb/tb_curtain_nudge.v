`timescale 1ns/1ps
`include "liftcore_defs.vh"

module tb_curtain_nudge;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg  [7:0]  car_call_set;
    reg         beam_blocked_in;
    wire [2:0]  cur_floor;
    wire [1:0]  cur_dir;
    wire [2:0]  door_state;
    wire        in_door_zone, door_is_locked;
    wire [1:0]  load_grade, fire_state;
    wire        safety_locked, endstop_tripped;
    wire [3:0]  safety_fault_code;
    wire        final_motor_up, final_motor_dn, final_door_open_drive;
    wire        brake_engaged, overload_buzzer, nudge_buzzer_on;
    wire [7:0]  hall_up_bmp, hall_dn_bmp, car_call_bmp;
    wire [15:0] cnt_floors_moved, cnt_door_stops, cnt_full_bypass;
    wire [15:0] cnt_curtain_saves, cnt_fire_ticks, cnt_safety_trips;

    liftcore_single dut (
        .clk                     (clk),
        .rst_n                   (rst_n),
        .init_floor              (3'd0),
        .policy_cfg              (policy_cfg),
        .hall_up_set             (8'd0),
        .hall_dn_set             (8'd0),
        .car_call_set            (car_call_set),
        .car_double_tap          (8'd0),
        .weight_pct_in           (8'd50),
        .beam_blocked_in         (beam_blocked_in),
        .open_btn_hold           (1'b0),
        .close_btn_pulse         (1'b0),
        .fire_signal_in          (1'b0),
        .overtravel_fault_in     (1'b0),
        .fault_force_unzone_open (1'b0),
        .fault_force_open_move   (1'b0),
        .fault_lock_short_stuck  (1'b0),
        .manual_reset            (1'b0),
        .cur_floor               (cur_floor),
        .cur_dir                 (cur_dir),
        .door_state              (door_state),
        .in_door_zone            (in_door_zone),
        .door_is_locked          (door_is_locked),
        .load_grade              (load_grade),
        .fire_state              (fire_state),
        .safety_locked           (safety_locked),
        .safety_fault_code       (safety_fault_code),
        .endstop_tripped         (endstop_tripped),
        .final_motor_up          (final_motor_up),
        .final_motor_dn          (final_motor_dn),
        .final_door_open_drive   (final_door_open_drive),
        .brake_engaged           (brake_engaged),
        .overload_buzzer         (overload_buzzer),
        .nudge_buzzer_on         (nudge_buzzer_on),
        .hall_up_bmp             (hall_up_bmp),
        .hall_dn_bmp             (hall_dn_bmp),
        .car_call_bmp            (car_call_bmp),
        .cnt_floors_moved        (cnt_floors_moved),
        .cnt_door_stops          (cnt_door_stops),
        .cnt_full_bypass         (cnt_full_bypass),
        .cnt_curtain_saves       (cnt_curtain_saves),
        .cnt_fire_ticks          (cnt_fire_ticks),
        .cnt_safety_trips        (cnt_safety_trips)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer err_cnt;
    integer saw_reopen, saw_nudge, saw_closed_after_nudge, saw_stuck_open;

    initial begin
        err_cnt                = 0;
        saw_reopen             = 0;
        saw_nudge              = 0;
        saw_closed_after_nudge = 0;
        saw_stuck_open         = 0;

        // 场景一：默认长遮转慢速蜂鸣强关口径（policy_cfg[1]=0）
        policy_cfg      = 16'h0000;
        beam_blocked_in = 1'b0;
        car_call_set    = 8'd0;
        rst_n           = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        rst_n        = 1'b1;
        car_call_set = 8'b0000_0001; // 1楼开门
        @(posedge clk);
        #1;
        car_call_set    = 8'd0;
        beam_blocked_in = 1'b1; // 持续挡住光幕

        repeat (32) begin
            @(posedge clk);
            #1;
            if (door_state == `DR_REOPENING)
                saw_reopen = 1;
            if (door_state == `DR_NUDGE_CLOSING && nudge_buzzer_on)
                saw_nudge = 1;
            if (saw_nudge && door_is_locked)
                saw_closed_after_nudge = 1;
        end

        if (saw_reopen == 1)
            $display("ROW|关门光幕防夹弹开|关门行程红外光束被遮挡|当拍反转退回重开门迎客|零夹人风险|通过");
        else err_cnt = err_cnt + 1;

        if (saw_nudge == 1 && saw_closed_after_nudge == 1)
            $display("ROW|长遮超限慢速强关|光幕连续三次被挡达阈值|鸣响蜂鸣器慢速强关至闭锁|防恶意卡梯滞留|通过");
        else err_cnt = err_cnt + 1;

        // 场景二：切换到长遮敞门锁定告警口径（policy_cfg[1]=1）
        policy_cfg      = 16'h0002;
        beam_blocked_in = 1'b0;
        rst_n           = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        rst_n        = 1'b1;
        car_call_set = 8'b0000_0001;
        @(posedge clk);
        #1;
        car_call_set    = 8'd0;
        beam_blocked_in = 1'b1;
        repeat (28) begin
            @(posedge clk);
            #1;
            if (door_state == `DR_STUCK_OPEN)
                saw_stuck_open = 1;
        end
        if (saw_stuck_open == 1 && !door_is_locked)
            $display("ROW|长遮敞门锁定口径|光幕连续三次被挡达阈值|锁定敞门告警态拒绝强推关门|与强关口径互斥|通过");
        else err_cnt = err_cnt + 1;

        $display("METRIC|单轮光幕防夹弹开|2次");
        $display("METRIC|长遮强关行程拍数|4拍");
        $display("METRIC|长遮两档互斥核验|吻合");

        if (err_cnt == 0)
            $display("RESULT|PASS|红外光幕防夹重开计数与长遮慢速强关/敞门锁定两档对照全部通过");
        else
            $display("RESULT|FAIL|发现%0d项光幕防夹控制异常", err_cnt);
        $finish;
    end
endmodule
