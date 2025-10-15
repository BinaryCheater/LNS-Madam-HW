#!/bin/bash
################################################################################
# 多 DATA_WIDTH 配置测试脚本 - 保存详细日志
# 测试 DATA_WIDTH = 4, 8, 16, 32
# 禁用波形输出，保存详细的测试输入输出
################################################################################

SRC_DIR="../../src"
TB_DIR="../testbenches"
LOG_DIR="../output/test_logs"

# 创建日志目录
mkdir -p ${LOG_DIR}

# 当前时间戳
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
SUMMARY_LOG="${LOG_DIR}/test_summary_${TIMESTAMP}.log"

echo "========================================================================" | tee ${SUMMARY_LOG}
echo "LNS-Madam MAC Unit - 详细测试日志" | tee -a ${SUMMARY_LOG}
echo "测试时间: $(date)" | tee -a ${SUMMARY_LOG}
echo "========================================================================" | tee -a ${SUMMARY_LOG}
echo "" | tee -a ${SUMMARY_LOG}

# 配置数组：DATA_WIDTH, EXP_WIDTH, BASE_FACTOR, ACCUM_WIDTH
declare -a configs=(
    "4:3:2:16"
    "8:7:4:32"
    "16:15:8:48"
    "32:31:16:64"
)

VECTOR_SIZE=16
PASS_COUNT=0
FAIL_COUNT=0

# 测试每个配置
for config in "${configs[@]}"; do
    IFS=':' read -r DW EW BF AW <<< "$config"
    
    CONFIG_NAME="DW${DW}_EW${EW}_B${BF}_AW${AW}"
    CONFIG_LOG="${LOG_DIR}/config_${CONFIG_NAME}_${TIMESTAMP}.log"
    
    echo "========================================================================"
    echo "配置: DATA_WIDTH=$DW, EXP_WIDTH=$EW, BASE_FACTOR=$BF, ACCUM_WIDTH=$AW"
    echo "========================================================================"
    echo "" | tee -a ${SUMMARY_LOG}
    echo "配置: ${CONFIG_NAME}" | tee -a ${SUMMARY_LOG}
    echo "  DATA_WIDTH  = $DW" | tee -a ${SUMMARY_LOG}
    echo "  EXP_WIDTH   = $EW" | tee -a ${SUMMARY_LOG}
    echo "  BASE_FACTOR = $BF" | tee -a ${SUMMARY_LOG}
    echo "  ACCUM_WIDTH = $AW" | tee -a ${SUMMARY_LOG}
    
    OUTPUT="../output/lns_mac_log_dw${DW}"
    
    # 编译
    echo "正在编译..." | tee -a ${CONFIG_LOG}
    iverilog -g2012 \
        -DVECTOR_SIZE=${VECTOR_SIZE} \
        -DDATA_WIDTH=${DW} \
        -DEXP_WIDTH=${EW} \
        -DBASE_FACTOR=${BF} \
        -DACCUM_WIDTH=${AW} \
        -o ${OUTPUT} \
        ${SRC_DIR}/lns_vector_multiplier.v \
        ${SRC_DIR}/quotient_remainder_processor.v \
        ${SRC_DIR}/reduction_tree_bank.v \
        ${SRC_DIR}/constant_dotproduct.v \
        ${SRC_DIR}/partial_sum_accumulator.v \
        ${SRC_DIR}/lns_madam_vector_mac.v \
        ${TB_DIR}/lns_madam_mac_tb_correct.v 2>&1 | tee -a ${CONFIG_LOG}
    
    if [ $? -ne 0 ]; then
        echo "❌ 编译失败！" | tee -a ${SUMMARY_LOG}
        echo "详细日志: ${CONFIG_LOG}" | tee -a ${SUMMARY_LOG}
        FAIL_COUNT=$((FAIL_COUNT + 1))
        echo ""
        continue
    fi
    
    echo "✓ 编译成功！" | tee -a ${CONFIG_LOG}
    echo ""
    
    # 运行仿真，保存所有输出
    echo "正在运行仿真..." | tee -a ${CONFIG_LOG}
    echo "========================================================================"
    vvp ${OUTPUT} 2>&1 | tee -a ${CONFIG_LOG}
    SIM_RESULT=$?
    
    echo "========================================================================"
    
    # 从日志中提取测试总结
    TOTAL_TESTS=$(grep "Total Tests:" ${CONFIG_LOG} | tail -1 | awk '{print $3}')
    PASSED_TESTS=$(grep "Passed:" ${CONFIG_LOG} | tail -1 | awk '{print $2}')
    FAILED_TESTS=$(grep "Failed:" ${CONFIG_LOG} | tail -1 | awk '{print $2}')
    
    echo "  总测试数: ${TOTAL_TESTS}" | tee -a ${SUMMARY_LOG}
    echo "  通过数:   ${PASSED_TESTS}" | tee -a ${SUMMARY_LOG}
    echo "  失败数:   ${FAILED_TESTS}" | tee -a ${SUMMARY_LOG}
    echo "  详细日志: ${CONFIG_LOG}" | tee -a ${SUMMARY_LOG}
    
    # 检查是否所有测试通过
    if grep -q "ALL TESTS PASSED" ${CONFIG_LOG}; then
        echo "  结果: ✓✓✓ 所有测试通过！" | tee -a ${SUMMARY_LOG}
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        echo "  结果: ❌ 存在测试失败" | tee -a ${SUMMARY_LOG}
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
    
    echo "" | tee -a ${SUMMARY_LOG}
    
    # 清理临时编译文件
    rm -f ${OUTPUT}
done

echo "" | tee -a ${SUMMARY_LOG}
echo "========================================================================" | tee -a ${SUMMARY_LOG}
echo "最终测试总结" | tee -a ${SUMMARY_LOG}
echo "========================================================================" | tee -a ${SUMMARY_LOG}
echo "通过的配置: $PASS_COUNT / 4" | tee -a ${SUMMARY_LOG}
echo "失败的配置: $FAIL_COUNT / 4" | tee -a ${SUMMARY_LOG}
echo "" | tee -a ${SUMMARY_LOG}
echo "所有日志文件保存在: ${LOG_DIR}" | tee -a ${SUMMARY_LOG}
echo "总结日志: ${SUMMARY_LOG}" | tee -a ${SUMMARY_LOG}

if [ $FAIL_COUNT -eq 0 ]; then
    echo "" | tee -a ${SUMMARY_LOG}
    echo "🎉🎉🎉 所有配置测试全部通过！🎉🎉🎉" | tee -a ${SUMMARY_LOG}
    echo "" | tee -a ${SUMMARY_LOG}
else
    echo "" | tee -a ${SUMMARY_LOG}
    echo "⚠️  部分配置测试失败，请查看详细日志" | tee -a ${SUMMARY_LOG}
    echo "" | tee -a ${SUMMARY_LOG}
fi

echo "========================================================================" | tee -a ${SUMMARY_LOG}
echo ""
echo "查看总结: cat ${SUMMARY_LOG}"
echo "查看详细日志: ls -lh ${LOG_DIR}/"

