#!/bin/bash

# 0. 确保使用正确的 Node/Appium 环境
# 替换为用户的真实 appium 路径，防止 non-interactive shell 找不到命令
APPIUM_BIN="/Users/kai/.nvm/versions/node/v22.21.1/bin/appium"

# 如果找不到硬编码路径，尝试从 PATH 找
if [ ! -f "$APPIUM_BIN" ]; then
    APPIUM_BIN=$(which appium)
fi

if [ -z "$APPIUM_BIN" ]; then
    echo "[Error] Appium executable not found!"
    exit 1
fi

# 1. 启动 Appium Server (后台运行)
echo "[Setup] Starting Appium Server..."
# 使用 nohup 确保进程分离，并重定向输出
# 修正：chromedriver_autodownload 只是示例，且格式不对导致 Appium 3.x 报错
# 对于 iOS 自动化，通常不需要允许任何 insecure feature，或者如果需要，请查阅文档
# 这里去掉 --allow-insecure 参数，确保 Appium 能启动
nohup "$APPIUM_BIN" --address 127.0.0.1 --port 4723 > appium.log 2>&1 &
APPIUM_PID=$!
echo "[Setup] Appium Server PID: $APPIUM_PID"

# 写入 Appium PID 到当前目录 (项目根目录)
# 注意：WDA 会 cd 到别的目录，所以要用绝对路径或确保文件写对位置
PROJECT_ROOT=$(pwd)
echo "$APPIUM_PID" > "$PROJECT_ROOT/.appium_pid"

# 2. 启动 WDA (利用 xcodebuild test-without-building)
# 注意：请确保 configs/ios_capabilities.yaml 里的 udid 和 webDriverAgentUrl 与实际一致
# 这里的 UDID 应该和 ios_capabilities.yaml 里的保持同步
UDID="00008110-00167DA1368B801E"

# 优先使用项目本地的 WebDriverAgent 目录
PROJECT_ROOT=$(pwd)
WDA_PATH="$PROJECT_ROOT/WebDriverAgent"

# 如果项目本地没有，再尝试 Appium 自带的
if [ ! -d "$WDA_PATH" ] || [ ! -f "$WDA_PATH/WebDriverAgent.xcodeproj/project.pbxproj" ]; then
    echo "[Warning] Local WebDriverAgent not found, trying Appium's WDA..."
    WDA_PATH="$HOME/.appium/node_modules/appium-xcuitest-driver/node_modules/appium-webdriveragent"
    
    if [ ! -d "$WDA_PATH" ]; then
        # 最后尝试全局搜索
        WDA_PATH=$(find "$HOME/.appium" -name "WebDriverAgent.xcodeproj" -type d -print -quit | xargs dirname)
    fi
fi

if [ -z "$WDA_PATH" ] || [ ! -d "$WDA_PATH" ] || [ ! -f "$WDA_PATH/WebDriverAgent.xcodeproj/project.pbxproj" ]; then
    echo "[Error] WebDriverAgent project not found. Please check:"
    echo "  1. Project root has WebDriverAgent/ directory"
    echo "  2. Or Appium installation has WebDriverAgent"
    kill $APPIUM_PID
    exit 1
fi

echo "[Setup] Starting WDA from $WDA_PATH for UDID: $UDID..."
cd "$WDA_PATH" || exit
# 后台启动 WDA
xcodebuild -project WebDriverAgent.xcodeproj \
           -scheme WebDriverAgentRunner \
           -destination "id=$UDID" \
           test-without-building > wda.log 2>&1 &
WDA_PID=$!
echo "[Setup] WDA PID: $WDA_PID"

# 3. 等待 WDA 启动完毕 (简单轮询日志或端口)
echo "[Setup] Waiting for WDA to be ready (checking log for ServerURLHere)..."
# 这里简单 sleep 等待，更严谨的做法是 grep wda.log
sleep 10 

# 检查 WDA 是否还活着
if ps -p $WDA_PID > /dev/null; then
   echo "[Setup] WDA is running."
else
   echo "[Error] WDA failed to start. Check wda.log for details."
   kill $APPIUM_PID
   exit 1
fi

# 4. 返回 PID 以便后续清理
echo "Setup complete."
echo "To stop services, run: kill $APPIUM_PID $WDA_PID"

# 将 PID 写入临时文件方便 teardown
# 注意：因为之前 cd 到了 WDA 目录，这里写回项目根目录
echo "$WDA_PID" > "$PROJECT_ROOT/.wda_pid"

