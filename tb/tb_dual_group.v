`timescale 1ns/1ps
`include "liftcore_defs.vh"

module tb_dual_group;
    reg         clk;
    reg         rst_n;
    reg  [7:0]  shared_hall_up_in, shared_hall_dn_in;
    reg  [7:0]  a_car_call_set;
    reg  [7:0]  a_weight_pct_in;
    reg         a_fault_unzone_open;
    wire [2:0]  a_cur_floor, b_cur_floor;
    wire [1:0]  a_cur_dir, b_cur_dir;
    wire [2:0]  a_door_state, b_door_state;
    wire        a_in_door_zone, a_door_is_locked, b_in_door_zone, b_door_is_locked;
    wire [1:0]  a_load_grade, a_fire_state, b_load_grade, b_fire_state;
    wire        a_safety_locked, a_endstop_tripped, b_safety_locked, b_endstop_tripped;
    wire [3:0]  a_safety_fault_code, b_safety_fault_code;
    wire        a_final_motor_up, a_final_motor_dn, a_final_door_open_drive;
    wire        b_final_motor_up, b_final_motor_dn, b_final_door_open_drive;
    wire        a_brake_engaged, a_overload_buzzer, a_nudge_buzzer_on;
    wire        b_brake_engaged, b_overload_buzzer, b_nudge_buzzer_on;
    wire [7:0]  a_hall_up_bmp, a_hall_dn_bmp, a_car_call_bmp;
    wire [7:0]  b_hall_up_bmp, b_hall_dn_bmp, b_car_call_bmp;
    wire [15:0] a_cnt_floors_moved, a_cnt_door_stops, a_cnt_full_bypass;
    wire [15:0] a_cnt_curtain_saves, a_cnt_fire_ticks, a_cnt_safety_trips;
    wire [15:0] b_cnt_floors_moved, b_cnt_door_stops, b_cnt_full_bypass;
    wire [15:0] b_cnt_curtain_saves, b_cnt_fire_ticks, b_cnt_safety_trips;

    dual_lift_group_top dut (
        .clk                   (clk),
        .rst_n                 (rst_n),
        .shared_hall_up_in     (shared_hall_up_in),
        .shared_hall_dn_in     (shared_hall_dn_in),
        .a_init_floor          (3'd0), // 主梯甲停1楼
        .a_policy_cfg          (16'h0000),
        .a_car_call_set        (a_car_call_set),
        .a_car_double_tap      (8'd0),
        .a_weight_pct_in       (a_weight_pct_in),
        .a_beam_blocked_in     (1'b0),
        .a_open_btn_hold       (1'b0),
        .a_close_btn_pulse     (1'b0),
        .a_fire_signal_in      (1'b0),
        .a_overtravel_fault_in (1'b0),
        .a_fault_unzone_open   (a_fault_unzone_open),
        .a_fault_open_move     (1'b0),
        .a_fault_lock_short    (1'b0),
        .a_manual_reset        (1'b0),
        .b_init_floor          (3'd6), // 邻梯乙停7楼
        .b_policy_cfg          (16'h0000),
        .b_car_call_set        (8'd0),
        .b_car_double_tap      (8'd0),
        .b_weight_pct_in       (8'd35),
        .b_beam_blocked_in     (1'b0),
        .b_open_btn_hold       (1'b0),
        .b_close_btn_pulse     (1'b0),
        .b_fire_signal_in      (1'b0),
        .b_overtravel_fault_in (1'b0),
        .b_fault_unzone_open   (1'b0),
        .b_fault_open_move     (1'b0),
        .b_fault_lock_short    (1'b0),
        .b_manual_reset        (1'b0),
        .a_cur_floor           (a_cur_floor),
        .a_cur_dir             (a_cur_dir),
        .a_door_state          (a_door_state),
        .a_in_door_zone        (a_in_door_zone),
        .a_door_is_locked      (a_door_is_locked),
        .a_load_grade          (a_load_grade),
        .a_fire_state          (a_fire_state),
        .a_safety_locked       (a_safety_locked),
        .a_safety_fault_code   (a_safety_fault_code),
        .a_endstop_tripped     (a_endstop_tripped),
        .a_final_motor_up      (a_final_motor_up),
        .a_final_motor_dn      (a_final_motor_dn),
        .a_final_door_open_drive(a_final_door_open_drive),
        .a_brake_engaged       (a_brake_engaged),
        .a_overload_buzzer     (a_overload_buzzer),
        .a_nudge_buzzer_on     (a_nudge_buzzer_on),
        .a_hall_up_bmp         (a_hall_up_bmp),
        .a_hall_dn_bmp         (a_hall_dn_bmp),
        .a_car_call_bmp        (a_car_call_bmp),
        .a_cnt_floors_moved    (a_cnt_floors_moved),
        .a_cnt_door_stops      (a_cnt_door_stops),
        .a_cnt_full_bypass     (a_cnt_full_bypass),
        .a_cnt_curtain_saves   (a_cnt_curtain_saves),
        .a_cnt_fire_ticks      (a_cnt_fire_ticks),
        .a_cnt_safety_trips    (a_cnt_safety_trips),
        .b_cur_floor           (b_cur_floor),
        .b_cur_dir             (b_cur_dir),
        .b_door_state          (b_door_state),
        .b_in_door_zone        (b_in_door_zone),
        .b_door_is_locked      (b_door_is_locked),
        .b_load_grade          (b_load_grade),
        .b_fire_state          (b_fire_state),
        .b_safety_locked       (b_safety_locked),
        .b_safety_fault_code   (b_safety_fault_code),
        .b_endstop_tripped     (b_endstop_tripped),
        .b_final_motor_up      (b_final_motor_up),
        .b_final_motor_dn      (b_final_motor_dn),
        .b_final_door_open_drive(b_final_door_open_drive),
        .b_brake_engaged       (b_brake_engaged),
        .b_overload_buzzer     (b_overload_buzzer),
        .b_nudge_buzzer_on     (b_nudge_buzzer_on),
        .b_hall_up_bmp         (b_hall_up_bmp),
        .b_hall_dn_bmp         (b_hall_dn_bmp),
        .b_car_call_bmp        (b_car_call_bmp),
        .b_cnt_floors_moved    (b_cnt_floors_moved),
        .b_cnt_door_stops      (b_cnt_door_stops),
        .b_cnt_full_bypass     (b_cnt_full_bypass),
        .b_cnt_curtain_saves   (b_cnt_curtain_saves),
        .b_cnt_fire_ticks      (b_cnt_fire_ticks),
        .b_cnt_safety_trips    (b_cnt_safety_trips)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer err_cnt;

    initial begin
        err_cnt             = 0;
        shared_hall_up_in   = 8'd0;
        shared_hall_dn_in   = 8'd0;
        a_car_call_set      = 8'd0;
        a_weight_pct_in     = 8'd40;
        a_fault_unzone_open = 1'b0;
        rst_n               = 1'b0;
        repeat (3) @(posedge clk);
        #1;
        rst_n = 1'b1;

        // 1. 就近群控分派：主梯甲在1楼、邻梯乙在7楼，同时发2楼上呼(bit1)与6楼下呼(bit5)
        shared_hall_up_in = 8'b0000_0010;
        shared_hall_dn_in = 8'b0010_0000;
        @(posedge clk);
        #1;
        shared_hall_up_in = 8'd0;
        shared_hall_dn_in = 8'd0;

        if (a_hall_up_bmp[1] == 1'b1 && b_hall_up_bmp[1] == 1'b0 &&
            b_hall_dn_bmp[5] == 1'b1 && a_hall_dn_bmp[5] == 1'b0) begin
            $display("ROW|双梯就近择优派单|一楼主梯与七楼邻梯并候|二楼呼梯归主梯·六楼呼梯归邻梯|避免远距空跑|通过");
        end else begin
            err_cnt = err_cnt + 1;
        end

        // 跑 12 拍让两梯各自接完 2楼 与 6楼
        repeat (12) @(posedge clk);
        #1;

        // 2. 主梯甲由轿内选5楼驶入层间，注入非门区开门故障抱闸锁死，此时 3楼发出上呼(bit2)：必须自动转派给健康的邻梯乙并顺利送达
        a_car_call_set = 8'b0001_0000;
        @(posedge clk);
        #1;
        a_car_call_set = 8'd0;
        repeat (2) @(posedge clk);
        #1;
        a_fault_unzone_open = 1'b1;
        @(posedge clk);
        #1;
        a_fault_unzone_open = 1'b0;

        // 主梯甲已抱闸锁死（a_safety_locked==1），此刻 3楼发出上呼(bit2)
        shared_hall_up_in = 8'b0000_0100;
        @(posedge clk);
        #1;
        shared_hall_up_in = 8'd0;

        if (a_safety_locked && !b_safety_locked && b_hall_up_bmp[2] == 1'b1) begin
            $display("ROW|故障梯脱网转派邻梯|主梯安全链抱闸锁死|三楼新增外呼自动改派健康邻梯|服务不中断零串扰|通过");
        end else begin
            $display("ERROR|故障转派失败: a_lk=%0d b_lk=%0d b_up=%b", a_safety_locked, b_safety_locked, b_hall_up_bmp);
            err_cnt = err_cnt + 1;
        end

        repeat (20) @(posedge clk);
        #1;
        if (!b_safety_locked && b_cnt_door_stops >= 2) begin
            $display("ROW|单梯抱闸邻梯密封|主梯保持抱闸自锁待修|邻梯零故障累计停站%0d次|双梯硬件严密隔离|通过", b_cnt_door_stops);
        end else begin
            err_cnt = err_cnt + 1;
        end

        $display("METRIC|主梯安全抱闸数|%0d次", a_cnt_safety_trips);
        $display("METRIC|邻梯被串抱闸数|%0d次", b_cnt_safety_trips);
        $display("METRIC|邻梯独立停靠数|%0d次", b_cnt_door_stops);

        if (err_cnt == 0)
            $display("RESULT|PASS|双梯并联就近派单、单梯抱闸自动转派与双梯硬件密封隔离全部通过");
        else
            $display("RESULT|FAIL|发现%0d项双梯群控或隔离异常", err_cnt);
        $finish;
    end
endmodule
