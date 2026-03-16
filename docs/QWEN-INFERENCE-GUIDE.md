# Qwen3-0.6B vLLM Ascend 推理服务部署指南

**版本**: 1.0
**更新时间**: 2026-03-11
**模型**: Qwen/Qwen3-0.6B
**后端**: vLLM Ascend 0.13.0

---

## 📋 目录

1. [快速开始](#快速开始)
2. [模型下载](#模型下载)
3. [服务启动](#服务启动)
4. [可配置参数列表](#可配置参数列表)
5. [API 调用示例](#api-调用示例)
6. [快/慢思考模式](#快慢思考模式)
7. [性能优化](#性能优化)
8. [故障排查](#故障排查)

---

## 快速开始

### 1️⃣ 下载模型

```bash
cd /root/cann-vllm-installation
bash download-qwen.sh
```

### 2️⃣ 启动服务

```bash
conda activate cann850
bash qwen-inference.sh
```

### 3️⃣ 测试 API

```bash
# 新终端
conda activate cann850
python qwen_api_examples.py
```

---

## 模型下载

### 使用 ModelScope 下载

```bash
bash /root/cann-vllm-installation/download-qwen.sh
```

### 软链接处理

ModelScope 下载的模型可能在子目录中，脚本会自动创建软链接：

```bash
# 如果需要手动创建软链接
ln -s /root/models/Qwen3-0.6B/Qwen3-0.6B /root/models/Qwen3-0.6B/model
```

### 验证模型

```bash
ls -lh /root/models/Qwen3-0.6B/

# 应该看到：
# config.json
# tokenizer.json
# tokenizer_config.json
# model.safetensors (或 .bin 文件)
```

---

## 服务启动

### 方式一：使用启动脚本（推荐）

```bash
conda activate cann850
bash /root/cann-vllm-installation/qwen-inference.sh
```

### 方式二：自定义配置启动

```bash
# 设置环境变量
export MODEL_PATH=/root/models/Qwen3-0.6B
export PORT=8080
export MAX_MODEL_LEN=16384

# 启动服务
conda activate cann850
python /root/cann-vllm-installation/qwen_inference_service.py \
    --model-path /root/models/Qwen3-0.6B \
    --port 8080 \
    --max-model-len 16384
```

### 服务验证

```bash
# 健康检查
curl http://localhost:8000/health

# 查看模型列表
curl http://localhost:8000/v1/models
```

---

## 可配置参数列表

### 模型配置参数

| 参数 | 环境变量 | CLI 参数 | 默认值 | 说明 |
|------|----------|----------|--------|------|
| **模型路径** | `MODEL_PATH` | `--model-path` | `/root/models/Qwen3-0.6B` | 模型文件所在目录 |
| **数据类型** | `DTYPE` | `--dtype` | `bfloat16` | 计算精度：bfloat16, float16, float32 |
| **最大长度** | `MAX_MODEL_LEN` | `--max-model-len` | `8192` | 最大序列长度（tokens） |
| **张量并行** | `TENSOR_PARALLEL_SIZE` | `--tensor-parallel-size` | `1` | 张量并行大小（多 NPU） |
| **块大小** | `BLOCK_SIZE` | `--block-size` | `128` | KV cache 块大小 |
| **GPU 内存利用率** | `GPU_MEMORY_UTILIZATION` | `--gpu-memory-utilization` | `0.9` | GPU 内存利用率 (0-1) |

### 服务配置参数

| 参数 | 环境变量 | CLI 参数 | 默认值 | 说明 |
|------|----------|----------|--------|------|
| **主机** | `HOST` | `--host` | `0.0.0.0` | 服务监听地址 |
| **端口** | `PORT` | `--port` | `8000` | 服务监听端口 |

### API 请求参数

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| **messages** | List | 必填 | 对话消息列表 |
| **temperature** | float | `0.7` | 采样温度 (0.0-2.0) |
| **top_p** | float | `0.9` | 核采样参数 |
| **max_tokens** | int | `2048` | 最大生成 tokens 数 |
| **stream** | bool | `false` | 是否流式输出 |
| **fast_thinking** | bool | `false` | 快思考模式 |
| **slow_thinking** | bool | `false` | 慢思考模式 |
| **thinking_tokens** | int | `1024` | 慢思考预留 tokens |

---

## API 调用示例

### 基础调用

```python
import requests

url = "http://localhost:8000/v1/chat/completions"

data = {
    "model": "Qwen3-0.6B",
    "messages": [
        {"role": "user", "content": "你好！"}
    ],
    "temperature": 0.7,
    "max_tokens": 512
}

response = requests.post(url, json=data)
result = response.json()

print(result['choices'][0]['message']['content'])
```

### cURL 示例

```bash
curl -X POST http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "Qwen3-0.6B",
    "messages": [{"role": "user", "content": "你好！"}],
    "temperature": 0.7,
    "max_tokens": 512
  }'
```

---

## 快/慢思考模式

### 快思考模式 (Fast Thinking)

**特点**：
- 低 temperature (0.3)
- 快速响应
- 适合事实性问答、简单查询

**示例**：

```python
data = {
    "model": "Qwen3-0.6B",
    "messages": [
        {"role": "user", "content": "北京今天天气怎么样？"}
    ],
    "fast_thinking": True,  # 启用快思考模式
    "max_tokens": 256
}
```

**内部配置**：
- `temperature = 0.3`
- `top_p = 0.8`
- `repetition_penalty = 1.0`

### 慢思考模式 (Slow Thinking)

**特点**：
- 高 temperature (0.9)
- 预留思考时间
- 适合深度推理、创意写作、复杂问题

**示例**：

```python
data = {
    "model": "Qwen3-0.6B",
    "messages": [
        {"role": "user", "content": "请详细分析量子计算对未来密码学的影响"}
    ],
    "slow_thinking": True,          # 启用慢思考模式
    "thinking_tokens": 1024,         # 预留 1024 个思考 tokens
    "max_tokens": 2048
}
```

**内部配置**：
- `temperature = 0.9`
- `top_p = 0.95`
- `repetition_penalty = 1.1`
- `max_tokens += thinking_tokens`

### 模式对比

| 特性 | 快思考模式 | 标准模式 | 慢思考模式 |
|------|-----------|----------|-----------|
| **Temperature** | 0.3 | 0.7 | 0.9 |
| **响应速度** | 快 | 中等 | 慢 |
| **创造性** | 低 | 中等 | 高 |
| **适用场景** | 事实问答 | 日常对话 | 深度推理 |
| **Token 预留** | 无 | 无 | 可配置 |

---

## 性能优化

### 1. 调整批处理大小

```python
# 在启动脚本中添加
export VLLM_ATTENTION_BACKEND="vllm_ascend"
```

### 2. 增加最大长度

```bash
# 启动时指定
bash qwen-inference.sh --max-model-len 16384
```

### 3. 使用多 NPU 并行

```bash
# 需要 2 个 NPU
export TENSOR_PARALLEL_SIZE=2
bash qwen-inference.sh
```

### 4. 调整 GPU 内存利用率

```bash
# 根据实际内存调整
export GPU_MEMORY_UTILIZATION=0.95
bash qwen-inference.sh
```

---

## 故障排查

### 1. 模型加载失败

**问题**: `FileNotFoundError: config.json not found`

**解决**:
```bash
# 检查模型路径
ls -lh /root/models/Qwen3-0.6B/

# 如果模型在子目录，创建软链接
ln -s /root/models/Qwen3-0.6B/Qwen3-0.6B /root/models/Qwen3-0.6B/model
```

### 2. NPU 不可用

**问题**: `torch.npu.is_available() returns False`

**解决**:
```bash
# 加载 CANN 环境变量
source /root/miniconda3/envs/cann850/Ascend/cann/set_env.sh

# 检查 NPU
npu-smi info

# 验证 torch-npu
python -c "import torch_npu; print(torch.npu.is_available())"
```

### 3. 内存不足

**问题**: `CUDA out of memory` (NPU memory)

**解决**:
```bash
# 降低 GPU 内存利用率
export GPU_MEMORY_UTILIZATION=0.7

# 减少最大长度
export MAX_MODEL_LEN=4096

# 减小块大小
export BLOCK_SIZE=64
```

### 4. 服务无法启动

**问题**: `Address already in use`

**解决**:
```bash
# 检查端口占用
netstat -tlnp | grep 8000

# 更换端口
export PORT=8080
bash qwen-inference.sh
```

---

## 📚 更多资源

- [vLLM 文档](https://docs.vllm.ai/)
- [vLLM Ascend 文档](https://docs.vllm.ai/projects/ascend/)
- [Qwen 模型文档](https://huggingface.co/Qwen)
- [API 示例代码](../qwen_api_examples.py)

---
