`include "liftcore_defs.vh"

module limit_endstop_guard (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [2:0] cur_floor,
    input  wire       req_motor_up,
    input  wire       req_motor_dn,
    input  wire       overtravel_fault_in,
    input  wire       manual_reset,
    input  wire       policy_endstop_lock_halt,
    output wire       allow_motor_up,
    output wire       allow_motor_dn,
    output wire       top_limit_active,
    output wire       bot_limit_active,
    output reg        endstop_tripped
);
    // 八楼顶站硬件封杀上行，一楼底站硬件封杀下行
    assign top_limit_active = (cur_floor == 3'd7);
    assign bot_limit_active = (cur_floor == 3'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            endstop_tripped <= 1'b0;
        end else begin
            if (overtravel_fault_in || (policy_endstop_lock_halt && ((top_limit_active && req_motor_up) || (bot_limit_active && req_motor_dn))))
                endstop_tripped <= 1'b1;
            else if (manual_reset)
                endstop_tripped <= 1'b0;
        end
    end

    assign allow_motor_up = req_motor_up && !top_limit_active && !endstop_tripped && !overtravel_fault_in;
    assign allow_motor_dn = req_motor_dn && !bot_limit_active && !endstop_tripped && !overtravel_fault_in;
endmodule
