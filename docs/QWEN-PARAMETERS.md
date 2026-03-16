# Qwen3-0.6B 推理服务参数清单

**更新时间**: 2026-03-11

---

## 📋 完整参数列表

### 1. 模型配置参数 (Model Config)

| 参数名 | 环境变量 | CLI 参数 | 默认值 | 可选值 | 说明 |
|--------|----------|----------|--------|--------|------|
| **模型路径** | `MODEL_PATH` | `--model-path` | `/root/models/Qwen3-0.6B` | 任意路径 | 模型文件所在目录 |
| **数据类型** | `DTYPE` | `--dtype` | `bfloat16` | `bfloat16`, `float16`, `float32` | 计算精度 |
| **信任远程代码** | `TRUST_REMOTE_CODE` | - | `true` | `true`, `false` | 是否信任远程代码 |
| **最大序列长度** | `MAX_MODEL_LEN` | `--max-model-len` | `8192` | `1024` - `32768` | 最大序列长度（tokens） |
| **张量并行大小** | `TENSOR_PARALLEL_SIZE` | `--tensor-parallel-size` | `1` | `1`, `2`, `4`, `8` | 张量并行度（多 NPU） |
| **块大小** | `BLOCK_SIZE` | `--block-size` | `128` | `16`, `32`, `64`, `128`, `256` | KV cache 块大小 |
| **GPU 内存利用率** | `GPU_MEMORY_UTILIZATION` | `--gpu-memory-utilization` | `0.9` | `0.1` - `1.0` | GPU 内存利用率 |

### 2. 服务配置参数 (Server Config)

| 参数名 | 环境变量 | CLI 参数 | 默认值 | 可选值 | 说明 |
|--------|----------|----------|--------|--------|------|
| **监听地址** | `HOST` | `--host` | `0.0.0.0` | 任意 IP | 服务监听地址 |
| **监听端口** | `PORT` | `--port` | `8000` | `1024` - `65535` | 服务监听端口 |

### 3. API 请求参数 (Request Params)

#### 基础参数

| 参数名 | 类型 | 默认值 | 范围 | 说明 |
|--------|------|--------|------|------|
| **model** | string | `Qwen3-0.6B` | - | 模型名称 |
| **messages** | array | 必填 | - | 对话消息列表 |
| **temperature** | float | `0.7` | `0.0` - `2.0` | 采样温度 |
| **top_p** | float | `0.9` | `0.0` - `1.0` | 核采样参数 |
| **max_tokens** | int | `2048` | `1` - `8192` | 最大生成 tokens 数 |
| **stream** | bool | `false` | `true`, `false` | 是否流式输出 |

#### 思考模式参数

| 参数名 | 类型 | 默认值 | 说明 |
|--------|------|--------|------|
| **fast_thinking** | bool | `false` | 快思考模式（低 temperature，快速响应） |
| **slow_thinking** | bool | `false` | 慢思考模式（高 temperature，深度推理） |
| **thinking_tokens** | int | `1024` | 慢思考模式预留的思考 tokens 数 |

---

## 🔧 快速配置参考

### 场景 1: 低延迟响应（快速问答）

```bash
# 启动配置
export DTYPE=float16          # 使用 float16 提速
export MAX_MODEL_LEN=4096      # 减少最大长度
export GPU_MEMORY_UTILIZATION=0.8

# API 调用
{
  "fast_thinking": true,
  "max_tokens": 256
}
```

### 场景 2: 高质量推理（深度思考）

```bash
# 启动配置
export DTYPE=bfloat16         # 使用 bfloat16 保证精度
export MAX_MODEL_LEN=16384     # 增加最大长度
export GPU_MEMORY_UTILIZATION=0.95

# API 调用
{
  "slow_thinking": true,
  "thinking_tokens": 2048,
  "max_tokens": 4096
}
```

### 场景 3: 长文本处理

```bash
# 启动配置
export MAX_MODEL_LEN=32768     # 支持更长序列
export BLOCK_SIZE=256          # 增加块大小
export GPU_MEMORY_UTILIZATION=0.95

# API 调用
{
  "max_tokens": 8192
}
```

### 场景 4: 多 NPU 并行（高性能）

```bash
# 启动配置（需要 2 个 NPU）
export TENSOR_PARALLEL_SIZE=2  # 使用 2 个 NPU
export DTYPE=bfloat16
export MAX_MODEL_LEN=16384
```

---

## 📊 参数影响分析

### Temperature 影响

| 值 | 效果 | 适用场景 |
|----|------|----------|
| `0.1 - 0.3` | 输出确定，重复性高 | 代码生成、事实问答 |
| `0.4 - 0.7` | 平衡创造性和稳定性 | 日常对话 |
| `0.8 - 1.0` | 高创造性，输出多样 | 创意写作、头脑风暴 |
| `1.1 - 2.0` | 极高创造性，可能不稳定 | 实验性用途 |

### Top-P 影响

| 值 | 效果 | 适用场景 |
|----|------|----------|
| `0.1 - 0.5` | 只使用最可能的 tokens | 确定性任务 |
| `0.6 - 0.9` | 平衡多样性和质量 | 一般对话 |
| `0.95 - 1.0` | 几乎所有 tokens 都考虑 | 最大多样性 |

### Max Tokens 影响

| 值 | 响应时间 | 内存占用 | 适用场景 |
|----|----------|----------|----------|
| `128 - 256` | 快 | 低 | 短回答、快速问答 |
| `512 - 1024` | 中 | 中 | 中等长度回复 |
| `2048 - 4096` | 慢 | 高 | 长文本生成 |
| `8192+` | 很慢 | 很高 | 文章、报告生成 |

---

## 💡 配置建议

### 性能优先

```bash
# 最低延迟
export DTYPE=float16
export MAX_MODEL_LEN=4096
export BLOCK_SIZE=64
export GPU_MEMORY_UTILIZATION=0.7
```

### 质量优先

```bash
# 最高质量
export DTYPE=bfloat16
export MAX_MODEL_LEN=16384
export BLOCK_SIZE=128
export GPU_MEMORY_UTILIZATION=0.95
```

### 平衡配置（推荐）

```bash
# 性能与质量平衡
export DTYPE=bfloat16
export MAX_MODEL_LEN=8192
export BLOCK_SIZE=128
export GPU_MEMORY_UTILIZATION=0.9
```

---

## 🚨 注意事项

1. **不能同时启用快思考和慢思考模式**
   ```python
   # ❌ 错误
   {"fast_thinking": True, "slow_thinking": True}

   # ✅ 正确
   {"fast_thinking": True}
   {"slow_thinking": True}
   ```

2. **max_tokens 包含思考 tokens**
   - 慢思考模式下，实际生成 tokens = max_tokens + thinking_tokens

3. **张量并行需要对应数量的 NPU**
   - `TENSOR_PARALLEL_SIZE=2` 需要至少 2 个 NPU

4. **GPU 内存利用率不宜设置过高**
   - 建议不超过 0.95，避免 OOM

---

**最后更新**: 2026-03-11
