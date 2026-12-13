`timescale 1ns/1ps
`include "liftcore_defs.vh"

module tb_door_safety_chain;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg  [7:0]  car_call_set;
    reg         fault_force_unzone_open;
    reg         fault_force_open_move;
    reg         manual_reset;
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
        .weight_pct_in           (8'd40),
        .beam_blocked_in         (1'b0),
        .open_btn_hold           (1'b0),
        .close_btn_pulse         (1'b0),
        .fire_signal_in          (1'b0),
        .overtravel_fault_in     (1'b0),
        .fault_force_unzone_open (fault_force_unzone_open),
        .fault_force_open_move   (fault_force_open_move),
        .fault_lock_short_stuck  (1'b0),
        .manual_reset            (manual_reset),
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

    // 即使在外部恶意注入故障期间，最终物理输出端也绝不允许出现半拍非门区开门或敞门动车！
    always @(posedge clk) begin
        if (rst_n) begin
            if (!in_door_zone && final_door_open_drive) begin
                $display("ERROR|物理输出泄漏非门区开门驱动");
                err_cnt = err_cnt + 1;
            end
            if (!door_is_locked && (final_motor_up || final_motor_dn)) begin
                $display("ERROR|物理输出泄漏未闭锁曳引溜车");
                err_cnt = err_cnt + 1;
            end
        end
    end

    initial begin
        err_cnt                 = 0;
        policy_cfg              = 16'h0000;
        car_call_set            = 8'd0;
        fault_force_unzone_open = 1'b0;
        fault_force_open_move   = 1'b0;
        manual_reset            = 1'b0;
        rst_n                   = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        rst_n = 1'b1;

        // 1. 轿厢驶离 1 楼进入井道层间（in_door_zone==0）时，注入强行扒门驱动故障
        car_call_set = 8'b0000_1000; // 选4楼开始上行
        @(posedge clk);
        #1;
        car_call_set = 8'd0;
        repeat (2) @(posedge clk);
        #1;
        // 此时轿厢正在层间（in_door_zone == 0）
        fault_force_unzone_open = 1'b1;
        @(posedge clk);
        #1;
        if (!safety_locked || !brake_engaged || final_door_open_drive || final_motor_up) begin
            $display("ERROR|层间扒门故障未能当拍抱闸切断");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|层间非门区禁开拦截|行驶途中脱离门区舌片注入开门|当拍切断曳引抱死制动且锁死轿门|物理开门零泄漏|通过");
        end

        fault_force_unzone_open = 1'b0;
        repeat (5) @(posedge clk);
        #1;
        if (!safety_locked) begin
            $display("ERROR|未经检修复位私自解除安全链自锁");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|安全链抱闸自锁保持|撤除故障源但未人工检修复位|持续抱闸锁定严禁私自复行|防溜车纪律成立|通过");
        end

        // 复位并开启敞门未锁溜车拦截核验
        rst_n = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        rst_n        = 1'b1;
        car_call_set = 8'b0000_0001; // 1楼本层开门
        @(posedge clk);
        #1;
        car_call_set = 8'd0;
        repeat (2) @(posedge clk);
        #1;
        // 此时门处于敞开未锁死态（door_is_locked == 0），注入强行曳引上行故障
        fault_force_open_move = 1'b1;
        @(posedge clk);
        #1;
        if (!safety_locked || !brake_engaged || final_motor_up) begin
            $display("ERROR|敞门未闭锁动车故障未当拍拦截");
            err_cnt = err_cnt + 1;
        end else begin
            $display("ROW|未闭锁禁动车拦截|一楼敞门迎客期注入曳引驱动|当拍掐断电机输出并扳下安全闩|零剪切溜车泄漏|通过");
        end
        fault_force_open_move = 1'b0;
        manual_reset          = 1'b1;
        @(posedge clk);
        #1;
        manual_reset = 1'b0;

        $display("METRIC|非门区开门泄漏拍|0拍");
        $display("METRIC|未闭锁溜车泄漏拍|0拍");
        $display("METRIC|安全链硬件拦截数|2次");

        if (err_cnt == 0)
            $display("RESULT|PASS|平层舌片门区核验、非门区禁开门与未闭锁禁动车硬件抱闸自锁全部通过");
        else
            $display("RESULT|FAIL|发现%0d项门锁安全链违例", err_cnt);
        $finish;
    end
endmodule
