`include "liftcore_defs.vh"

module lift_telemetry (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        floor_arrived_pulse,
    input  wire        stop_serviced_pulse,
    input  wire        bypass_hall_event,
    input  wire        reopen_trigger,
    input  wire        fire_active,
    input  wire        safety_hit_now,
    output reg  [15:0] cnt_floors_moved,
    output reg  [15:0] cnt_door_stops,
    output reg  [15:0] cnt_full_bypass,
    output reg  [15:0] cnt_curtain_saves,
    output reg  [15:0] cnt_fire_ticks,
    output reg  [15:0] cnt_safety_trips
);
    reg prev_safety_hit;
    reg prev_bypass;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt_floors_moved  <= 16'd0;
            cnt_door_stops    <= 16'd0;
            cnt_full_bypass   <= 16'd0;
            cnt_curtain_saves <= 16'd0;
            cnt_fire_ticks    <= 16'd0;
            cnt_safety_trips  <= 16'd0;
            prev_safety_hit   <= 1'b0;
            prev_bypass       <= 1'b0;
        end else begin
            prev_safety_hit <= safety_hit_now;
            prev_bypass     <= bypass_hall_event;

            if (floor_arrived_pulse)
                cnt_floors_moved <= cnt_floors_moved + 16'd1;

            if (stop_serviced_pulse)
                cnt_door_stops <= cnt_door_stops + 16'd1;

            if (bypass_hall_event && (floor_arrived_pulse || !prev_bypass))
                cnt_full_bypass <= cnt_full_bypass + 16'd1;

            if (reopen_trigger)
                cnt_curtain_saves <= cnt_curtain_saves + 16'd1;

            if (fire_active)
                cnt_fire_ticks <= cnt_fire_ticks + 16'd1;

            if (safety_hit_now && !prev_safety_hit)
                cnt_safety_trips <= cnt_safety_trips + 16'd1;
        end
    end
endmodule
