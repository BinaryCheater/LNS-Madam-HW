/*******************************************************************************
 * Module: lns_madam_vector_mac
 * 
 * Description:
 *   LNS-Madam Vector MAC Unit - Top Level Module
 *   执行 LNS 格式向量的乘累加运算，输出整数格式的部分和
 *   
 * Architecture:
 *   1. LNS Multiplication (指数加法 + 符号异或)
 *   2. Quotient Shifting & Remainder One-hot Coding
 *   3. Shifted Quotient Reduction Trees
 *   4. Constant Dot-Product
 *   5. Partial Sum Accumulation
 *
 * Parameters:
 *   VECTOR_SIZE  - 向量长度 (VS)
 *   DATA_WIDTH   - LNS 数据位宽 (W)
 *   EXP_WIDTH    - 指数位宽
 *   BASE_FACTOR  - 基数因子 (B)
 *   ACCUM_WIDTH  - 累加器位宽
 *
 * Author: Auto-generated based on LNS-Madam paper
 * Date: 2025-10-15
 ******************************************************************************/

module lns_madam_vector_mac #(
    parameter VECTOR_SIZE  = 16,      // 向量长度
    parameter DATA_WIDTH   = 8,       // LNS 数据总位宽
    parameter EXP_WIDTH    = 7,       // 指数位宽 (1位符号 + 7位指数)
    parameter BASE_FACTOR  = 4,       // 基数因子 B
    parameter ACCUM_WIDTH  = 32       // 累加器位宽
) (
    input  wire                              clk,
    input  wire                              rst_n,
    input  wire                              valid_in,
    
    // LNS 格式输入: [符号位 | 指数位]
    input  wire [VECTOR_SIZE*DATA_WIDTH-1:0] vec_a,     // 向量 A (如权重)
    input  wire [VECTOR_SIZE*DATA_WIDTH-1:0] vec_b,     // 向量 B (如激活)
    
    // 控制信号
    input  wire                              accumulate, // 1: 累加; 0: 清零重新开始
    
    // 输出
    output wire [ACCUM_WIDTH-1:0]            result,     // 整数格式部分和
    output wire                              valid_out,
    output wire                              overflow    // 溢出标志
);

    //==========================================================================
    // 流水线级定义
    //==========================================================================
    // Stage 1: LNS Multiplication (1 级)
    // Stage 2: Quotient Shifting & Remainder Encoding (1 级)
    // Stage 3: Reduction Trees (1 级)
    // Stage 4-5: Constant Dot-Product (2 级: 移位 + 求和)
    // Stage 6: Accumulation (1 级)
    
    localparam PIPELINE_DEPTH = 6;
    
    //==========================================================================
    // 内部信号
    //==========================================================================
    
    // Stage 1: LNS 乘法结果
    wire [VECTOR_SIZE-1:0]               mult_sign;           // 符号位
    wire [VECTOR_SIZE*EXP_WIDTH-1:0]     mult_exp;            // 指数
    wire                                 stage1_valid;
    
    // Stage 2: 商和余数
    wire [VECTOR_SIZE*(EXP_WIDTH+1)-1:0] quotient;            // 商
    wire [VECTOR_SIZE*BASE_FACTOR-1:0]   remainder_onehot;    // 余数独热编码
    wire                                 stage2_valid;
    
    // Stage 3: 约简树输出
    wire [BASE_FACTOR*(EXP_WIDTH+4)-1:0] reduced_quotient;    // 约简后的商
    wire                                 stage3_valid;
    
    // Stage 4: 点积结果
    wire [ACCUM_WIDTH-1:0]               dotprod_result;
    wire                                 stage4_valid;
    
    // 流水线控制
    reg  [PIPELINE_DEPTH-1:0]            valid_pipe;
    reg  [PIPELINE_DEPTH-1:0]            accum_pipe;
    
    //==========================================================================
    // 流水线控制逻辑
    //==========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_pipe <= {PIPELINE_DEPTH{1'b0}};
            accum_pipe <= {PIPELINE_DEPTH{1'b0}};
        end else begin
            valid_pipe <= {valid_pipe[PIPELINE_DEPTH-2:0], valid_in};
            accum_pipe <= {accum_pipe[PIPELINE_DEPTH-2:0], accumulate};
        end
    end
    
    assign stage1_valid = valid_pipe[0];
    assign stage2_valid = valid_pipe[1];
    assign stage3_valid = valid_pipe[2];
    assign stage4_valid = valid_pipe[3];  // constant_dotproduct 输入
    wire   stage5_valid = valid_pipe[4];  // constant_dotproduct 输出
    assign valid_out    = valid_pipe[5];  // accumulator 输出
    
    //==========================================================================
    // Stage 1: LNS 向量乘法
    //==========================================================================
    lns_vector_multiplier #(
        .VECTOR_SIZE (VECTOR_SIZE),
        .DATA_WIDTH  (DATA_WIDTH),
        .EXP_WIDTH   (EXP_WIDTH)
    ) u_lns_mult (
        .clk         (clk),
        .rst_n       (rst_n),
        .valid_in    (valid_in),
        .vec_a       (vec_a),
        .vec_b       (vec_b),
        .sign_out    (mult_sign),
        .exp_out     (mult_exp),
        .valid_out   (/* stage1_valid */)
    );
    
    //==========================================================================
    // Stage 2: 商移位与余数独热编码
    //==========================================================================
    quotient_remainder_processor #(
        .VECTOR_SIZE  (VECTOR_SIZE),
        .EXP_WIDTH    (EXP_WIDTH),
        .BASE_FACTOR  (BASE_FACTOR)
    ) u_qr_proc (
        .clk              (clk),
        .rst_n            (rst_n),
        .valid_in         (stage1_valid),
        .sign_in          (mult_sign),
        .exp_in           (mult_exp),
        .quotient_out     (quotient),
        .remainder_onehot (remainder_onehot),
        .valid_out        (/* stage2_valid */)
    );
    
    //==========================================================================
    // Stage 3: 移位商约简树
    //==========================================================================
    reduction_tree_bank #(
        .VECTOR_SIZE  (VECTOR_SIZE),
        .BASE_FACTOR  (BASE_FACTOR),
        .INPUT_WIDTH  (EXP_WIDTH+1),
        .OUTPUT_WIDTH (EXP_WIDTH+4)
    ) u_reduction (
        .clk             (clk),
        .rst_n           (rst_n),
        .valid_in        (stage2_valid),
        .quotient_in     (quotient),
        .remainder_onehot(remainder_onehot),  // 新增：连接余数独热编码
        .quotient_out    (reduced_quotient),
        .valid_out       (/* stage3_valid */)
    );
    
    //==========================================================================
    // Stage 4: 常数点积
    //==========================================================================
    constant_dotproduct #(
        .VECTOR_SIZE  (VECTOR_SIZE),
        .BASE_FACTOR  (BASE_FACTOR),
        .QUOT_WIDTH   (EXP_WIDTH+4),
        .ACCUM_WIDTH  (ACCUM_WIDTH)
    ) u_dotprod (
        .clk              (clk),
        .rst_n            (rst_n),
        .valid_in         (stage3_valid),
        .reduced_quotient (reduced_quotient),
        .remainder_onehot (remainder_onehot),  // 从 stage 2 延迟过来
        .result           (dotprod_result),
        .valid_out        (/* stage4_valid */)
    );
    
    //==========================================================================
    // Stage 5: 部分和累加
    //==========================================================================
    partial_sum_accumulator #(
        .ACCUM_WIDTH  (ACCUM_WIDTH)
    ) u_accumulator (
        .clk          (clk),
        .rst_n        (rst_n),
        .valid_in     (stage5_valid),
        .accumulate   (accum_pipe[5]),
        .data_in      (dotprod_result),
        .result       (result),
        .overflow     (overflow)
    );
    
endmodule

