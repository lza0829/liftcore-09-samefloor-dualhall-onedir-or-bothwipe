`include "liftcore_defs.vh"

module load_weigh_unit (
    input  wire [7:0] weight_pct_in,
    input  wire       door_is_locked,
    input  wire       policy_inmotion_over_halt,
    output reg  [1:0] load_grade,
    output wire       full_load_bypass,
    output wire       overload_hold_door,
    output wire       overload_buzzer
);
    always @(*) begin
        load_grade = `LOAD_NORMAL;
        if (weight_pct_in >= 8'd110)
            load_grade = `LOAD_OVER;
        else if (weight_pct_in >= 8'd80)
            load_grade = `LOAD_FULL;
    end

    assign full_load_bypass   = (load_grade == `LOAD_FULL);
    // 敞门停站期间超载必须禁关门并鸣响超载铃；若闭锁行驶途中颠簸超值，默认到站再判除非开启途中急停口径
    assign overload_hold_door = (load_grade == `LOAD_OVER) && (!door_is_locked || policy_inmotion_over_halt);
    assign overload_buzzer    = overload_hold_door;
endmodule
