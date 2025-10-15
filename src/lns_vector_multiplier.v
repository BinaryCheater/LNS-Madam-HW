/*******************************************************************************
 * Module: lns_vector_multiplier
 * 
 * Description:
 *   LNS 向量乘法器 - 在对数域中执行乘法运算
 *   LNS 乘法: log(a*b) = log(a) + log(b)
 *   符号处理: sign(a*b) = sign(a) XOR sign(b)
 *
 * Parameters:
 *   VECTOR_SIZE - 向量长度
 *   DATA_WIDTH  - 每个 LNS 数据的位宽
 *   EXP_WIDTH   - 指数部分位宽
 *
 * Input Format:
 *   LNS 数据格式: [符号位(1) | 指数位(EXP_WIDTH)]
 *
 * Pipeline: 1 级
 ******************************************************************************/

module lns_vector_multiplier #(
    parameter VECTOR_SIZE = 16,
    parameter DATA_WIDTH  = 8,
    parameter EXP_WIDTH   = 7
) (
    input  wire                              clk,
    input  wire                              rst_n,
    input  wire                              valid_in,
    
    // LNS 格式向量输入
    input  wire [VECTOR_SIZE*DATA_WIDTH-1:0] vec_a,
    input  wire [VECTOR_SIZE*DATA_WIDTH-1:0] vec_b,
    
    // 输出: 分离的符号和指数
    output reg  [VECTOR_SIZE-1:0]            sign_out,
    output reg  [VECTOR_SIZE*EXP_WIDTH-1:0]  exp_out,
    output reg                               valid_out
);

    //==========================================================================
    // 内部信号
    //==========================================================================
    wire [VECTOR_SIZE-1:0]           sign_a;
    wire [VECTOR_SIZE-1:0]           sign_b;
    wire [VECTOR_SIZE*EXP_WIDTH-1:0] exp_a;
    wire [VECTOR_SIZE*EXP_WIDTH-1:0] exp_b;
    
    reg  [VECTOR_SIZE-1:0]           sign_mult;
    reg  [VECTOR_SIZE*EXP_WIDTH-1:0] exp_sum;
    
    //==========================================================================
    // 解析输入 LNS 数据
    //==========================================================================
    genvar i;
    generate
        for (i = 0; i < VECTOR_SIZE; i = i + 1) begin : parse_inputs
            // 提取符号位 (最高位)
            assign sign_a[i] = vec_a[i*DATA_WIDTH + DATA_WIDTH - 1];
            assign sign_b[i] = vec_b[i*DATA_WIDTH + DATA_WIDTH - 1];
            
            // 提取指数位 (低 EXP_WIDTH 位)
            assign exp_a[i*EXP_WIDTH +: EXP_WIDTH] = 
                   vec_a[i*DATA_WIDTH +: EXP_WIDTH];
            assign exp_b[i*EXP_WIDTH +: EXP_WIDTH] = 
                   vec_b[i*DATA_WIDTH +: EXP_WIDTH];
        end
    endgenerate
    
    //==========================================================================
    // 组合逻辑: LNS 乘法
    //==========================================================================
    integer j;
    always @(*) begin
        for (j = 0; j < VECTOR_SIZE; j = j + 1) begin
            // 符号: XOR 运算
            sign_mult[j] = sign_a[j] ^ sign_b[j];
            
            // 指数: 加法运算
            exp_sum[j*EXP_WIDTH +: EXP_WIDTH] = 
                exp_a[j*EXP_WIDTH +: EXP_WIDTH] + 
                exp_b[j*EXP_WIDTH +: EXP_WIDTH];
        end
    end
    
    //==========================================================================
    // 流水线寄存器
    //==========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sign_out  <= {VECTOR_SIZE{1'b0}};
            exp_out   <= {(VECTOR_SIZE*EXP_WIDTH){1'b0}};
            valid_out <= 1'b0;
        end else begin
            sign_out  <= sign_mult;
            exp_out   <= exp_sum;
            valid_out <= valid_in;
        end
    end

endmodule

