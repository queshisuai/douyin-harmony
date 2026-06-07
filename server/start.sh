#!/bin/bash

echo "=========================================="
echo "TikTok Harmony 后端服务启动脚本"
echo "=========================================="
echo ""

# 检查 .env 文件
if [ ! -f .env ]; then
    echo "⚠️  未找到 .env 文件"
    echo "📝 正在从 .env.example 创建..."
    if [ -f .env.example ]; then
        cp .env.example .env
        echo "✅ .env 文件已创建，请编辑配置后重新运行"
        exit 1
    else
        echo "❌ 未找到 .env.example 文件"
        exit 1
    fi
fi

# 检查 node_modules
if [ ! -d node_modules ]; then
    echo "📦 正在安装依赖..."
    npm install
    if [ $? -ne 0 ]; then
        echo "❌ 依赖安装失败"
        exit 1
    fi
fi

# 检查配置
echo "🔍 正在检查配置..."
node check-setup.js
if [ $? -ne 0 ]; then
    echo ""
    echo "❌ 配置检查失败，请修复后重试"
    exit 1
fi

echo ""
echo "🚀 正在启动服务..."
echo ""

# 启动服务
npm start

