`include "liftcore_defs.vh"

module curtain_reopen_ctrl (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [2:0] door_state,
    input  wire       beam_blocked_in,
    input  wire       fire_force_close,
    input  wire       policy_longblock_stuck_open,
    output reg        reopen_trigger,
    output reg        nudge_mode_req,
    output reg        stuck_open_req,
    output reg  [3:0] block_streak_cnt
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            block_streak_cnt <= 4'd0;
        end else begin
            if (door_state == `DR_CLOSED_LOCKED) begin
                block_streak_cnt <= 4'd0;
            end else if ((door_state == `DR_CLOSING) && beam_blocked_in && !fire_force_close) begin
                if (block_streak_cnt < 4'd15)
                    block_streak_cnt <= block_streak_cnt + 4'd1;
            end
        end
    end

    always @(*) begin
        reopen_trigger = 1'b0;
        nudge_mode_req = 1'b0;
        stuck_open_req = 1'b0;

        if (!fire_force_close && beam_blocked_in && (door_state == `DR_CLOSING)) begin
            if (block_streak_cnt + 4'd1 >= `DEF_CURTAIN_LIMIT) begin
                if (policy_longblock_stuck_open)
                    stuck_open_req = 1'b1;
                else
                    nudge_mode_req = 1'b1;
            end else begin
                reopen_trigger = 1'b1;
            end
        end
    end
endmodule
