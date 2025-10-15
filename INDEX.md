# 📑 LNS-Madam Vector MAC Unit - 项目索引

欢迎来到 LNS-Madam Vector MAC Unit 项目！本文档提供快速导航。

---

## 🎯 快速入口

### 如果你是...

**🆕 新用户 - 想快速了解和使用**
→ 阅读 [`QUICKSTART.md`](QUICKSTART.md) (5分钟快速开始)

**📖 研究者 - 想深入理解设计**
→ 阅读 [`doc/design_overview.md`](doc/design_overview.md)

**💻 开发者 - 想集成到项目**
→ 阅读 [`README.md`](README.md) + [`doc/module_hierarchy.md`](doc/module_hierarchy.md)

**🔍 审查者 - 想评估代码质量**
→ 查看 [`PROJECT_SUMMARY.md`](PROJECT_SUMMARY.md)

---

## 📂 项目结构

```
LNS-madam-hw/
│
├── 📄 文档入口
│   ├── README.md              ⭐ 项目总览 (从这里开始)
│   ├── QUICKSTART.md          🚀 快速入门指南
│   ├── PROJECT_SUMMARY.md     📊 项目完成总结
│   ├── CHANGELOG.md           📝 变更日志
│   ├── FILELIST.txt           📋 文件清单
│   └── INDEX.md               📑 本文件 - 导航索引
│
├── 📁 src/ - RTL 源代码
│   ├── lns_madam_vector_mac.v           ⭐ [顶层] MAC 单元
│   ├── lns_vector_multiplier.v          🔸 [Stage 1] LNS 乘法器
│   ├── quotient_remainder_processor.v   🔸 [Stage 2] 商余数处理
│   ├── reduction_tree_bank.v            🔸 [Stage 3] 约简树组
│   ├── constant_dotproduct.v            🔸 [Stage 4] 常数点积
│   ├── partial_sum_accumulator.v        🔸 [Stage 5] 累加器
│   └── lns_madam_params.vh              ⚙️  参数配置
│
├── 📁 testcase/ - 测试与仿真
│   ├── lns_madam_mac_tb.v     🧪 测试bench
│   ├── run_iverilog.sh        🔧 Icarus Verilog 脚本
│   ├── run_modelsim.do        🔧 ModelSim 脚本
│   └── run_sim.tcl            🔧 Vivado 脚本
│
└── 📁 doc/ - 详细文档
    ├── design_overview.md      📖 设计总览与技术细节
    ├── module_hierarchy.md     📖 模块层次结构文档
    ├── PixPin_..._18-19-59.png 🖼️  架构图 Fig.5
    ├── PixPin_..._18-20-35.png 🖼️  架构图 Fig.6
    └── Zhao 等 - 2022 - ...pdf 📄 原始论文
```

---

## 📚 文档导航

### 入门文档
| 文档 | 用途 | 阅读时间 |
|------|------|----------|
| [`README.md`](README.md) | 项目概述、架构说明 | 10 分钟 |
| [`QUICKSTART.md`](QUICKSTART.md) | 5分钟快速开始 | 5 分钟 |
| [`INDEX.md`](INDEX.md) | 本文件 - 导航索引 | 2 分钟 |

### 设计文档
| 文档 | 内容 | 适合人群 |
|------|------|----------|
| [`doc/design_overview.md`](doc/design_overview.md) | 设计思想、技术细节 | 研究者、架构师 |
| [`doc/module_hierarchy.md`](doc/module_hierarchy.md) | 模块接口、时序图 | 开发者、验证工程师 |

### 项目管理文档
| 文档 | 内容 | 用途 |
|------|------|------|
| [`PROJECT_SUMMARY.md`](PROJECT_SUMMARY.md) | 完成总结、交付清单 | 评审、归档 |
| [`CHANGELOG.md`](CHANGELOG.md) | 版本变更记录 | 版本管理 |
| [`FILELIST.txt`](FILELIST.txt) | 编译文件列表 | 构建系统 |

---

## 🔧 源代码导航

### 按功能分类

#### 顶层模块
```
src/lns_madam_vector_mac.v
  ↳ 集成所有子模块
  ↳ 流水线控制逻辑
  ↳ 接口定义
```

#### 流水线 Stage 1-5
```
Stage 1: src/lns_vector_multiplier.v
  ↳ LNS 乘法 (指数加法 + 符号异或)

Stage 2: src/quotient_remainder_processor.v
  ↳ 商余数计算
  ↳ 独热编码

Stage 3: src/reduction_tree_bank.v
  ↳ B 个并行约简树
  ↳ 包含 adder_tree 辅助模块

Stage 4: src/constant_dotproduct.v
  ↳ 移位选择
  ↳ 点积累加

Stage 5: src/partial_sum_accumulator.v
  ↳ 部分和累加
  ↳ 溢出检测
```

#### 配置文件
```
src/lns_madam_params.vh
  ↳ 参数定义
  ↳ 3 种预定义配置
  ↳ 仿真宏
```

### 按依赖关系

```
lns_madam_params.vh (可选包含)
     ↓
[所有模块都可独立编译]
     ↓
lns_madam_vector_mac.v (顶层集成)
```

---

## 🧪 测试文件导航

### Testbench
```
testcase/lns_madam_mac_tb.v
  ↳ Test Case 1: 基本 MAC 测试
  ↳ Test Case 2: 累加功能测试
  ↳ Test Case 3: 流水线连续数据
  ↳ Test Case 4: 符号运算测试
```

### 仿真脚本
```
testcase/run_iverilog.sh     → Icarus Verilog (开源)
testcase/run_modelsim.do     → ModelSim/QuestaSim (商业)
testcase/run_sim.tcl         → Vivado (FPGA)
```

---

## 📖 阅读路线推荐

### 🎓 学习路线 (新手)
1. 阅读 [`QUICKSTART.md`](QUICKSTART.md) → 了解如何使用
2. 运行仿真 → 验证功能
3. 阅读 [`README.md`](README.md) → 理解整体架构
4. 阅读 [`doc/design_overview.md`](doc/design_overview.md) → 深入技术细节
5. 查看源代码 → 学习实现

### 💼 集成路线 (开发者)
1. 阅读 [`README.md`](README.md) → 快速了解
2. 查看 [`doc/module_hierarchy.md`](doc/module_hierarchy.md) → 接口定义
3. 参考 [`QUICKSTART.md`](QUICKSTART.md) 的使用示例 → 实例化
4. 运行仿真验证 → 确保正确性
5. 根据需求调整参数 → 优化配置

### 🔬 研究路线 (研究者)
1. 阅读原始论文 (`doc/*.pdf`) → 理解算法
2. 阅读 [`doc/design_overview.md`](doc/design_overview.md) → 硬件映射
3. 查看架构图 (`doc/*.png`) → 可视化理解
4. 阅读源代码 → 实现细节
5. 阅读 [`doc/module_hierarchy.md`](doc/module_hierarchy.md) → 资源评估

---

## 🔍 查找特定信息

### 想了解...

**如何配置参数？**
→ [`src/lns_madam_params.vh`](src/lns_madam_params.vh)  
→ [`README.md`](README.md) 参数配置章节

**模块接口定义？**
→ [`doc/module_hierarchy.md`](doc/module_hierarchy.md)  
→ 各模块源文件顶部注释

**性能指标？**
→ [`PROJECT_SUMMARY.md`](PROJECT_SUMMARY.md) 性能章节  
→ [`doc/design_overview.md`](doc/design_overview.md) 性能对比

**如何运行仿真？**
→ [`QUICKSTART.md`](QUICKSTART.md) 步骤 3  
→ [`testcase/`](testcase/) 目录下的脚本

**设计权衡？**
→ [`doc/design_overview.md`](doc/design_overview.md) 设计权衡章节

**资源占用？**
→ [`doc/module_hierarchy.md`](doc/module_hierarchy.md) 资源估算  
→ [`PROJECT_SUMMARY.md`](PROJECT_SUMMARY.md) 资源章节

---

## 📊 代码统计

| 类别 | 文件数 | 代码行数 |
|------|--------|----------|
| RTL 模块 | 7 | ~1,000 |
| Testbench | 1 | ~200 |
| 文档 | 8 | ~2,000 |
| 脚本 | 3 | ~100 |
| **总计** | **19** | **~3,300** |

**代码质量**: ✅ 无 Lint 错误

---

## 🎯 核心文件速查

### 必读文件 (⭐)
1. [`README.md`](README.md) - 项目总览
2. [`QUICKSTART.md`](QUICKSTART.md) - 快速开始
3. [`src/lns_madam_vector_mac.v`](src/lns_madam_vector_mac.v) - 顶层模块

### 重要文件 (⭐⭐)
4. [`doc/design_overview.md`](doc/design_overview.md) - 设计文档
5. [`doc/module_hierarchy.md`](doc/module_hierarchy.md) - 模块文档
6. [`testcase/lns_madam_mac_tb.v`](testcase/lns_madam_mac_tb.v) - 测试

### 参考文件 (⭐⭐⭐)
7. [`PROJECT_SUMMARY.md`](PROJECT_SUMMARY.md) - 完成总结
8. [`src/lns_madam_params.vh`](src/lns_madam_params.vh) - 参数配置
9. 原始论文 PDF - 算法理论

---

## 🚀 快速命令

```bash
# 查看项目结构
ls -R

# 统计代码行数
wc -l src/*.v src/*.vh testcase/*.v

# 运行仿真 (Icarus Verilog)
cd testcase && ./run_iverilog.sh

# 查看所有文档
ls *.md doc/*.md

# 搜索特定内容
grep -r "VECTOR_SIZE" src/
```

---

## 📞 支持与帮助

### 遇到问题？

1. **查找答案**:
   - 搜索文档: `grep -r "关键词" *.md doc/*.md`
   - 查看代码注释
   - 阅读相关章节

2. **调试方法**:
   - 运行 testbench
   - 查看波形
   - 检查参数配置

3. **深入学习**:
   - 阅读原始论文
   - 研究源代码
   - 修改测试用例

---

## 🎉 开始使用

准备好了吗？从这里开始：

1. 🚀 [`QUICKSTART.md`](QUICKSTART.md) - 5分钟快速体验
2. 📖 [`README.md`](README.md) - 全面了解项目
3. 💻 运行 `cd testcase && ./run_iverilog.sh` - 立即仿真

---

**祝你使用愉快！** 🎊

*索引最后更新: 2025-10-15*

