#!/bin/bash

# 使用 pm2 管理 Appium 和 WDA 服务
# 前提：需要先安装 pm2: npm install -g pm2

PROJECT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$PROJECT_ROOT" || exit

UDID="00008110-00167DA1368B801E"
APPIUM_BIN="/Users/kai/.nvm/versions/node/v22.21.1/bin/appium"
ECOSYSTEM_CONFIG="$PROJECT_ROOT/scripts/ecosystem.config.js"

# 检查 pm2 是否安装
if ! command -v pm2 &> /dev/null; then
    echo "[Error] pm2 is not installed. Please install it first:"
    echo "  npm install -g pm2"
    exit 1
fi

# 创建日志目录
mkdir -p "$PROJECT_ROOT/logs"

# 检查 tidevice 是否安装
if ! command -v tidevice &> /dev/null; then
    echo "[Warning] tidevice is not installed. Will use xcodebuild instead."
    USE_TIDEVICE=false
else
    USE_TIDEVICE=true
fi

# 检查 Appium 是否安装
if [ ! -f "$APPIUM_BIN" ]; then
    APPIUM_BIN=$(which appium)
fi

if [ -z "$APPIUM_BIN" ]; then
    echo "[Error] Appium executable not found!"
    exit 1
fi

# 优先使用配置文件启动（如果存在）
if [ -f "$ECOSYSTEM_CONFIG" ]; then
    echo "[Setup] Starting services using ecosystem.config.js..."
    pm2 start "$ECOSYSTEM_CONFIG"
    
    # 等待服务启动
    echo "[Setup] Waiting for services to be ready..."
    sleep 10
else
    # 回退到命令行方式
    echo "[Setup] Starting Appium Server with pm2..."
    pm2 start "$APPIUM_BIN" \
        --name "appium-server" \
        --interpreter none \
        -- \
        --address 127.0.0.1 \
        --port 4723
    
    # 等待 Appium 启动
    echo "[Setup] Waiting for Appium to be ready..."
    sleep 5
    
    # 检查 Appium 是否启动成功
    if pm2 list | grep -q "appium-server.*online"; then
        echo "[Setup] Appium Server started successfully."
    else
        echo "[Error] Appium Server failed to start. Check: pm2 logs appium-server"
        exit 1
    fi
fi

# 2. 启动 WDA（如果使用配置文件，WDA 已经启动了）
if [ -f "$ECOSYSTEM_CONFIG" ]; then
    echo "[Setup] WDA should be started via ecosystem.config.js"
    # 检查 WDA 是否启动成功
    if pm2 list | grep -q "wda-runner.*online"; then
        echo "[Setup] WDA started successfully."
    else
        echo "[Warning] WDA may not be ready yet. Check: pm2 logs wda-runner"
    fi
elif [ "$USE_TIDEVICE" = true ]; then
    echo "[Setup] Starting WDA with tidevice..."
    # tidevice 启动 WDA 的方式
    # 注意：tidevice wdaproxy 需要先确保 WDA 已经安装到设备上
    # 如果 WDA 还没安装，需要先用 xcodebuild 安装一次
    
    # 方式 1: 使用 tidevice wdaproxy（如果 WDA 已安装）
    # pm2 start tidevice \
    #     --name "wda-proxy" \
    #     --interpreter none \
    #     -- wdaproxy -B com.facebook.WebDriverAgentRunner.xctrunner --port 8100 -u $UDID
    
    # 方式 2: 使用 tidevice xctest 启动（推荐）
    WDA_BUNDLE_ID="com.facebook.WebDriverAgentRunner.xctrunner"
    pm2 start tidevice \
        --name "wda-runner" \
        --interpreter none \
        -- xctest -B "$WDA_BUNDLE_ID" -u "$UDID"
else
    echo "[Setup] Starting WDA with xcodebuild..."
    # 优先使用项目本地的 WebDriverAgent 目录
    WDA_PATH="$PROJECT_ROOT/WebDriverAgent"
    
    # 如果项目本地没有，再尝试 Appium 自带的
    if [ ! -d "$WDA_PATH" ] || [ ! -f "$WDA_PATH/WebDriverAgent.xcodeproj/project.pbxproj" ]; then
        echo "[Warning] Local WebDriverAgent not found, trying Appium's WDA..."
        WDA_PATH="$HOME/.appium/node_modules/appium-xcuitest-driver/node_modules/appium-webdriveragent"
        
        if [ ! -d "$WDA_PATH" ]; then
            WDA_PATH=$(find "$HOME/.appium" -name "WebDriverAgent.xcodeproj" -type d -print -quit | xargs dirname)
        fi
    fi
    
    if [ -z "$WDA_PATH" ] || [ ! -d "$WDA_PATH" ] || [ ! -f "$WDA_PATH/WebDriverAgent.xcodeproj/project.pbxproj" ]; then
        echo "[Error] WebDriverAgent project not found."
        pm2 stop appium-server
        pm2 delete appium-server
        exit 1
    fi
    
    # 使用 pm2 启动 xcodebuild
    pm2 start xcodebuild \
        --name "wda-runner" \
        --cwd "$WDA_PATH" \
        --interpreter none \
        -- \
        -project WebDriverAgent.xcodeproj \
        -scheme WebDriverAgentRunner \
        -destination "id=$UDID" \
        test-without-building
fi

# 等待 WDA 启动
echo "[Setup] Waiting for WDA to be ready..."
sleep 10

# 检查 WDA 是否启动成功
if pm2 list | grep -q "wda-runner.*online\|wda-proxy.*online"; then
    echo "[Setup] WDA started successfully."
else
    echo "[Warning] WDA may not be ready yet. Check: pm2 logs wda-runner"
fi

# 3. 保存 pm2 配置（可选，用于开机自启）
pm2 save

echo ""
echo "=========================================="
echo "Setup complete! Services are running with pm2."
echo ""
echo "Useful commands:"
echo "  pm2 list              # 查看所有进程状态"
echo "  pm2 logs appium-server # 查看 Appium 日志"
echo "  pm2 logs wda-runner    # 查看 WDA 日志"
echo "  pm2 stop all           # 停止所有服务"
echo "  pm2 restart all        # 重启所有服务"
echo "  pm2 delete all         # 删除所有服务"
echo "=========================================="

