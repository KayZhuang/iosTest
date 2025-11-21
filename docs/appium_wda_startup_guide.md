# Appium 与 WDA 启动原理与目标

## 一、架构概览

iOS 自动化测试的完整链路：

```
Robot Framework 
    ↓ (HTTP)
Appium Server (Mac 本地)
    ↓ (HTTP)
WebDriverAgent (WDA) - 运行在 iPhone 上
    ↓ (XCUITest API)
iOS 系统 / LightWAN App
```

## 二、为什么需要分别启动？

### 1. **Appium Server** - 协议转换层

**位置**：运行在 Mac 上  
**作用**：
- 接收来自 Robot Framework / 测试脚本的 HTTP 请求（WebDriver 协议）
- 将 WebDriver 命令转换为 Appium 内部命令
- 管理会话（Session）生命周期
- 转发命令给 WDA

**启动方式**：
```bash
appium --address 127.0.0.1 --port 4723
```

**为什么需要独立终端**：
- 可以看到所有测试请求的日志
- 方便排查连接问题、命令解析错误
- 可以观察会话创建/销毁过程

### 2. **WebDriverAgent (WDA)** - 设备端执行层

**位置**：运行在 iPhone 上（通过 Xcode Test Runner）  
**作用**：
- 接收 Appium 转发的命令
- 通过 XCUITest 框架直接操作 iOS 系统
- 执行点击、滑动、获取元素等操作
- 返回操作结果给 Appium

**启动方式**：
```bash
# 使用项目本地的 WebDriverAgent（推荐）
cd /Users/kai/Desktop/iosAuto/WebDriverAgent
xcodebuild -project WebDriverAgent.xcodeproj \
           -scheme WebDriverAgentRunner \
           -destination "id=00008110-00167DA1368B801E" \
           test-without-building

# 或者使用 Appium 自带的（如果项目里没有）
cd ~/.appium/node_modules/appium-xcuitest-driver/node_modules/appium-webdriveragent
xcodebuild -project WebDriverAgent.xcodeproj \
           -scheme WebDriverAgentRunner \
           -destination "id=00008110-00167DA1368B801E" \
           test-without-building
```

**为什么需要独立终端**：
- 可以看到设备端的详细执行日志
- 方便排查元素定位失败、操作超时等问题
- 可以看到 WDA 的 HTTP 服务地址（`ServerURLHere->http://...`）

## 三、启动流程详解

### 阶段 1：WDA 部署到设备

```
Mac Terminal 2:
xcodebuild ... test-without-building
    ↓
1. Xcode 编译 WebDriverAgentRunner（如果之前没编译过）
2. 通过 USB/Wi-Fi 将 Runner 安装到 iPhone
3. 在 iPhone 上启动 Runner 进程
4. Runner 内部启动 HTTP 服务器（默认端口 8100）
5. 输出日志：ServerURLHere->http://10.30.26.147:8100
```

**关键点**：
- WDA 必须先用正确的证书签名（Team ID、Bundle ID）
- 设备必须信任开发者证书
- WDA 会一直运行，直到手动停止或设备重启

### 阶段 2：Appium Server 启动

```
Mac Terminal 1:
appium --address 127.0.0.1 --port 4723
    ↓
1. 启动 HTTP 服务器，监听 4723 端口
2. 等待测试脚本的连接请求
3. 加载 xcuitest 驱动
```

**关键点**：
- Appium 本身不直接操作设备
- 它只是一个“代理服务器”，负责协议转换

### 阶段 3：测试脚本连接

```
Robot Framework:
Open Application http://127.0.0.1:4723 ${CAPS}
    ↓
1. Robot 发送 HTTP POST /session 到 Appium
2. Appium 解析 capabilities（udid、bundleId、webDriverAgentUrl 等）
3. Appium 通过 usbmux 查找设备（获取 iOS 版本等信息）
4. Appium 连接到 WDA（使用 webDriverAgentUrl）
5. 返回 Session ID 给 Robot
```

**关键配置**：
```yaml
webDriverAgentUrl: "http://10.30.26.147:8100"  # WDA 的 IP:Port
usePrebuiltWDA: true                            # 告诉 Appium WDA 已启动，不要自己启动
```

## 四、为什么需要手动启动？（调试场景）

### 自动化启动的问题

虽然我们提供了 `setup_services.sh` 脚本可以自动启动，但在**调试阶段**手动启动更合适：

1. **实时日志**：
   - 自动启动时日志被重定向到文件，看不到实时输出
   - 手动启动可以直接在终端看到错误信息

2. **快速迭代**：
   - 调试时需要频繁修改测试用例
   - 如果每次都重启服务，等待时间太长（Appium 启动 5-10 秒，WDA 启动 10-20 秒）
   - 手动启动后，服务一直运行，可以快速跑多次测试

3. **问题定位**：
   - 看到完整的错误堆栈
   - 可以看到网络请求的详细内容
   - 可以观察设备端的响应

### 手动启动流程

**Terminal 1 - Appium**：
```bash
cd /Users/kai/Desktop/iosAuto
appium --address 127.0.0.1 --port 4723
# 看到 "[Appium] Appium REST http interface listener started" 表示成功
```

**Terminal 2 - WDA**：
```bash
# 进入项目本地的 WebDriverAgent 目录
cd /Users/kai/Desktop/iosAuto/WebDriverAgent
xcodebuild -project WebDriverAgent.xcodeproj \
           -scheme WebDriverAgentRunner \
           -destination "id=00008110-00167DA1368B801E" \
           test-without-building
# 看到 "ServerURLHere->http://..." 表示成功
```

**Terminal 3 - Robot 测试**：
```bash
cd /Users/kai/Desktop/iosAuto
source venv/bin/activate
robot -v MANUAL_SERVICES:True testcases/test_lightwan_connect.robot
# -v MANUAL_SERVICES:True 告诉 Robot 不要自动启动/停止服务
```

## 五、通信协议

### Appium ↔ WDA 通信

```
Appium (Mac:4723)  ←→  WDA (iPhone:8100)
     HTTP/JSON          HTTP/JSON
```

**示例命令流**：
```
1. Robot: Click Element accessibility_id=连接
   ↓
2. Appium: POST http://10.30.26.147:8100/session/{sessionId}/element
   Body: {"using": "accessibility id", "value": "连接"}
   ↓
3. WDA: 通过 XCUITest 查找元素
   ↓
4. WDA: 返回元素 ID
   ↓
5. Appium: POST http://10.30.26.147:8100/session/{sessionId}/element/{elementId}/click
   ↓
6. WDA: 执行点击操作
   ↓
7. WDA: 返回成功
   ↓
8. Appium: 返回给 Robot
```

## 六、常见问题

### Q1: 为什么 WDA 必须手动启动，不能完全自动化？

**A**: 可以自动化，但：
- WDA 启动需要 Xcode 编译和签名，耗时较长（10-20 秒）
- 调试时需要看实时日志，自动化启动会隐藏日志
- 所以提供了 `MANUAL_SERVICES` 开关，灵活切换

### Q2: 为什么 Appium 需要 USB 连接，不能纯 Wi-Fi？

**A**: Appium 在创建会话前需要通过 `usbmux` 获取设备信息（iOS 版本、设备型号等），而 `usbmux` 只能看到 USB 连接的设备。虽然 WDA 可以通过 Wi-Fi 通信，但 Appium 的初始化阶段仍需要 USB。

### Q3: 如果 WDA 崩溃了怎么办？

**A**: 
- 在 Terminal 2 会看到错误日志
- 重新运行 `xcodebuild ... test-without-building` 即可
- Appium 端会报连接错误，但不会自动重启 WDA（除非配置了自动重启）

### Q4: 如何确认服务都正常？

**A**: 
- **Appium**: `curl http://127.0.0.1:4723/status` 应该返回 JSON
- **WDA**: `curl http://10.30.26.147:8100/status` 应该返回设备信息
- **设备连接**: `xcrun devicectl list devices` 应该能看到设备

## 七、总结

| 组件 | 位置 | 作用 | 启动方式 | 为什么独立终端 |
|------|------|------|----------|----------------|
| **Appium** | Mac | 协议转换、会话管理 | `appium --port 4723` | 查看请求日志、排查连接问题 |
| **WDA** | iPhone | 实际执行操作 | `xcodebuild ... test-without-building` | 查看设备端日志、排查操作失败 |
| **Robot** | Mac | 测试脚本执行 | `robot testcases/xxx.robot` | 查看测试结果、断言失败 |

**核心原则**：Appium 是“大脑”（决策），WDA 是“手脚”（执行），两者分离启动便于独立调试和问题定位。

