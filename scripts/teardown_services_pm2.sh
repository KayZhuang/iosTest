#!/bin/bash

# 使用 pm2 停止 Appium 和 WDA 服务

PROJECT_ROOT=$(cd "$(dirname "$0")/.." && pwd)
ECOSYSTEM_CONFIG="$PROJECT_ROOT/scripts/ecosystem.config.js"

echo "[Teardown] Stopping services with pm2..."

# 如果使用配置文件启动的，用配置文件停止
if [ -f "$ECOSYSTEM_CONFIG" ]; then
    pm2 stop ecosystem.config.js 2>/dev/null
    pm2 delete ecosystem.config.js 2>/dev/null
else
    # 否则停止并删除单独启动的服务
    pm2 stop appium-server wda-runner wda-proxy 2>/dev/null
    pm2 delete appium-server wda-runner wda-proxy 2>/dev/null
fi

# 可选：清理 pm2 保存的配置
# pm2 unstartup

echo "[Teardown] Services stopped."

