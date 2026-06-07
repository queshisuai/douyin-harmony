@echo off
echo ===========================================
echo TikTok Harmony 后端服务启动脚本
echo ===========================================
echo.

REM 检查 .env 文件
if not exist .env (
    echo ⚠️  未找到 .env 文件
    echo 📝 正在从 .env.example 创建...
    if exist .env.example (
        copy .env.example .env
        echo ✅ .env 文件已创建，请编辑配置后重新运行
        pause
        exit /b 1
    ) else (
        echo ❌ 未找到 .env.example 文件
        pause
        exit /b 1
    )
)

REM 检查 node_modules
if not exist node_modules (
    echo 📦 正在安装依赖...
    call npm install
    if errorlevel 1 (
        echo ❌ 依赖安装失败
        pause
        exit /b 1
    )
)

REM 检查配置
echo 🔍 正在检查配置...
node check-setup.js
if errorlevel 1 (
    echo.
    echo ❌ 配置检查失败，请修复后重试
    pause
    exit /b 1
)

echo.
echo 🚀 正在启动服务...
echo.

REM 启动服务
npm start

pause

