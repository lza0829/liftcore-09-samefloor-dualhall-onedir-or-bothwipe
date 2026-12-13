`include "liftcore_defs.vh"

module shaft_pos_tracker (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [2:0] init_floor,
    input  wire       motor_up_en,
    input  wire       motor_dn_en,
    output reg  [2:0] cur_floor,
    output reg  [3:0] travel_sub_tick,
    output wire       in_door_zone,
    output reg        floor_arrived_pulse
);
    // 仅当层间步进计数为 0 时，轿厢对准平层舌片门区
    assign in_door_zone = (travel_sub_tick == 4'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cur_floor           <= init_floor;
            travel_sub_tick     <= 4'd0;
            floor_arrived_pulse <= 1'b0;
        end else begin
            floor_arrived_pulse <= 1'b0;

            if (motor_up_en && !motor_dn_en) begin
                if (cur_floor < 3'd7) begin
                    if (travel_sub_tick + 4'd1 >= `DEF_TRAVEL_TICKS) begin
                        travel_sub_tick     <= 4'd0;
                        cur_floor           <= cur_floor + 3'd1;
                        floor_arrived_pulse <= 1'b1;
                    end else begin
                        travel_sub_tick <= travel_sub_tick + 4'd1;
                    end
                end else begin
                    travel_sub_tick <= 4'd0;
                end
            end else if (motor_dn_en && !motor_up_en) begin
                if (cur_floor > 3'd0) begin
                    if (travel_sub_tick + 4'd1 >= `DEF_TRAVEL_TICKS) begin
                        travel_sub_tick     <= 4'd0;
                        cur_floor           <= cur_floor - 3'd1;
                        floor_arrived_pulse <= 1'b1;
                    end else begin
                        travel_sub_tick <= travel_sub_tick + 4'd1;
                    end
                end else begin
                    travel_sub_tick <= 4'd0;
                end
            end
        end
    end
endmodule
