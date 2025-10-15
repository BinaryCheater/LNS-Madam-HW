/*******************************************************************************
 * Module: quotient_remainder_processor
 * 
 * Description:
 *   商移位与余数独热编码处理器
 *   根据论文 Fig.6，执行以下操作：
 *   1. 计算商 (quotient): q = floor(exp / B)
 *   2. 计算余数 (remainder): r = exp mod B
 *   3. 余数独热编码: 将余数转换为独热码
 *   4. 根据符号进行二补码处理
 *
 * Parameters:
 *   VECTOR_SIZE  - 向量长度
 *   EXP_WIDTH    - 指数位宽
 *   BASE_FACTOR  - 基数因子 B
 *
 * Pipeline: 1 级
 ******************************************************************************/

module quotient_remainder_processor #(
    parameter VECTOR_SIZE = 16,
    parameter EXP_WIDTH   = 7,
    parameter BASE_FACTOR = 4
) (
    input  wire                                  clk,
    input  wire                                  rst_n,
    input  wire                                  valid_in,
    
    // 来自 LNS 乘法器的结果
    input  wire [VECTOR_SIZE-1:0]                sign_in,
    input  wire [VECTOR_SIZE*EXP_WIDTH-1:0]      exp_in,
    
    // 输出
    output reg  [VECTOR_SIZE*(EXP_WIDTH+1)-1:0]  quotient_out,
    output reg  [VECTOR_SIZE*BASE_FACTOR-1:0]    remainder_onehot,
    output reg                                   valid_out
);

    //==========================================================================
    // 本地参数
    //==========================================================================
    localparam QUOT_WIDTH = EXP_WIDTH + 1;  // 商位宽 (可能需要额外1位用于符号扩展)
    
    //==========================================================================
    // 内部信号
    //==========================================================================
    reg [QUOT_WIDTH-1:0]     quotient_comb   [0:VECTOR_SIZE-1];
    reg [BASE_FACTOR-1:0]    remainder_oh    [0:VECTOR_SIZE-1];
    reg [EXP_WIDTH-1:0]      exp_abs         [0:VECTOR_SIZE-1];
    reg [EXP_WIDTH-1:0]      remainder_val   [0:VECTOR_SIZE-1];
    
    //==========================================================================
    // 组合逻辑: 商和余数计算
    //==========================================================================
    integer i;
    always @(*) begin
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin
            // 提取当前元素的指数
            exp_abs[i] = exp_in[i*EXP_WIDTH +: EXP_WIDTH];
            
            // 计算商: q = exp / BASE_FACTOR
            // 使用右移实现除法 (假设 BASE_FACTOR 是 2 的幂)
            if (BASE_FACTOR == 2)
                quotient_comb[i] = {{1{1'b0}}, exp_abs[i] >> 1};
            else if (BASE_FACTOR == 4)
                quotient_comb[i] = {{1{1'b0}}, exp_abs[i] >> 2};
            else if (BASE_FACTOR == 8)
                quotient_comb[i] = {{1{1'b0}}, exp_abs[i] >> 3};
            else if (BASE_FACTOR == 16)
                quotient_comb[i] = {{1{1'b0}}, exp_abs[i] >> 4};
            else
                quotient_comb[i] = {{1{1'b0}}, exp_abs[i] / BASE_FACTOR};
            
            // 计算余数: r = exp mod BASE_FACTOR
            if (BASE_FACTOR == 2)
                remainder_val[i] = exp_abs[i] & 7'h1;
            else if (BASE_FACTOR == 4)
                remainder_val[i] = exp_abs[i] & 7'h3;
            else if (BASE_FACTOR == 8)
                remainder_val[i] = exp_abs[i] & 7'h7;
            else if (BASE_FACTOR == 16)
                remainder_val[i] = exp_abs[i] & 7'hF;
            else
                remainder_val[i] = exp_abs[i] % BASE_FACTOR;
            
            // 根据符号位处理商 (负数需要二补码)
            if (sign_in[i]) begin
                quotient_comb[i] = ~quotient_comb[i] + 1'b1;  // 二补码
            end
            
            // 余数独热编码
            remainder_oh[i] = {BASE_FACTOR{1'b0}};
            if (remainder_val[i] < BASE_FACTOR) begin
                remainder_oh[i][remainder_val[i]] = 1'b1;
            end
        end
    end
    
    //==========================================================================
    // 流水线寄存器
    //==========================================================================
    integer j, k;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            quotient_out      <= {(VECTOR_SIZE*QUOT_WIDTH){1'b0}};
            remainder_onehot  <= {(VECTOR_SIZE*BASE_FACTOR){1'b0}};
            valid_out         <= 1'b0;
        end else begin
            // 打包商
            for (j = 0; j < VECTOR_SIZE; j = j + 1) begin
                quotient_out[j*QUOT_WIDTH +: QUOT_WIDTH] <= quotient_comb[j];
            end
            
            // 打包余数独热码
            for (k = 0; k < VECTOR_SIZE; k = k + 1) begin
                remainder_onehot[k*BASE_FACTOR +: BASE_FACTOR] <= remainder_oh[k];
            end
            
            valid_out <= valid_in;
        end
    end

endmodule

