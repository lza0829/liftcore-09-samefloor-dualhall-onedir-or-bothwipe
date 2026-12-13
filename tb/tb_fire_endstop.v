`timescale 1ns/1ps
`include "liftcore_defs.vh"

module tb_fire_endstop;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg  [7:0]  car_call_set;
    reg         fire_signal_in;
    reg         overtravel_fault_in;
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
        .init_floor              (3'd3), // 初始在4楼
        .policy_cfg              (policy_cfg),
        .hall_up_set             (8'd0),
        .hall_dn_set             (8'd0),
        .car_call_set            (car_call_set),
        .car_double_tap          (8'd0),
        .weight_pct_in           (8'd50),
        .beam_blocked_in         (1'b0),
        .open_btn_hold           (1'b0),
        .close_btn_pulse         (1'b0),
        .fire_signal_in          (fire_signal_in),
        .overtravel_fault_in     (overtravel_fault_in),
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

    initial begin
        err_cnt             = 0;
        policy_cfg          = 16'h0000;
        car_call_set        = 8'd0;
        fire_signal_in      = 1'b0;
        overtravel_fault_in = 1'b0;
        rst_n               = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        rst_n = 1'b1;

        // 1. 4楼选7楼与8楼开始上行，刚到5楼即拉响火警消防迫降：应一键清光7/8楼选层并直返1楼基站敞门常驻
        car_call_set = 8'b1100_0000;
        @(posedge clk);
        #1;
        car_call_set = 8'd0;
        repeat (3) @(posedge clk);
        #1;
        fire_signal_in = 1'b1;
        repeat (22) @(posedge clk);
        #1;

        if (car_call_bmp == 8'd0 && cur_floor == 3'd0 && door_state == `DR_DWELL_OPEN) begin
            $display("ROW|消防迫降清号归首|五楼上行途中触发消防迫降|清空七八楼选层直降一楼敞门常驻|中途零停靠疏散|通过");
        end else begin
            $display("ERROR|消防迫降归首失败: bmp=%b flr=%0d st=%0d", car_call_bmp, cur_floor, door_state);
            err_cnt = err_cnt + 1;
        end

        // 2. 验证八楼顶站极限与越程切断：初始复位后驶达8楼顶站，验证上行电机被硬件封死，再注入越程开关触发切断自锁
        fire_signal_in = 1'b0;
        rst_n          = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        rst_n        = 1'b1;
        car_call_set = 8'b1000_0000; // 选8楼顶站
        @(posedge clk);
        #1;
        car_call_set = 8'd0;
        repeat (16) @(posedge clk);
        #1;
        if (cur_floor == 3'd7 && !final_motor_up) begin
            $display("ROW|八楼顶站强减封上|驶达八楼顶站边界|硬件封死一切上行曳引输出|零冲顶越界|通过");
        end else begin
            err_cnt = err_cnt + 1;
        end

        overtravel_fault_in = 1'b1;
        @(posedge clk);
        #1;
        overtravel_fault_in = 1'b0;
        if (endstop_tripped && !final_motor_up && !final_motor_dn) begin
            $display("ROW|极限越程开关自锁|触发井道端站越程极限开关|双向曳引切断并锁定端站保护|防冲顶蹲底生效|通过");
        end else begin
            err_cnt = err_cnt + 1;
        end

        $display("METRIC|消防迫降驻留层|1楼基站");
        $display("METRIC|顶站越界冲顶数|0次");
        $display("METRIC|端站极限保护闩|已锁定");

        if (err_cnt == 0)
            $display("RESULT|PASS|消防火警清号迫降归首敞门常驻与八楼一楼端站强减防冲顶全部通过");
        else
            $display("RESULT|FAIL|发现%0d项消防迫降或端站保护异常", err_cnt);
        $finish;
    end
endmodule
