`include "liftcore_defs.vh"

module look_dir_scanner (
    input  wire [2:0] cur_floor,
    input  wire [1:0] cur_dir,
    input  wire [7:0] hall_up_bmp,
    input  wire [7:0] hall_dn_bmp,
    input  wire [7:0] car_call_bmp,
    input  wire       full_load_active,
    input  wire       fire_active,
    input  wire [2:0] fire_target_floor,
    input  wire       idle_homing_req,
    input  wire       policy_far_rev_turn_now,
    output reg  [1:0] next_dir,
    output reg        stop_here_req,
    output reg        clear_car_here,
    output reg        clear_up_here,
    output reg        clear_dn_here,
    output reg        bypass_hall_event
);
    // 满载时仅扫描轿内选层，忽略厅外上下呼梯
    wire [7:0] eff_hall_up = full_load_active ? 8'b0000_0000 : hall_up_bmp;
    wire [7:0] eff_hall_dn = full_load_active ? 8'b0000_0000 : hall_dn_bmp;
    wire [7:0] all_req     = car_call_bmp | eff_hall_up | eff_hall_dn;

    reg any_above;
    reg any_below;
    integer k;
    always @(*) begin
        any_above = 1'b0;
        any_below = 1'b0;
        for (k = 0; k < 8; k = k + 1) begin
            if ((k[2:0] > cur_floor) && all_req[k])
                any_above = 1'b1;
            if ((k[2:0] < cur_floor) && all_req[k])
                any_below = 1'b1;
        end
    end

    wire raw_hall_here = hall_up_bmp[cur_floor] || hall_dn_bmp[cur_floor];

    always @(*) begin
        next_dir          = cur_dir;
        stop_here_req     = 1'b0;
        clear_car_here    = 1'b0;
        clear_up_here     = 1'b0;
        clear_dn_here     = 1'b0;
        bypass_hall_event = 1'b0;

        if (fire_active) begin
            if (cur_floor > fire_target_floor) begin
                next_dir      = `DIR_DOWN;
                stop_here_req = 1'b0;
            end else if (cur_floor < fire_target_floor) begin
                next_dir      = `DIR_UP;
                stop_here_req = 1'b0;
            end else begin
                next_dir      = `DIR_IDLE;
                stop_here_req = 1'b1;
            end
        end else begin
            // 满载飞站统计：本层无轿内选层但有厅外呼梯时，飞站越过不停车
            if (full_load_active && !car_call_bmp[cur_floor] && raw_hall_here && (any_above || any_below)) begin
                bypass_hall_event = 1'b1;
            end

            case (cur_dir)
                `DIR_UP: begin
                    if (car_call_bmp[cur_floor] || eff_hall_up[cur_floor]) begin
                        stop_here_req  = 1'b1;
                        clear_car_here = car_call_bmp[cur_floor];
                        clear_up_here  = eff_hall_up[cur_floor];
                        next_dir       = any_above ? `DIR_UP : (any_below ? `DIR_DOWN : `DIR_IDLE);
                    end else if (!any_above && eff_hall_dn[cur_floor]) begin
                        // 上行最远端仅剩本层反向（下呼）请求
                        stop_here_req  = 1'b1;
                        if (policy_far_rev_turn_now) begin
                            next_dir      = `DIR_DOWN;
                            clear_dn_here = 1'b1;
                        end else begin
                            next_dir      = any_below ? `DIR_DOWN : `DIR_IDLE;
                            clear_dn_here = 1'b1;
                        end
                    end else if (any_above) begin
                        next_dir = `DIR_UP;
                    end else if (any_below) begin
                        next_dir = `DIR_DOWN;
                    end else begin
                        next_dir = `DIR_IDLE;
                    end
                end

                `DIR_DOWN: begin
                    if (car_call_bmp[cur_floor] || eff_hall_dn[cur_floor]) begin
                        stop_here_req  = 1'b1;
                        clear_car_here = car_call_bmp[cur_floor];
                        clear_dn_here  = eff_hall_dn[cur_floor];
                        next_dir       = any_below ? `DIR_DOWN : (any_above ? `DIR_UP : `DIR_IDLE);
                    end else if (!any_below && eff_hall_up[cur_floor]) begin
                        stop_here_req  = 1'b1;
                        if (policy_far_rev_turn_now) begin
                            next_dir      = `DIR_UP;
                            clear_up_here = 1'b1;
                        end else begin
                            next_dir      = any_above ? `DIR_UP : `DIR_IDLE;
                            clear_up_here = 1'b1;
                        end
                    end else if (any_below) begin
                        next_dir = `DIR_DOWN;
                    end else if (any_above) begin
                        next_dir = `DIR_UP;
                    end else begin
                        next_dir = `DIR_IDLE;
                    end
                end

                default: begin
                    if (all_req[cur_floor]) begin
                        stop_here_req  = 1'b1;
                        clear_car_here = car_call_bmp[cur_floor];
                        if (eff_hall_up[cur_floor]) begin
                            clear_up_here = 1'b1;
                            next_dir      = any_above ? `DIR_UP : `DIR_IDLE;
                        end else if (eff_hall_dn[cur_floor]) begin
                            clear_dn_here = 1'b1;
                            next_dir      = any_below ? `DIR_DOWN : `DIR_IDLE;
                        end
                    end else if (any_above) begin
                        next_dir = `DIR_UP;
                    end else if (any_below) begin
                        next_dir = `DIR_DOWN;
                    end else if (idle_homing_req && (cur_floor > 3'd0)) begin
                        next_dir = `DIR_DOWN;
                    end else begin
                        next_dir = `DIR_IDLE;
                    end
                end
            endcase
        end
    end
endmodule
