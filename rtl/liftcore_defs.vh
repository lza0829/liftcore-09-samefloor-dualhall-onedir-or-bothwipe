`ifndef LIFTCORE_DEFS_VH
`define LIFTCORE_DEFS_VH

// 轿厢运行方向编码
`define DIR_IDLE          2'd0
`define DIR_UP            2'd1
`define DIR_DOWN          2'd2

// 厅轿门锁六态编码
`define DR_CLOSED_LOCKED  3'd0
`define DR_OPENING        3'd1
`define DR_DWELL_OPEN     3'd2
`define DR_CLOSING        3'd3
`define DR_REOPENING      3'd4
`define DR_NUDGE_CLOSING  3'd5
`define DR_STUCK_OPEN     3'd6

// 轿底称重负载档位编码
`define LOAD_NORMAL       2'd0
`define LOAD_FULL         2'd1
`define LOAD_OVER         2'd2

// 消防迫降状态编码
`define FIRE_INACTIVE     2'd0
`define FIRE_NEAR_STOP    2'd1
`define FIRE_HOMING       2'd2
`define FIRE_BASE_OPEN    2'd3

// 默认拍数参数
`define DEF_TRAVEL_TICKS  4'd3
`define DEF_OPEN_TICKS    4'd2
`define DEF_DWELL_TICKS   4'd3
`define DEF_CLOSE_TICKS   4'd2
`define DEF_NUDGE_TICKS   4'd4
`define DEF_CURTAIN_LIMIT 4'd3
`define DEF_IDLE_PARK_CNT 8'd18

`endif
