/*******************************************************************************
 * Module: partial_sum_accumulator
 * 
 * Description:
 *   部分和累加器 - 将多次 MAC 运算的结果累加
 *   支持累加模式和清零模式
 *   
 *   工作模式:
 *   - accumulate = 1: 将新数据累加到累加器
 *   - accumulate = 0: 清零累加器，加载新数据
 *
 * Parameters:
 *   ACCUM_WIDTH - 累加器位宽
 *
 * Pipeline: 1 级
 ******************************************************************************/

module partial_sum_accumulator #(
    parameter ACCUM_WIDTH = 32
) (
    input  wire                       clk,
    input  wire                       rst_n,
    input  wire                       valid_in,
    input  wire                       accumulate,    // 1: 累加; 0: 清零
    
    input  wire signed [ACCUM_WIDTH-1:0]  data_in,
    
    output reg  signed [ACCUM_WIDTH-1:0]  result,
    output reg                        overflow
);

    //==========================================================================
    // 内部信号
    //==========================================================================
    reg signed [ACCUM_WIDTH:0]   sum_extended;  // 扩展1位用于溢出检测
    reg signed [ACCUM_WIDTH-1:0] accumulator;
    
    //==========================================================================
    // 累加逻辑
    //==========================================================================
    always @(*) begin
        if (accumulate && valid_in) begin
            // 累加模式: 累加器 + 新数据
            sum_extended = {accumulator[ACCUM_WIDTH-1], accumulator} + 
                          {data_in[ACCUM_WIDTH-1], data_in};
        end else if (valid_in) begin
            // 清零模式: 加载新数据
            sum_extended = {data_in[ACCUM_WIDTH-1], data_in};
        end else begin
            // 保持
            sum_extended = {accumulator[ACCUM_WIDTH-1], accumulator};
        end
    end
    
    //==========================================================================
    // 累加器寄存器
    //==========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            accumulator <= {ACCUM_WIDTH{1'b0}};
            result      <= {ACCUM_WIDTH{1'b0}};
            overflow    <= 1'b0;
        end else if (valid_in) begin
            // 只在valid_in时更新accumulator和result
            accumulator <= sum_extended[ACCUM_WIDTH-1:0];
            result      <= sum_extended[ACCUM_WIDTH-1:0];
            
            // 溢出检测: 符号扩展位不等于符号位
            overflow    <= (sum_extended[ACCUM_WIDTH] != sum_extended[ACCUM_WIDTH-1]);
        end
        // else保持当前值
    end

endmodule

