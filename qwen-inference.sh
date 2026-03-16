#!/bin/bash
#
# Qwen3-0.6B vLLM Ascend 推理服务启动脚本
#

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}




# ============================================
# 配置
# ============================================

# 模型路径
MODEL_PATH="${MODEL_PATH:-/root/models/Qwen3-0.6B/Qwen/Qwen3-0___6B}"

# 服务配置
HOST="${HOST:-0.0.0.0}"
PORT="${PORT:-8000}"

# vLLM 配置
TENSOR_PARALLEL_SIZE="${TENSOR_PARALLEL_SIZE:-1}"
DTYPE="${DTYPE:-bfloat16}"
MAX_MODEL_LEN="${MAX_MODEL_LEN:-2048}"
BLOCK_SIZE="${BLOCK_SIZE:-128}"
GPU_MEMORY_UTILIZATION="${GPU_MEMORY_UTILIZATION:-0.6}"

# ============================================
# 检查环境
# ============================================

echo ""
echo "========================================"
echo "  Qwen3-0.6B vLLM Ascend 推理服务"
echo "========================================"
echo ""

# 检查模型
log_info "检查模型..."
if [ ! -d "$MODEL_PATH" ]; then
    log_error "模型目录不存在: $MODEL_PATH"
    echo ""
    echo "请先下载模型:"
    echo "  bash /root/cann-vllm-installation/download-qwen.sh"
    exit 1
fi

log_info "模型路径: $MODEL_PATH"

# 检查必要文件
if [ ! -f "$MODEL_PATH/config.json" ]; then
    # 可能是软链接，尝试找到真实路径
    REAL_PATH=$(readlink -f "$MODEL_PATH")
    if [ -n "$REAL_PATH" ] && [ -f "$REAL_PATH/config.json" ]; then
        MODEL_PATH="$REAL_PATH"
        log_info "使用真实模型路径: $MODEL_PATH"
    else
        log_error "找不到 config.json，模型可能不完整"
        exit 1
    fi
fi

# 检查环境
log_info "检查 conda 环境..."
if [ "$CONDA_DEFAULT_ENV" != "cann850" ]; then
    log_warn "当前不在 cann850 环境"
    log_warn "请先运行: conda activate cann850"
    exit 1
fi

# 加载 CANN 环境变量
if [ -z "$CANN_HOME" ]; then
    log_info "加载 CANN 环境变量..."
    source /root/miniconda3/envs/cann850/Ascend/cann/set_env.sh
fi

# ============================================
# 显示配置
# ============================================

echo ""
echo "========================================"
echo "  服务配置"
echo "========================================"
echo ""
echo "模型配置:"
echo "  模型路径:              $MODEL_PATH"
echo "  数据类型:              $DTYPE"
echo "  最大长度:              $MAX_MODEL_LEN"
echo "  张量并行:              $TENSOR_PARALLEL_SIZE"
echo "  GPU 内存利用率:        $GPU_MEMORY_UTILIZATION"
echo ""
echo "服务配置:"
echo "  主机:                  $HOST"
echo "  端口:                  $PORT"
echo ""
echo "API 端点:"
echo "  健康检查:              http://$HOST:$PORT/health"
echo "  聊天完成:              http://$HOST:$PORT/v1/chat/completions"
echo "  模型列表:              http://$HOST:$PORT/v1/models"
echo ""
echo "========================================"
echo ""

# ============================================
# 启动服务
# ============================================

log_info "启动推理服务..."
echo ""

cd /root/cann-vllm-installation

/root/miniconda3/envs/cann850/bin/python qwen_inference_service.py \
    --model-path "$MODEL_PATH" \
    --tensor-parallel-size "$TENSOR_PARALLEL_SIZE" \
    --dtype "$DTYPE" \
    --max-model-len "$MAX_MODEL_LEN" \
    --block-size "$BLOCK_SIZE" \
    --gpu-memory-utilization "$GPU_MEMORY_UTILIZATION" \
    --host "$HOST" \
    --port "$PORT"

