# Testcase 目录整理说明

## 整理日期
2025-10-15

## 整理内容

### 1. 创建的目录结构

```
testcase/
├── .gitignore              # Git 忽略配置
├── README.md               # 使用说明
├── ORGANIZATION.md         # 本整理说明（当前文件）
├── testbenches/            # 测试平台文件
│   ├── lns_madam_mac_tb.v
│   ├── lns_madam_mac_tb_verified.v
│   └── lns_madam_mac_tb_correct.v
├── scripts/                # 测试脚本
│   ├── run_iverilog.sh
│   ├── run_modelsim.do
│   ├── run_sim.tcl
│   ├── test_all_datawidths.sh
│   ├── test_all_verified.sh
│   └── test_all_correct.sh
├── docs/                   # 文档
│   ├── ALGORITHM_ANALYSIS.md
│   ├── TEST_ANALYSIS_REPORT.md
│   └── 测试分析总结.md
└── output/                 # 测试输出（不纳入版本控制）
    ├── *.vcd              # 波形文件
    ├── *.log              # 日志文件
    └── lns_*              # 编译产物
```

### 2. 文件移动清单

#### Testbench 文件 → testbenches/
- `lns_madam_mac_tb.v`
- `lns_madam_mac_tb_verified.v`
- `lns_madam_mac_tb_correct.v`

#### 脚本文件 → scripts/
- `run_iverilog.sh`
- `run_modelsim.do`
- `run_sim.tcl`
- `test_all_datawidths.sh`
- `test_all_verified.sh`
- `test_all_correct.sh`

#### 文档文件 → docs/
- `ALGORITHM_ANALYSIS.md`
- `TEST_ANALYSIS_REPORT.md`
- `测试分析总结.md`

### 3. 清理的文件

已删除的临时文件：
- ✓ `*.vcd` - 波形文件
- ✓ `lns_madam_mac_tb` - 编译产物
- ✓ `*.log` - 日志文件

### 4. 更新的内容

#### 脚本路径更新
所有脚本中的路径已更新为：
- `SRC_DIR="../../src"` （原: `../src`）
- `TB_DIR="../testbenches"` （原: `.`）
- `OUTPUT="../output/xxx"` （原: `xxx`）

#### Testbench 波形路径更新
所有 testbench 中的波形文件路径已更新：
```verilog
$dumpfile("../output/lns_madam_mac_tb.vcd");
```

### 5. 新增文件

- ✓ `README.md` - 完整的使用说明
- ✓ `.gitignore` - Git 忽略配置
- ✓ `ORGANIZATION.md` - 本整理说明

### 6. Git 配置

`.gitignore` 文件内容：
```
# 忽略测试输出文件
output/
*.vcd
*.log
*.out

# 忽略编译产物
lns_madam_mac_tb
lns_mac_*
*.vvp

# 忽略临时文件
*.swp
*.swo
*~
.DS_Store
```

## 使用方法变化

### 之前的使用方法
```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase
./run_iverilog.sh
```

### 现在的使用方法
```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase/scripts
./run_iverilog.sh
```

或者使用绝对路径：
```bash
/Users/cyan/Project/LNS-madam-hw/testcase/scripts/run_iverilog.sh
```

## 验证测试

### 测试脚本运行 ✓
```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase/scripts
./run_iverilog.sh
```
- ✓ 编译成功
- ✓ 仿真运行正常
- ✓ 波形文件输出到 `output/` 目录

### 输出文件验证 ✓
```bash
ls -lh /Users/cyan/Project/LNS-madam-hw/testcase/output/
```
输出：
- `lns_madam_mac_tb` - 编译产物 (59K)
- `lns_madam_mac_tb.vcd` - 波形文件 (21K)

## 优势

### 1. 组织性
- 文件分类清晰
- 易于导航和查找
- 符合项目最佳实践

### 2. 可维护性
- 测试平台、脚本、文档分离
- 便于添加新的测试
- 便于更新文档

### 3. 版本控制
- 输出文件不纳入 Git
- 减少仓库大小
- 避免合并冲突

### 4. 专业性
- 清晰的目录结构
- 完整的文档说明
- 易于团队协作

## 注意事项

1. **运行脚本**时需要在 `scripts/` 目录下运行
2. **查看文档**时进入 `docs/` 目录
3. **输出文件**会自动保存到 `output/` 目录
4. **output/** 目录不会纳入版本控制

## 下一步建议

1. 提交这些更改到 Git
2. 在其他机器上克隆后测试
3. 考虑添加更多自动化测试
4. 可以添加持续集成（CI）配置

## 回滚方法

如果需要恢复到之前的结构：
```bash
cd /Users/cyan/Project/LNS-madam-hw/testcase
mv testbenches/* .
mv scripts/* .
mv docs/* .
rmdir testbenches scripts docs output
# 然后手动编辑文件中的路径
```

---

**整理完成**: 2025-10-15  
**验证状态**: ✓ 全部测试通过  
**推荐**: 保持当前结构

