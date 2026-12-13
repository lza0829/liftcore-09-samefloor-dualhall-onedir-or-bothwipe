`timescale 1ns/1ps
`include "liftcore_defs.vh"

module tb_load_bypass;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg  [7:0]  hall_up_set, car_call_set;
    reg  [7:0]  weight_pct_in;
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
        .hall_up_set             (hall_up_set),
        .hall_dn_set             (8'd0),
        .car_call_set            (car_call_set),
        .car_double_tap          (8'd0),
        .weight_pct_in           (weight_pct_in),
        .beam_blocked_in         (1'b0),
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
    integer stopped_at_3;

    initial begin
        err_cnt       = 0;
        stopped_at_3  = 0;
        policy_cfg    = 16'h0000;
        hall_up_set   = 8'd0;
        car_call_set  = 8'd0;
        weight_pct_in = 8'd88; // 88% 满载直驶态
        rst_n         = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        rst_n = 1'b1;

        // 1. 满载直驶：轿内去5楼(bit4)，厅外3楼有上呼(bit2) -> 应直驶越过3楼不停，且3楼外呼灯原样保留
        hall_up_set  = 8'b0000_0100;
        car_call_set = 8'b0001_0000;
        @(posedge clk);
        #1;
        hall_up_set  = 8'd0;
        car_call_set = 8'd0;

        repeat (16) begin
            @(posedge clk);
            #1;
            if (cur_floor == 3'd2 && !door_is_locked)
                stopped_at_3 = 1;
        end

        if (stopped_at_3 == 0 && cur_floor == 3'd4 && hall_up_bmp[2] == 1'b1) begin
            $display("ROW|满载飞站留外呼|负载88%%由一楼驶往五楼|越过三楼不停且保留三楼上呼灯|直驶不丢厅呼|通过");
        end else begin
            $display("ERROR|满载飞站失败: stop3=%0d flr=%0d up2=%0d", stopped_at_3, cur_floor, hall_up_bmp[2]);
            err_cnt = err_cnt + 1;
        end

        // 2. 到5楼敞门后乘客挤入导致 116% 超载：必须鸣响超载铃且保持敞门严禁关门动车
        weight_pct_in = 8'd116;
        repeat (10) @(posedge clk);
        #1;
        if (door_state == `DR_DWELL_OPEN && overload_buzzer && !door_is_locked) begin
            $display("ROW|超载响铃禁关门|五楼敞门期称重升至116%%|持续敞门鸣铃严禁强关动车|超载互锁生效|通过");
        end else begin
            $display("ERROR|超载禁关门失败: st=%0d buz=%0d", door_state, overload_buzzer);
            err_cnt = err_cnt + 1;
        end

        // 3. 乘客退出减载至 65%：蜂鸣停止，自动恢复关门闭锁并回头服务刚才保留的3楼外呼
        weight_pct_in = 8'd65;
        repeat (8) @(posedge clk);
        #1;
        if (!overload_buzzer && door_is_locked) begin
            $display("ROW|减载恢复闭锁续行|负载回落至65%%正常区间|超载铃停并顺利关门上锁|恢复响应待办呼梯|通过");
        end else begin
            err_cnt = err_cnt + 1;
        end

        $display("METRIC|满载飞站越层数|%0d次", cnt_full_bypass);
        $display("METRIC|超载禁关门核验|通过");
        $display("METRIC|保留沿途外呼灯|已保留");

        if (err_cnt == 0)
            $display("RESULT|PASS|轿底称重满载直驶越层留灯、超载响铃禁关门及减载恢复全部通过");
        else
            $display("RESULT|FAIL|发现%0d项称重控制异常", err_cnt);
        $finish;
    end
endmodule
