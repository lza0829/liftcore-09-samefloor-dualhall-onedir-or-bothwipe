`include "liftcore_defs.vh"

module idle_park_timer (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [1:0] cur_dir,
    input  wire       door_is_locked,
    input  wire [2:0] cur_floor,
    input  wire       any_pending_call,
    input  wire       fire_active,
    input  wire       safety_locked,
    input  wire       policy_idle_return_base,
    output reg        idle_homing_req,
    output reg  [7:0] idle_quiet_ticks
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            idle_quiet_ticks <= 8'd0;
            idle_homing_req  <= 1'b0;
        end else begin
            if (fire_active || safety_locked || any_pending_call || !door_is_locked || (cur_dir != `DIR_IDLE) || (cur_floor == 3'd0)) begin
                idle_quiet_ticks <= 8'd0;
                if (cur_floor == 3'd0 || any_pending_call || fire_active)
                    idle_homing_req <= 1'b0;
            end else if (policy_idle_return_base) begin
                if (idle_quiet_ticks + 8'd1 >= `DEF_IDLE_PARK_CNT) begin
                    idle_homing_req <= 1'b1;
                end else begin
                    idle_quiet_ticks <= idle_quiet_ticks + 8'd1;
                end
            end else begin
                idle_homing_req  <= 1'b0;
                idle_quiet_ticks <= 8'd0;
            end
        end
    end
endmodule
