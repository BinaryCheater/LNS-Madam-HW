# Testcase 目录说明

本目录包含 LNS-Madam Vector MAC Unit 的所有测试相关文件。

## 目录结构

```
testcase/
├── README.md              # 本说明文件
├── testbenches/           # 测试平台文件
│   ├── lns_madam_mac_tb.v              # 基础测试平台
│   ├── lns_madam_mac_tb_verified.v     # 带验证的测试平台（第一版）
│   └── lns_madam_mac_tb_correct.v      # 正确算法验证测试平台（推荐）
├── scripts/               # 测试脚本
│   ├── run_iverilog.sh                 # Icarus Verilog 仿真脚本
│   ├── run_modelsim.do                 # ModelSim 仿真脚本
│   ├── run_sim.tcl                     # TCL 仿真脚本
│   ├── test_all_datawidths.sh          # 多配置测试（基础版）
│   ├── test_all_verified.sh            # 多配置测试（验证版1）
│   └── test_all_correct.sh             # 多配置测试（正确算法，推荐）
├── docs/                  # 文档
│   ├── ALGORITHM_ANALYSIS.md           # 算法详细分析（英文）
│   ├── TEST_ANALYSIS_REPORT.md         # 测试分析报告（英文）
│   └── 测试分析总结.md                  # 测试分析总结（中文）
└── output/                # 测试输出（临时文件，不纳入版本控制）
    └── *.vcd, *.log 等
```

## 快速开始

### 使用 Icarus Verilog 运行测试

```bash
# 单个配置测试
cd scripts
./run_iverilog.sh

# 多配置测试（推荐）
./test_all_correct.sh
```

### 使用 ModelSim 运行测试

```bash
cd scripts
vsim -do run_modelsim.do
```

## 测试平台说明

### 1. lns_madam_mac_tb.v (基础版)
- **用途**: 基础功能测试
- **特点**: 
  - 支持编译时参数覆盖
  - 包含基本测试用例
- **适用场景**: 快速功能验证

### 2. lns_madam_mac_tb_verified.v (验证版1)
- **用途**: 第一次验证尝试
- **特点**: 使用参考模型进行验证
- **注意**: 参考模型使用了精确 LNS 公式（不正确）
- **状态**: 已被更正确的版本替代

### 3. lns_madam_mac_tb_correct.v (推荐) ⭐
- **用途**: 使用正确算法的验证测试
- **特点**:
  - 正确的 LNS-Madam 参考模型
  - 详细的测试覆盖
  - 自动化验证
- **适用场景**: 完整的正确性验证

## 测试脚本说明

### run_iverilog.sh
- 基础 Icarus Verilog 仿真脚本
- 使用默认参数配置
- 生成波形文件到 output/ 目录

### test_all_correct.sh (推荐) ⭐
- 测试多个 DATA_WIDTH 配置 (4, 8, 16, 32)
- 使用正确的 LNS-Madam 算法验证
- 自动报告测试结果

## 文档说明

### ALGORITHM_ANALYSIS.md
- LNS-Madam 算法详细解析
- 与精确 LNS 的区别
- 计算示例

### TEST_ANALYSIS_REPORT.md
- 完整的测试分析报告（英文）
- 问题发现和解决方案
- 验证方法说明

### 测试分析总结.md
- 中文版测试总结
- 关键问题说明
- 快速参考

## 运行测试

### 方法 1: 使用推荐的完整测试
```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase/scripts
chmod +x test_all_correct.sh
./test_all_correct.sh
```

### 方法 2: 使用基础测试
```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase/scripts
chmod +x run_iverilog.sh
./run_iverilog.sh
```

### 方法 3: 手动编译和运行
```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase

# 编译
iverilog -g2012 \
    -DVECTOR_SIZE=16 \
    -DDATA_WIDTH=8 \
    -DEXP_WIDTH=7 \
    -DBASE_FACTOR=4 \
    -DACCUM_WIDTH=32 \
    -o output/test \
    ../src/lns_vector_multiplier.v \
    ../src/quotient_remainder_processor.v \
    ../src/reduction_tree_bank.v \
    ../src/constant_dotproduct.v \
    ../src/partial_sum_accumulator.v \
    ../src/lns_madam_vector_mac.v \
    testbenches/lns_madam_mac_tb_correct.v

# 运行
vvp output/test
```

## 输出文件

所有测试输出文件（波形、日志等）应该放在 `output/` 目录中，该目录不纳入版本控制。

### 波形文件查看

如果安装了 GTKWave：
```bash
gtkwave output/*.vcd
```

## 清理输出文件

```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase
rm -f output/*
```

## 注意事项

1. **设计问题**: 当前 `reduction_tree_bank.v` 实现不完整，需要修复才能通过所有测试
2. **算法理解**: LNS-Madam 是近似算法，不是精确的 LNS 运算
3. **参数配置**: 不同的 DATA_WIDTH 需要匹配的 EXP_WIDTH 和 BASE_FACTOR

## 更多信息

详细信息请参考：
- `docs/测试分析总结.md` - 中文详细说明
- `docs/TEST_ANALYSIS_REPORT.md` - 英文完整报告
- `docs/ALGORITHM_ANALYSIS.md` - 算法分析

---

**最后更新**: 2025-10-15

