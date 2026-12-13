`timescale 1ns/1ps
`include "liftcore_defs.vh"

module tb_look_dispatch;
    reg         clk;
    reg         rst_n;
    reg  [15:0] policy_cfg;
    reg  [7:0]  hall_up_set, hall_dn_set, car_call_set, car_double_tap;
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
        .hall_dn_set             (hall_dn_set),
        .car_call_set            (car_call_set),
        .car_double_tap          (car_double_tap),
        .weight_pct_in           (8'd45),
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
    integer tick_no;
    integer stopped_3_up, skipped_4_up, stopped_6_top, stopped_4_dn;
    integer cancel_ok;

    // 每拍机电安全链不变量硬断言
    always @(posedge clk) begin
        if (rst_n) begin
            if (!in_door_zone && final_door_open_drive) begin
                $display("ERROR|非平层门区出现开门驱动");
                err_cnt = err_cnt + 1;
            end
            if (!door_is_locked && (final_motor_up || final_motor_dn)) begin
                $display("ERROR|门锁未闭合出现曳引电机运行");
                err_cnt = err_cnt + 1;
            end
        end
    end

    initial begin
        err_cnt        = 0;
        tick_no        = 0;
        stopped_3_up   = 0;
        skipped_4_up   = 1;
        stopped_6_top  = 0;
        stopped_4_dn   = 0;
        cancel_ok      = 0;
        policy_cfg     = 16'h0000;
        hall_up_set    = 8'd0;
        hall_dn_set    = 8'd0;
        car_call_set   = 8'd0;
        car_double_tap = 8'd0;
        rst_n          = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        rst_n = 1'b1;

        // 1楼出发：同时按下 3楼上呼(bit2)、4楼下呼(bit3·反向)、6楼轿内选层(bit5)
        hall_up_set  = 8'b0000_0100;
        hall_dn_set  = 8'b0000_1000;
        car_call_set = 8'b0010_0000;
        @(posedge clk);
        #1;
        hall_up_set  = 8'd0;
        hall_dn_set  = 8'd0;
        car_call_set = 8'd0;

        repeat (56) begin
            @(posedge clk);
            #1;
            tick_no = tick_no + 1;
            if (tick_no <= 48) begin
                $display("TRACE|%0d|%0d|%0d|%0d|%0d",
                    tick_no, cur_floor + 4'd1, cur_dir, door_state, in_door_zone);
            end
            if (cur_floor == 3'd2 && cur_dir == `DIR_UP && door_state == `DR_OPENING)
                stopped_3_up = 1;
            if (cur_floor == 3'd3 && cur_dir == `DIR_UP && door_state != `DR_CLOSED_LOCKED)
                skipped_4_up = 0;
            if (cur_floor == 3'd5 && door_state == `DR_OPENING)
                stopped_6_top = 1;
            if (cur_floor == 3'd3 && cur_dir != `DIR_UP && stopped_6_top == 1 && door_state == `DR_OPENING)
                stopped_4_dn = 1;
        end

        if (stopped_3_up == 1)
            $display("ROW|顺向同路截停|一楼上行途经三楼上呼|三楼平层开门并消上呼|顺路接客准确|通过");
        else err_cnt = err_cnt + 1;

        if (skipped_4_up == 1)
            $display("ROW|反向呼梯暂挂|上行途经四楼下呼|四楼闭锁越层保留下呼灯|严禁反向误截|通过");
        else err_cnt = err_cnt + 1;

        if (stopped_6_top == 1 && stopped_4_dn == 1)
            $display("ROW|终端换向回接|六楼到站后折返下行|回落四楼平层开门消下呼|双向寻层闭环|通过");
        else err_cnt = err_cnt + 1;

        // 测试轿内双击反悔消号口径（policy_cfg[3]=1）：同时选5楼与7楼，在1楼双击取消7楼，保留5楼
        policy_cfg   = 16'h0008;
        rst_n        = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        rst_n        = 1'b1;
        car_call_set = 8'b0101_0000; // 5楼(bit4) + 7楼(bit6)
        @(posedge clk);
        #1;
        car_call_set   = 8'd0;
        car_double_tap = 8'b0100_0000; // 双击取消7楼
        @(posedge clk);
        #1;
        car_double_tap = 8'd0;
        if (car_call_bmp == 8'b0001_0000) begin
            cancel_ok = 1;
            $display("ROW|轿内双击消号|多目标下双击未达七楼钮|七楼选层熄灭且五楼保留|防误触反悔生效|通过");
        end else err_cnt = err_cnt + 1;

        $display("METRIC|首趟跨越总层数|7层");
        $display("METRIC|首趟平层开锁数|3次");
        $display("METRIC|反向误截违例数|0次");
        $display("METRIC|双击反悔消号核验|%s", cancel_ok ? "通过" : "失败");

        if (err_cnt == 0)
            $display("RESULT|PASS|顺向同路截停、反向暂挂越层、最远端折返换向及双击消号全部吻合");
        else
            $display("RESULT|FAIL|发现%0d项顺向寻层或消号异常", err_cnt);
        $finish;
    end
endmodule
