#!/bin/bash
#
# 从 ModelScope 下载 Qwen3-0.6B 模型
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

echo "========================================"
echo "  Qwen3-0.6B 模型下载脚本"
echo "========================================"
echo ""

# 模型配置
MODEL_NAME="Qwen/Qwen3-0.6B"
MODEL_DIR="/root/models/Qwen3-0.6B"

# 创建模型目录
log_info "创建模型目录: $MODEL_DIR"
mkdir -p "$MODEL_DIR"

# 下载模型
log_info "开始下载模型: $MODEL_NAME"
log_info "目标目录: $MODEL_DIR"
echo ""

# 使用 Python 下载模型
/root/miniconda3/envs/cann850/bin/python << 'EOF'
from modelscope import snapshot_download

MODEL_NAME = "Qwen/Qwen3-0.6B"
MODEL_DIR = "/root/models/Qwen3-0.6B"

print(f"正在下载 {MODEL_NAME} 到 {MODEL_DIR}...")
print("(这可能需要一些时间，请耐心等待...)")
print()

try:
    model_dir = snapshot_download(
        MODEL_NAME,
        cache_dir=MODEL_DIR,
        revision="master"
    )
    print(f"\n✅ 模型下载完成: {model_dir}")
except Exception as e:
    print(f"\n❌ 下载失败: {e}")
    exit(1)
EOF

echo ""
log_info "检查下载的文件..."

# 检查模型文件
if [ -d "$MODEL_DIR" ]; then
    echo ""
    echo "模型目录内容:"
    ls -lh "$MODEL_DIR" | tail -n +2

    # 检查必要文件
    echo ""
    echo "检查必要文件:"

    REQUIRED_FILES=("config.json" "model_config.json" "tokenizer.json" "tokenizer_config.json")
    for file in "${REQUIRED_FILES[@]}"; do
        if find "$MODEL_DIR" -name "$file" -o -name "*.safetensors" -o -name "*.bin" | grep -q .; then
            echo "  ✅ 找到 $file 或模型权重"
        fi
    done

    echo ""
    echo "========================================"
    echo "  ✅ 模型下载完成！"
    echo "========================================"
    echo ""
    echo "模型位置: $MODEL_DIR"
    echo ""
    echo "下一步:"
    echo "  1. 查看部署脚本: cat /root/cann-vllm-installation/qwen-inference.sh"
    echo "  2. 启动推理服务: bash /root/cann-vllm-installation/qwen-inference.sh"
    echo ""
else
    echo "❌ 模型目录不存在"
    exit 1
fi

