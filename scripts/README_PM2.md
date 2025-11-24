# 使用 PM2 管理 Appium 和 WDA 服务

## 前置要求

1. **安装 pm2**：
   ```bash
   npm install -g pm2
   ```

2. **（可选）安装 tidevice**（如果想用 tidevice 启动 WDA）：
   ```bash
   pip install tidevice
   ```

## 快速开始

### 方式一：使用配置文件（推荐）

1. **启动服务**：
   ```bash
   ./scripts/setup_services_pm2.sh
   ```

2. **查看服务状态**：
   ```bash
   pm2 list
   ```

3. **查看日志**：
   ```bash
   pm2 logs appium-server  # Appium 日志
   pm2 logs wda-runner     # WDA 日志
   pm2 logs                # 所有服务日志
   ```

4. **停止服务**：
   ```bash
   ./scripts/teardown_services_pm2.sh
   ```

### 方式二：直接使用 pm2 命令

```bash
# 启动（使用配置文件）
cd /Users/kai/Desktop/iosAuto
pm2 start scripts/ecosystem.config.js

# 查看状态
pm2 list

# 查看日志
pm2 logs

# 停止
pm2 stop ecosystem.config.js
pm2 delete ecosystem.config.js

# 重启
pm2 restart ecosystem.config.js
```

## 常用 PM2 命令

```bash
# 查看所有进程
pm2 list

# 查看详细信息
pm2 show appium-server
pm2 show wda-runner

# 实时日志
pm2 logs --lines 100

# 重启服务
pm2 restart appium-server
pm2 restart wda-runner

# 停止服务
pm2 stop appium-server
pm2 stop wda-runner

# 删除服务
pm2 delete appium-server
pm2 delete wda-runner

# 清空日志
pm2 flush

# 保存当前进程列表（用于开机自启）
pm2 save

# 设置开机自启
pm2 startup
pm2 save
```

## 优势

1. **进程管理**：
   - 自动重启崩溃的服务
   - 监控内存使用
   - 日志自动轮转

2. **常驻后台**：
   - 服务在后台运行，不占用终端
   - 可以随时查看日志和状态

3. **开机自启**：
   - 配置 `pm2 startup` 后，服务可以在系统启动时自动运行

4. **多环境支持**：
   - 可以同时管理多个 Appium/WDA 实例
   - 适合多设备测试场景

## 配置文件说明

`scripts/ecosystem.config.js` 包含两个应用：

1. **appium-server**：Appium 服务器
   - 监听端口：4723
   - 日志位置：`logs/appium-*.log`

2. **wda-runner**：WebDriverAgent 运行器
   - 使用 xcodebuild 启动
   - 日志位置：`logs/wda-*.log`

## 故障排查

1. **服务启动失败**：
   ```bash
   pm2 logs appium-server --lines 50
   pm2 logs wda-runner --lines 50
   ```

2. **端口被占用**：
   ```bash
   lsof -i :4723  # 检查 Appium 端口
   lsof -i :8100  # 检查 WDA 端口
   ```

3. **服务无法连接设备**：
   - 检查设备是否连接：`xcrun devicectl list devices`
   - 检查 WDA 是否在设备上运行：查看 pm2 日志中的 `ServerURLHere`

## 与 Robot Framework 集成

在 Robot 测试中使用 `MANUAL_SERVICES=True` 来跳过自动启动：

```bash
robot -v MANUAL_SERVICES:True testcases/test_lightwan_connect.robot
```

这样 Robot 会直接连接已运行的 pm2 服务，不会尝试启动/停止它们。

