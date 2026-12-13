`include "liftcore_defs.vh"

module door_lock_fsm (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       in_door_zone,
    input  wire       stop_open_req,
    input  wire       open_btn_hold,
    input  wire       close_btn_pulse,
    input  wire       same_floor_rehall,
    input  wire       overload_hold_door,
    input  wire       reopen_trigger,
    input  wire       nudge_mode_req,
    input  wire       stuck_open_req,
    input  wire       fire_keep_base_open,
    input  wire       safety_locked,
    input  wire       manual_reset,
    input  wire       policy_cap_open_hold,
    input  wire       policy_late_rehall_reopen,
    output reg  [2:0] door_state,
    output wire       door_is_locked,
    output wire       cand_door_open_act,
    output reg        nudge_buzzer_on,
    output reg        stop_serviced_pulse
);
    reg [3:0] stg_cnt;
    reg [3:0] hold_cap_cnt;

    assign door_is_locked     = (door_state == `DR_CLOSED_LOCKED);
    assign cand_door_open_act = (door_state != `DR_CLOSED_LOCKED);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            door_state          <= `DR_CLOSED_LOCKED;
            stg_cnt             <= 4'd0;
            hold_cap_cnt        <= 4'd0;
            nudge_buzzer_on     <= 1'b0;
            stop_serviced_pulse <= 1'b0;
        end else begin
            stop_serviced_pulse <= 1'b0;

            if (safety_locked) begin
                nudge_buzzer_on <= 1'b0;
                if (manual_reset && in_door_zone) begin
                    door_state <= `DR_CLOSED_LOCKED;
                    stg_cnt    <= 4'd0;
                end
            end else begin
                case (door_state)
                    `DR_CLOSED_LOCKED: begin
                        nudge_buzzer_on <= 1'b0;
                        hold_cap_cnt    <= 4'd0;
                        // 硬件铁律：仅在平层门区舌片有效时才准启动开门行程
                        if (in_door_zone && (stop_open_req || open_btn_hold || fire_keep_base_open)) begin
                            door_state          <= `DR_OPENING;
                            stg_cnt             <= 4'd1;
                            stop_serviced_pulse <= 1'b1;
                        end
                    end

                    `DR_OPENING: begin
                        if (stg_cnt >= `DEF_OPEN_TICKS) begin
                            door_state <= `DR_DWELL_OPEN;
                            stg_cnt    <= 4'd1;
                        end else begin
                            stg_cnt <= stg_cnt + 4'd1;
                        end
                    end

                    `DR_DWELL_OPEN: begin
                        nudge_buzzer_on <= 1'b0;
                        if (fire_keep_base_open || overload_hold_door) begin
                            stg_cnt <= 4'd1;
                        end else if (open_btn_hold && (!policy_cap_open_hold || (hold_cap_cnt < 4'd6))) begin
                            hold_cap_cnt <= hold_cap_cnt + 4'd1;
                        end else if (close_btn_pulse || (stg_cnt >= `DEF_DWELL_TICKS)) begin
                            door_state <= `DR_CLOSING;
                            stg_cnt    <= 4'd1;
                        end else begin
                            stg_cnt <= stg_cnt + 4'd1;
                        end
                    end

                    `DR_CLOSING: begin
                        if (overload_hold_door || fire_keep_base_open) begin
                            door_state <= `DR_REOPENING;
                            stg_cnt    <= 4'd1;
                        end else if (stuck_open_req) begin
                            door_state      <= `DR_STUCK_OPEN;
                            stg_cnt         <= 4'd0;
                            nudge_buzzer_on <= 1'b1;
                        end else if (nudge_mode_req) begin
                            door_state      <= `DR_NUDGE_CLOSING;
                            stg_cnt         <= 4'd1;
                            nudge_buzzer_on <= 1'b1;
                        end else if (reopen_trigger || open_btn_hold || (same_floor_rehall && policy_late_rehall_reopen)) begin
                            door_state <= `DR_REOPENING;
                            stg_cnt    <= 4'd1;
                        end else if (stg_cnt >= `DEF_CLOSE_TICKS) begin
                            door_state <= `DR_CLOSED_LOCKED;
                            stg_cnt    <= 4'd0;
                        end else begin
                            stg_cnt <= stg_cnt + 4'd1;
                        end
                    end

                    `DR_REOPENING: begin
                        if (stg_cnt >= `DEF_OPEN_TICKS) begin
                            door_state <= `DR_DWELL_OPEN;
                            stg_cnt    <= 4'd1;
                        end else begin
                            stg_cnt <= stg_cnt + 4'd1;
                        end
                    end

                    `DR_NUDGE_CLOSING: begin
                        nudge_buzzer_on <= 1'b1;
                        if (overload_hold_door) begin
                            door_state      <= `DR_DWELL_OPEN;
                            nudge_buzzer_on <= 1'b0;
                            stg_cnt         <= 4'd1;
                        end else if (stg_cnt >= `DEF_NUDGE_TICKS) begin
                            door_state      <= `DR_CLOSED_LOCKED;
                            nudge_buzzer_on <= 1'b0;
                            stg_cnt         <= 4'd0;
                        end else begin
                            stg_cnt <= stg_cnt + 4'd1;
                        end
                    end

                    `DR_STUCK_OPEN: begin
                        nudge_buzzer_on <= 1'b1;
                        if (manual_reset || close_btn_pulse) begin
                            door_state      <= `DR_NUDGE_CLOSING;
                            stg_cnt         <= 4'd1;
                        end
                    end

                    default: begin
                        door_state <= `DR_CLOSED_LOCKED;
                        stg_cnt    <= 4'd0;
                    end
                endcase
            end
        end
    end
endmodule
