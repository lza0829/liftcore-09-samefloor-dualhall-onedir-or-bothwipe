`include "liftcore_defs.vh"

module safety_chain_monitor (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       in_door_zone,
    input  wire       door_is_locked,
    input  wire       cand_door_open_act,
    input  wire       cand_motor_up,
    input  wire       cand_motor_dn,
    input  wire       fault_force_unzone_open,
    input  wire       fault_force_open_move,
    input  wire       fault_lock_short_stuck,
    input  wire       manual_reset,
    input  wire       policy_short_check_on_move,
    output wire       safety_hit_now,
    output reg        safety_locked,
    output reg  [3:0] safety_fault_code,
    output wire       final_motor_up,
    output wire       final_motor_dn,
    output wire       final_door_open_drive,
    output wire       brake_engaged
);
    wire eff_open_attempt = cand_door_open_act || fault_force_unzone_open;
    wire eff_move_up      = cand_motor_up || fault_force_open_move;
    wire eff_move_dn      = cand_motor_dn;

    // 致命违例一：轿厢不在平层门区舌片内，却出现门锁脱开或开门驱动
    wire unzone_open_clash = (!in_door_zone) && eff_open_attempt;
    // 致命违例二：厅轿门锁尚未闭合到位，却出现曳引电机上行或下行驱动
    wire unlocked_move_clash = (!door_is_locked || eff_open_attempt) && (eff_move_up || eff_move_dn);
    // 致命违例三：门锁触点短接粘连自检（明明处于敞门行程但短接回路伪报已锁死）
    wire short_circuit_clash = fault_lock_short_stuck &&
                               (policy_short_check_on_move ? (eff_move_up || eff_move_dn) : cand_door_open_act);
    // 致命违例四：上下行曳引同拍双吸合短路
    wire dual_dir_clash = eff_move_up && eff_move_dn;

    assign safety_hit_now = unzone_open_clash || unlocked_move_clash || short_circuit_clash || dual_dir_clash;

    reg [3:0] code_comb;
    always @(*) begin
        code_comb = 4'd0;
        if (unzone_open_clash)
            code_comb = 4'd1;
        else if (unlocked_move_clash)
            code_comb = 4'd2;
        else if (short_circuit_clash)
            code_comb = 4'd3;
        else if (dual_dir_clash)
            code_comb = 4'd4;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            safety_locked     <= 1'b0;
            safety_fault_code <= 4'd0;
        end else begin
            if (safety_hit_now) begin
                safety_locked     <= 1'b1;
                safety_fault_code <= code_comb;
            end else if (manual_reset) begin
                safety_locked     <= 1'b0;
                safety_fault_code <= 4'd0;
            end
        end
    end

    // 硬件零延迟安全切断继电级：一旦触发或锁存，当拍彻底封死曳引与非门区开门并抱死制动器
    wire cutoff = safety_hit_now || safety_locked;
    assign brake_engaged         = cutoff || (!cand_motor_up && !cand_motor_dn) || !door_is_locked;
    assign final_motor_up        = (!cutoff && door_is_locked && in_door_zone_or_moving(in_door_zone, door_is_locked)) ? cand_motor_up : 1'b0;
    assign final_motor_dn        = (!cutoff && door_is_locked && in_door_zone_or_moving(in_door_zone, door_is_locked)) ? cand_motor_dn : 1'b0;
    assign final_door_open_drive = (!cutoff && in_door_zone) ? cand_door_open_act : 1'b0;

    function in_door_zone_or_moving;
        input dz;
        input dlk;
        begin
            in_door_zone_or_moving = dlk && (dz || !dz);
        end
    endfunction
endmodule
