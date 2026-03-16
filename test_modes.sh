#!/bin/bash
# 测试快慢思考模式的脚本

export NO_PROXY="localhost,127.0.0.1"
API_URL="http://localhost:8000/v1/chat/completions"

echo "=========================================="
echo "  Qwen3-0.6B 快慢思考模式测试"
echo "=========================================="
echo ""

# 测试1: 快思考模式 - 数学计算
echo "========== 测试1: 快思考模式 - 数学计算 =========="
curl -s -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "25乘以8等于多少？"}], "fast_thinking": true, "max_tokens": 200}' \
  | python -c "import sys, json; d=json.load(sys.stdin); print('输出:', d['choices'][0]['message']['content']); print('Token:', d['usage'])"
echo ""

# 测试2: 快思考模式 - 事实性问题
echo "========== 测试2: 快思考模式 - 事实性问题 =========="
curl -s -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "中国的首都是哪里？"}], "fast_thinking": true, "max_tokens": 100}' \
  | python -c "import sys, json; d=json.load(sys.stdin); print('输出:', d['choices'][0]['message']['content']); print('Token:', d['usage'])"
echo ""

# 测试3: 慢思考模式 - 概念解释
echo "========== 测试3: 慢思考模式 - 概念解释 =========="
curl -s -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "什么是深度学习？"}], "slow_thinking": true, "thinking_tokens": 512, "max_tokens": 400}' \
  | python -c "import sys, json; d=json.load(sys.stdin); c=d['choices'][0]['message']['content']; print('输出:'); print(c[:400]); print('...' if len(c) > 400 else ''); print('Token:', d['usage'])"
echo ""

# 测试4: 慢思考模式 - 复杂分析
echo "========== 测试4: 慢思考模式 - 复杂分析 =========="
curl -s -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "请分析人工智能的优缺点"}], "slow_thinking": true, "thinking_tokens": 512, "max_tokens": 500}' \
  | python -c "import sys, json; d=json.load(sys.stdin); c=d['choices'][0]['message']['content']; print('输出:'); print(c[:400]); print('...' if len(c) > 400 else ''); print('Token:', d['usage'])"
echo ""

# 测试5: 对比测试 - 同一问题
echo "========== 测试5: 对比测试 - 什么是云计算？ =========="
echo "--- 快思考模式 ---"
curl -s -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "什么是云计算？"}], "fast_thinking": true, "max_tokens": 200}' \
  | python -c "import sys, json; d=json.load(sys.stdin); print(d['choices'][0]['message']['content'])"
echo ""
echo "--- 慢思考模式 ---"
curl -s -X POST "$API_URL" \
  -H "Content-Type: application/json" \
  -d '{"messages": [{"role": "user", "content": "什么是云计算？"}], "slow_thinking": true, "thinking_tokens": 512, "max_tokens": 400}' \
  | python -c "import sys, json; d=json.load(sys.stdin); c=d['choices'][0]['message']['content']; print(c[:300]); print('...' if len(c) > 300 else '')"
echo ""

echo "=========================================="
echo "  测试完成！"
echo "=========================================="
