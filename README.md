# LNS-Madam Vector MAC Unit 硬件实现

基于论文 "LNS-Madam: Low-Precision Training in Logarithmic Number System Using Multiplicative Weight Update" 的硬件实现。

## 概述

本项目实现了 LNS-Madam Vector MAC Unit，这是一个用于深度学习训练的低精度硬件加速器。该设计使用对数数系统(LNS)表示来执行向量乘累加运算。

## 架构

根据论文 Fig. 6，LNS-Madam Vector MAC Unit 包含以下流水线阶段：

```
输入 (LNS格式) → [Stage 1] → [Stage 2] → [Stage 3] → [Stage 4] → [Stage 5] → 输出 (整数格式)
                   LNS乘法    商移位      加法树      常数点积    部分和累加
                            余数编码      约简
```

### 流水线阶段详解

1. **Stage 1: LNS 向量乘法**
   - 模块: `lns_vector_multiplier.v`
   - 功能: 在对数域执行乘法 (指数相加，符号异或)
   - 延迟: 1 周期

2. **Stage 2: 商移位与余数独热编码**
   - 模块: `quotient_remainder_processor.v`
   - 功能: 计算 q = exp/B 和 r = exp mod B，余数独热编码
   - 延迟: 1 周期

3. **Stage 3: 移位商约简树**
   - 模块: `reduction_tree_bank.v`
   - 功能: 使用 B 个并行加法树约简移位后的商
   - 延迟: 1 周期

4. **Stage 4: 常数点积**
   - 模块: `constant_dotproduct.v`
   - 功能: 根据余数独热码选择移位商并累加
   - 延迟: 2 周期

5. **Stage 5: 部分和累加**
   - 模块: `partial_sum_accumulator.v`
   - 功能: 累加多次 MAC 运算结果
   - 延迟: 1 周期

**总延迟**: 6 周期

## 文件结构

```
LNS-madam-hw/
├── doc/                                    # 论文和参考资料
│   ├── PixPin_2025-10-15_18-19-59.png     # 架构图1
│   ├── PixPin_2025-10-15_18-20-35.png     # 架构图2
│   └── Zhao 等 - 2022 - LNS-Madam...pdf   # 论文
├── src/                                    # Verilog 源代码
│   ├── lns_madam_vector_mac.v             # 顶层模块
│   ├── lns_vector_multiplier.v            # LNS 乘法器
│   ├── quotient_remainder_processor.v     # 商余数处理器
│   ├── reduction_tree_bank.v              # 约简树组
│   ├── constant_dotproduct.v              # 常数点积
│   ├── partial_sum_accumulator.v          # 累加器
│   └── lns_madam_params.vh                # 参数配置文件
└── testcase/                               # 测试用例
```

## 参数配置

所有模块都支持参数化配置，主要参数包括：

- `VECTOR_SIZE`: 向量长度 (默认: 16)
- `DATA_WIDTH`: LNS 数据位宽 (默认: 8-bit)
- `EXP_WIDTH`: 指数位宽 (默认: 7-bit)
- `BASE_FACTOR`: 基数因子 B (默认: 4，必须是2的幂)
- `ACCUM_WIDTH`: 累加器位宽 (默认: 32-bit)

### 预定义配置

在 `lns_madam_params.vh` 中提供了三种预定义配置：

1. **低精度高吞吐量**: 8-bit LNS, VS=64, B=4
2. **中等精度平衡**: 16-bit LNS, VS=32, B=8
3. **高精度**: 32-bit LNS, VS=16, B=16

使用方法：
```verilog
// 在编译时定义配置
`define CONFIG_LOW_PRECISION_HIGH_THROUGHPUT
`include "lns_madam_params.vh"
```

## 使用示例

### 1. 实例化顶层模块

```verilog
lns_madam_vector_mac #(
    .VECTOR_SIZE  (16),
    .DATA_WIDTH   (8),
    .EXP_WIDTH    (7),
    .BASE_FACTOR  (4),
    .ACCUM_WIDTH  (32)
) u_mac (
    .clk          (clk),
    .rst_n        (rst_n),
    .valid_in     (valid_in),
    .vec_a        (weights),      // 16 x 8-bit LNS 权重
    .vec_b        (activations),  // 16 x 8-bit LNS 激活
    .accumulate   (accum_en),
    .result       (mac_result),
    .valid_out    (result_valid),
    .overflow     (overflow_flag)
);
```

### 2. LNS 数据格式

每个 LNS 数据的格式：
```
[7:7] - 符号位 (1-bit)
[6:0] - 指数 (7-bit)
```

### 3. 累加控制

- `accumulate = 0`: 清零累加器，开始新的累加序列
- `accumulate = 1`: 将新结果累加到累加器

## 仿真与测试

测试bench 示例在 `testcase/` 目录中。

### 运行仿真

```bash
# 使用 Vivado
vivado -mode batch -source run_sim.tcl

# 使用 ModelSim
vsim -do "do run_sim.do"

# 使用 Icarus Verilog
iverilog -o mac_tb testcase/lns_madam_mac_tb.v src/*.v
vvp mac_tb
```

## 性能特性

- **吞吐量**: 每周期处理一个向量对 (在流水线填满后)
- **延迟**: 6 个时钟周期
- **面积**: 取决于 VECTOR_SIZE 和 BASE_FACTOR
  - 主要面积消耗: 约简树和点积单元
  - 典型配置 (VS=16, B=4): 约 10K-20K gates

## 设计特点

✅ **完全参数化**: 所有关键参数可配置  
✅ **结构化设计**: 模块化层次结构清晰  
✅ **流水线架构**: 高吞吐量设计  
✅ **溢出检测**: 累加器包含溢出标志  
✅ **同步复位**: 所有寄存器使用异步低电平复位  

## 参考文献

Zhao, Y., et al. (2022). "LNS-Madam: Low-Precision Training in Logarithmic Number System Using Multiplicative Weight Update." IEEE Transactions on Computers.

## 许可证

本项目仅用于学术研究和学习目的。

## 作者

Auto-generated based on LNS-Madam paper  
Date: 2025-10-15

