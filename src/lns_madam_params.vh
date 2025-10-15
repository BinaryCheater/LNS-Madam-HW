/*******************************************************************************
 * File: lns_madam_params.vh
 * 
 * Description:
 *   LNS-Madam 系统参数配置文件
 *   包含可配置的参数定义，方便不同应用场景下的定制
 *
 * Usage:
 *   在需要使用这些参数的模块中添加:
 *   `include "lns_madam_params.vh"
 *
 * Author: Auto-generated
 * Date: 2025-10-15
 ******************************************************************************/

`ifndef LNS_MADAM_PARAMS_VH
`define LNS_MADAM_PARAMS_VH

//==============================================================================
// 向量处理配置
//==============================================================================

// 向量长度选项 - 根据应用需求选择
`ifndef VECTOR_SIZE
    `define VECTOR_SIZE         16      // 默认向量长度
`endif

// 支持的向量长度预设
`define VS_8                    8
`define VS_16                   16
`define VS_32                   32
`define VS_64                   64
`define VS_128                  128

//==============================================================================
// LNS 数据格式配置
//==============================================================================

// LNS 数据位宽 (符号位 + 指数位)
`ifndef DATA_WIDTH
    `define DATA_WIDTH          8       // 默认 8-bit LNS
`endif

// 指数位宽
`ifndef EXP_WIDTH
    `define EXP_WIDTH           7       // 7-bit 指数 (1-bit 符号在最高位)
`endif

// LNS 格式预设
`define LNS_8BIT_FMT            8       // 8-bit LNS (1符号 + 7指数)
`define LNS_16BIT_FMT           16      // 16-bit LNS (1符号 + 15指数)
`define LNS_32BIT_FMT           32      // 32-bit LNS (1符号 + 31指数)

//==============================================================================
// 基数因子配置 (必须是2的幂)
//==============================================================================

`ifndef BASE_FACTOR
    `define BASE_FACTOR         4       // 默认基数因子 B=4
`endif

// 支持的基数因子
`define B_2                     2
`define B_4                     4
`define B_8                     8
`define B_16                    16

//==============================================================================
// 累加器配置
//==============================================================================

// 累加器位宽 - 应足够大以避免溢出
`ifndef ACCUM_WIDTH
    `define ACCUM_WIDTH         32      // 默认 32-bit 累加器
`endif

// 累加器位宽预设
`define ACCUM_16BIT             16
`define ACCUM_32BIT             32
`define ACCUM_64BIT             64

//==============================================================================
// 性能优化配置
//==============================================================================

// 流水线深度
`ifndef PIPELINE_DEPTH
    `define PIPELINE_DEPTH      5       // 默认 5 级流水线
`endif

// 时钟周期 (用于仿真)
`ifndef CLK_PERIOD
    `define CLK_PERIOD          10      // 10ns = 100MHz
`endif

//==============================================================================
// 特殊配置场景
//==============================================================================

// 配置1: 低精度高吞吐量 (8-bit LNS, 大向量)
`ifdef CONFIG_LOW_PRECISION_HIGH_THROUGHPUT
    `undef VECTOR_SIZE
    `undef DATA_WIDTH
    `undef EXP_WIDTH
    `undef BASE_FACTOR
    `undef ACCUM_WIDTH
    
    `define VECTOR_SIZE         64
    `define DATA_WIDTH          8
    `define EXP_WIDTH           7
    `define BASE_FACTOR         4
    `define ACCUM_WIDTH         32
`endif

// 配置2: 中等精度平衡 (16-bit LNS, 中等向量)
`ifdef CONFIG_MEDIUM_PRECISION_BALANCED
    `undef VECTOR_SIZE
    `undef DATA_WIDTH
    `undef EXP_WIDTH
    `undef BASE_FACTOR
    `undef ACCUM_WIDTH
    
    `define VECTOR_SIZE         32
    `define DATA_WIDTH          16
    `define EXP_WIDTH           15
    `define BASE_FACTOR         8
    `define ACCUM_WIDTH         48
`endif

// 配置3: 高精度 (32-bit LNS, 小向量)
`ifdef CONFIG_HIGH_PRECISION
    `undef VECTOR_SIZE
    `undef DATA_WIDTH
    `undef EXP_WIDTH
    `undef BASE_FACTOR
    `undef ACCUM_WIDTH
    
    `define VECTOR_SIZE         16
    `define DATA_WIDTH          32
    `define EXP_WIDTH           31
    `define BASE_FACTOR         16
    `define ACCUM_WIDTH         64
`endif

//==============================================================================
// 调试与仿真配置
//==============================================================================

// 使能仿真调试输出
`ifdef SIMULATION
    `define DEBUG_ENABLE
    `define ASSERT_ENABLE
`endif

// 仿真时间限制
`ifndef SIM_TIME_LIMIT
    `define SIM_TIME_LIMIT      100000  // 100us
`endif

`endif // LNS_MADAM_PARAMS_VH

