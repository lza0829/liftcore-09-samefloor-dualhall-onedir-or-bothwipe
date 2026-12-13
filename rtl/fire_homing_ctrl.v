`include "liftcore_defs.vh"

module fire_homing_ctrl (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       fire_signal_in,
    input  wire [2:0] cur_floor,
    input  wire [1:0] cur_dir,
    input  wire       in_door_zone,
    input  wire [2:0] door_state,
    input  wire       policy_fire_near_evac,
    output reg  [1:0] fire_state,
    output wire       fire_active,
    output reg  [2:0] fire_target_floor,
    output reg        wipe_calls_pulse,
    output wire       fire_force_close,
    output wire       fire_keep_base_open
);
    assign fire_active         = (fire_state != `FIRE_INACTIVE);
    assign fire_keep_base_open = (fire_state == `FIRE_BASE_OPEN) && (cur_floor == 3'd0) && in_door_zone;
    assign fire_force_close    = (fire_state == `FIRE_HOMING) && (cur_floor != 3'd0);

    reg near_evac_done;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fire_state        <= `FIRE_INACTIVE;
            fire_target_floor <= 3'd0;
            wipe_calls_pulse  <= 1'b0;
            near_evac_done    <= 1'b0;
        end else begin
            wipe_calls_pulse <= 1'b0;

            if (!fire_signal_in) begin
                fire_state        <= `FIRE_INACTIVE;
                fire_target_floor <= 3'd0;
                near_evac_done    <= 1'b0;
            end else begin
                case (fire_state)
                    `FIRE_INACTIVE: begin
                        wipe_calls_pulse <= 1'b1;
                        if (cur_floor == 3'd0 && in_door_zone) begin
                            fire_state        <= `FIRE_BASE_OPEN;
                            fire_target_floor <= 3'd0;
                        end else if (policy_fire_near_evac && (cur_dir == `DIR_UP) && (cur_floor < 3'd7) && !in_door_zone) begin
                            fire_state        <= `FIRE_NEAR_STOP;
                            fire_target_floor <= cur_floor + 3'd1;
                            near_evac_done    <= 1'b0;
                        end else begin
                            fire_state        <= `FIRE_HOMING;
                            fire_target_floor <= 3'd0;
                        end
                    end

                    `FIRE_NEAR_STOP: begin
                        if ((cur_floor == fire_target_floor) && (door_state == `DR_DWELL_OPEN)) begin
                            near_evac_done <= 1'b1;
                        end else if (near_evac_done && (door_state == `DR_CLOSED_LOCKED)) begin
                            fire_state        <= `FIRE_HOMING;
                            fire_target_floor <= 3'd0;
                        end
                    end

                    `FIRE_HOMING: begin
                        fire_target_floor <= 3'd0;
                        if ((cur_floor == 3'd0) && in_door_zone) begin
                            fire_state <= `FIRE_BASE_OPEN;
                        end
                    end

                    `FIRE_BASE_OPEN: begin
                        fire_target_floor <= 3'd0;
                    end

                    default: begin
                        fire_state <= `FIRE_INACTIVE;
                    end
                endcase
            end
        end
    end
endmodule
