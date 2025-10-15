# LNS-Madam Vector MAC Unit 快速入门指南

## 1. 项目结构

```
LNS-madam-hw/
├── README.md                      # 项目总览
├── QUICKSTART.md                  # 本文件 - 快速入门
├── doc/                           # 文档目录
│   ├── design_overview.md         # 设计总览
│   ├── module_hierarchy.md        # 模块层次结构
│   ├── PixPin_2025-10-15_18-19-59.png  # 架构图1
│   ├── PixPin_2025-10-15_18-20-35.png  # 架构图2
│   └── Zhao 等 - 2022 - LNS-Madam...pdf # 原始论文
├── src/                           # 源代码
│   ├── lns_madam_vector_mac.v     # ⭐ 顶层模块
│   ├── lns_vector_multiplier.v    # Stage 1: LNS 乘法
│   ├── quotient_remainder_processor.v  # Stage 2: 商余数处理
│   ├── reduction_tree_bank.v      # Stage 3: 约简树
│   ├── constant_dotproduct.v      # Stage 4: 点积
│   ├── partial_sum_accumulator.v  # Stage 5: 累加
│   └── lns_madam_params.vh        # 参数配置头文件
└── testcase/                      # 测试用例
    ├── lns_madam_mac_tb.v         # 测试bench
    ├── run_iverilog.sh            # Icarus Verilog 脚本
    ├── run_modelsim.do            # ModelSim 脚本
    └── run_sim.tcl                # Vivado 仿真脚本
```

## 2. 5 分钟快速开始

### 步骤 1: 查看源代码

最重要的文件是顶层模块：
```bash
cd LNS-madam-hw
cat src/lns_madam_vector_mac.v
```

### 步骤 2: 理解参数配置

打开参数配置文件：
```bash
cat src/lns_madam_params.vh
```

关键参数:
- `VECTOR_SIZE`: 向量长度 (默认 16)
- `DATA_WIDTH`: LNS 位宽 (默认 8-bit)
- `BASE_FACTOR`: 基数因子 (默认 4)

### 步骤 3: 运行仿真

#### 使用 Icarus Verilog (推荐 - 免费开源)
```bash
cd testcase
./run_iverilog.sh
```

#### 使用 ModelSim/QuestaSim
```bash
cd testcase
vsim -do run_modelsim.do
```

#### 使用 Vivado
```bash
cd testcase
vivado -mode batch -source run_sim.tcl
```

### 步骤 4: 查看结果

仿真会输出类似内容：
```
========================================
LNS-Madam Vector MAC Unit Testbench
========================================
Configuration:
  VECTOR_SIZE  = 16
  DATA_WIDTH   = 8
  BASE_FACTOR  = 4
  ACCUM_WIDTH  = 32
========================================

[Test Case 1: Basic MAC Operation]
  Result = 256 (0x00000100)
  Overflow = 0

[Test Case 2: Accumulation Test]
  First MAC Result = 128
  Accumulated Result = 256
  Overflow = 0
...
```

## 3. 在你的设计中使用

### 3.1 实例化模块

```verilog
// 在你的设计中
module my_design (
    input  clk,
    input  rst_n,
    // ... 其他端口
);

// 实例化 LNS-Madam MAC
lns_madam_vector_mac #(
    .VECTOR_SIZE  (16),     // 16 个元素
    .DATA_WIDTH   (8),      // 8-bit LNS
    .EXP_WIDTH    (7),      // 7-bit 指数
    .BASE_FACTOR  (4),      // B=4
    .ACCUM_WIDTH  (32)      // 32-bit 累加器
) mac_unit (
    .clk          (clk),
    .rst_n        (rst_n),
    .valid_in     (mac_valid),
    .vec_a        (weights),      // 权重向量
    .vec_b        (activations),  // 激活向量
    .accumulate   (accum_en),
    .result       (mac_result),
    .valid_out    (result_valid),
    .overflow     (overflow)
);

endmodule
```

### 3.2 准备输入数据

LNS 数据格式 (8-bit 示例):
```verilog
// 表示正数 2^5 = 32
wire [7:0] lns_positive = 8'b0_0000101;  // sign=0, exp=5

// 表示负数 -(2^5) = -32
wire [7:0] lns_negative = 8'b1_0000101;  // sign=1, exp=5

// 表示零或很小的数
wire [7:0] lns_zero = 8'b0_0000000;

// 向量 (16 个元素)
wire [127:0] vector_a = {
    8'h05, 8'h03, 8'h06, 8'h04,  // 元素 0-3
    8'h02, 8'h07, 8'h01, 8'h05,  // 元素 4-7
    8'h04, 8'h03, 8'h05, 8'h02,  // 元素 8-11
    8'h06, 8'h04, 8'h03, 8'h05   // 元素 12-15
};
```

### 3.3 控制累加

```verilog
// 示例: 执行 3 次 MAC 运算并累加

// 第 1 次: 清零累加器
assign mac_valid = 1'b1;
assign accum_en  = 1'b0;  // 清零模式
// ... 提供 vec_a, vec_b
// 等待 6 个周期后 valid_out=1

// 第 2 次: 累加
assign accum_en  = 1'b1;  // 累加模式
// ... 提供新的 vec_a, vec_b

// 第 3 次: 继续累加
assign accum_en  = 1'b1;
// ... 提供新的 vec_a, vec_b
```

## 4. 常见配置场景

### 场景 1: 小型边缘设备 (低功耗)
```verilog
lns_madam_vector_mac #(
    .VECTOR_SIZE  (8),      // 小向量
    .DATA_WIDTH   (8),      // 8-bit 低精度
    .EXP_WIDTH    (7),
    .BASE_FACTOR  (2),      // 小 B 值
    .ACCUM_WIDTH  (24)      // 较小累加器
) mac_edge (...);
```

### 场景 2: 中等性能平衡
```verilog
lns_madam_vector_mac #(
    .VECTOR_SIZE  (16),     // 默认配置
    .DATA_WIDTH   (8),
    .EXP_WIDTH    (7),
    .BASE_FACTOR  (4),
    .ACCUM_WIDTH  (32)
) mac_balanced (...);
```

### 场景 3: 高性能服务器 (高吞吐)
```verilog
lns_madam_vector_mac #(
    .VECTOR_SIZE  (64),     // 大向量
    .DATA_WIDTH   (16),     // 高精度
    .EXP_WIDTH    (15),
    .BASE_FACTOR  (8),      // 大 B 值
    .ACCUM_WIDTH  (48)      // 大累加器
) mac_server (...);
```

## 5. 调试技巧

### 5.1 使能波形查看

在仿真中已自动生成 VCD 文件:
```bash
gtkwave testcase/lns_madam_mac_tb.vcd
```

### 5.2 检查内部信号

在 testbench 中添加:
```verilog
initial begin
    $monitor("Time=%0t valid_out=%b result=%d overflow=%b",
             $time, valid_out, $signed(result), overflow);
end
```

### 5.3 常见问题排查

**问题 1: 输出为零**
- 检查 `valid_in` 是否正确
- 确认输入向量不全为零
- 验证复位信号 `rst_n`

**问题 2: 结果不对**
- 确认 LNS 数据格式正确
- 检查 `accumulate` 信号时序
- 等待足够的流水线延迟 (6 周期)

**问题 3: 溢出警告**
- 增加 `ACCUM_WIDTH`
- 减小输入数值范围
- 检查累加次数

## 6. 性能评估

### 6.1 综合 (FPGA)

Vivado 示例:
```tcl
# 添加所有源文件
read_verilog src/*.v

# 综合
synth_design -top lns_madam_vector_mac -part xc7z020clg400-1

# 查看资源报告
report_utilization
report_timing_summary
```

### 6.2 时序分析

```tcl
# 设置时钟约束 (100 MHz)
create_clock -period 10.0 [get_ports clk]

# 运行时序分析
report_timing -max_paths 10
```

### 6.3 功耗估算

```tcl
# 动态功耗分析
report_power
```

## 7. 下一步

- 📖 阅读 `doc/design_overview.md` 了解设计细节
- 📖 查看 `doc/module_hierarchy.md` 了解模块结构  
- 📄 研读原始论文理解算法原理
- 🔧 修改参数尝试不同配置
- 🧪 编写自定义测试用例
- ⚡ 综合到目标 FPGA/ASIC

## 8. 获取帮助

如有问题:
1. 检查 `README.md`
2. 查看文档目录
3. 阅读源代码注释
4. 参考论文原文

## 9. 许可和引用

本实现基于论文:
```
Zhao, Y., et al. (2022). 
"LNS-Madam: Low-Precision Training in Logarithmic Number System 
Using Multiplicative Weight Update." 
IEEE Transactions on Computers.
```

---

**祝你使用愉快！** 🚀

