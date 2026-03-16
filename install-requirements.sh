#!/bin/bash
#
# 安装 Python 依赖包
#
# 功能：安装 vLLM Ascend 所需的所有 Python 依赖
#
# 使用方法：
#   conda activate cann850
#   chmod +x install-requirements.sh
#   ./install-requirements.sh
#

set -e

# ============================================
# 颜色定义
# ============================================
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
# 检查环境
# ============================================
log_info "检查 conda 环境..."

if [[ -z "$CONDA_DEFAULT_ENV" ]]; then
    log_error "请先激活 cann850 环境: conda activate cann850"
    exit 1
fi

if [[ ! "$CONDA_DEFAULT_ENV" =~ "cann850" ]]; then
    log_error "当前不在 cann850 环境中"
    log_error "请先激活: conda activate cann850"
    exit 1
fi

log_info "✅ 当前环境: $CONDA_DEFAULT_ENV"

# ============================================
# 升级 pip
# ============================================
log_info "升级 pip 到最新版本..."
pip install --upgrade pip setuptools wheel -q

# ============================================
# 安装基础依赖
# ============================================
log_info "安装基础依赖包..."
pip install 'numpy>=1.21.0,<2.0.0' pyyaml setuptools wheel requests -q

# ============================================
# 安装 PyTorch (CPU 版本)
# ============================================
log_info "安装 PyTorch 2.8.0..."
pip install torch==2.8.0 -q

# ============================================
# 安装 torch-npu
# ============================================
log_info "安装 torch-npu 2.8.0.post2..."
log_warn "从华为镜像仓库安装..."

pip install torch-npu==2.8.0.post2 \
    --index-url https://repo.huaweicloud.com/kunpeng/pypi/simple \
    -q || {
    log_error "torch-npu 安装失败，尝试备用方法..."
    pip install torch-npu==2.8.0.post2 \
        -f https://repo.huaweicloud.com/kunpeng/pypi/simple/torch_npu-2.8.0.post2-cp310-cp310-linux_x86_64.whl
}

# ============================================
# 安装 vLLM
# ============================================
log_info "安装 vLLM 0.13.0..."
pip install vllm==0.13.0 -q

# ============================================
# 安装 vLLM Ascend
# ============================================
log_info "安装 vLLM Ascend 0.13.0..."
log_warn "从镜像站点安装..."

pip install vllm-ascend==0.13.0 \
    --find-links https://hf-mirror.com/ztanium/ztanium \
    -q || {
    log_warn "镜像站点安装失败，尝试官方源..."
    pip install vllm-ascend==0.13.0
}

# ============================================
# 安装 Web 服务框架
# ============================================
log_info "安装 Web 服务框架..."
pip install 'fastapi>=0.68.0' 'uvicorn[standard]>=0.15.0' 'pydantic>=1.8.0' -q

# ============================================
# 安装 ModelScope (用于下载模型)
# ============================================
log_info "安装 ModelScope 及相关依赖..."
pip install 'modelscope>=1.4.0' -q
pip install sentencepiece protobuf -q

# ============================================
# 验证安装
# ============================================
log_info "验证安装..."
echo ""

log_info "检查 PyTorch..."
python -c "import torch; print('✅ PyTorch', torch.__version__)" || log_error "PyTorch 验证失败"

log_info "检查 torch-npu..."
python -c "import torch_npu; print('✅ torch-npu', torch_npu.__version__)" || log_error "torch-npu 验证失败"

log_info "检查 vLLM..."
python -c "import vllm; print('✅ vLLM', vllm.__version__)" || log_error "vLLM 验证失败"

log_info "检查 vLLM Ascend..."
python -c "import vllm_ascend; print('✅ vLLM Ascend', vllm_ascend.__version__)" || log_error "vLLM Ascend 验证失败"

log_info "检查 FastAPI..."
python -c "import fastapi; print('✅ FastAPI', fastapi.__version__)" || log_error "FastAPI 验证失败"

echo ""
log_info "=========================================="
log_info "  所有依赖包安装完成！"
log_info "=========================================="
log_info ""
log_info "下一步："
log_info "  1. 下载模型: bash download-qwen.sh"
log_info "  2. 启动服务: bash qwen-inference.sh"
log_info "  3. 测试服务: bash test_modes.sh"
