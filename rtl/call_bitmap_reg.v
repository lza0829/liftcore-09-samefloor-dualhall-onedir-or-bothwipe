`include "liftcore_defs.vh"

module call_bitmap_reg (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] hall_up_set,
    input  wire [7:0] hall_dn_set,
    input  wire [7:0] car_call_set,
    input  wire [7:0] car_double_tap,
    input  wire [2:0] cur_floor,
    input  wire       in_door_zone,
    input  wire       clear_cur_car,
    input  wire       clear_cur_up,
    input  wire       clear_cur_dn,
    input  wire       wipe_all_calls,
    input  wire       full_load_active,
    input  wire       policy_full_wipe_hall,
    input  wire       policy_allow_cancel_car,
    output reg  [7:0] hall_up_bmp,
    output reg  [7:0] hall_dn_bmp,
    output reg  [7:0] car_call_bmp
);
    // 计算轿内选层是否多于一个目标（唯一目标层不允许反悔全清以免轿厢半途悬停无去向）
    wire [3:0] car_cnt = car_call_bmp[0] + car_call_bmp[1] + car_call_bmp[2] + car_call_bmp[3]
                       + car_call_bmp[4] + car_call_bmp[5] + car_call_bmp[6] + car_call_bmp[7];
    wire multi_car_targets = (car_cnt > 4'd1);

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            hall_up_bmp  <= 8'b0000_0000;
            hall_dn_bmp  <= 8'b0000_0000;
            car_call_bmp <= 8'b0000_0000;
        end else if (wipe_all_calls) begin
            hall_up_bmp  <= 8'b0000_0000;
            hall_dn_bmp  <= 8'b0000_0000;
            car_call_bmp <= 8'b0000_0000;
        end else begin
            // 锁存新增呼梯（8楼无上呼，1楼无下呼）
            hall_up_bmp  <= hall_up_bmp  | (hall_up_set & 8'b0111_1111);
            hall_dn_bmp  <= hall_dn_bmp  | (hall_dn_set & 8'b1111_1110);
            car_call_bmp <= car_call_bmp | car_call_set;

            // 到站开门消号
            if (clear_cur_car)
                car_call_bmp[cur_floor] <= 1'b0;
            if (clear_cur_up)
                hall_up_bmp[cur_floor] <= 1'b0;
            if (clear_cur_dn)
                hall_dn_bmp[cur_floor] <= 1'b0;

            // 满载飞站经过平层时：默认保留厅外呼梯灯（policy_full_wipe_hall==0），若切至抹除口径则清本层外呼
            if (full_load_active && policy_full_wipe_hall && in_door_zone && !car_call_bmp[cur_floor]) begin
                hall_up_bmp[cur_floor] <= 1'b0;
                hall_dn_bmp[cur_floor] <= 1'b0;
            end

            // 轿内双击反悔消号（仅当允许消号口径开启、非当前所在平层、且轿内不止唯一目标时生效）
            if (policy_allow_cancel_car && multi_car_targets) begin
                for (i = 0; i < 8; i = i + 1) begin
                    if (car_double_tap[i] && (i[2:0] != cur_floor)) begin
                        car_call_bmp[i] <= 1'b0;
                    end
                end
            end
        end
    end
endmodule
