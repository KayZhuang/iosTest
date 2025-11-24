# iOS 自动化测试架构详解

## 一、整体架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                        Robot Framework                          │
│  (测试脚本执行引擎，基于 Python)                                │
│  - testcases/*.robot (测试用例)                                 │
│  - keywords/*.robot (关键字封装)                                │
│  - libraries/*.py (Python 库)                                   │
└────────────────────────────┬────────────────────────────────────┘
                             │ HTTP (WebDriver Protocol)
                             │ POST /session
                             │ GET /session/{id}/element
                             │ POST /session/{id}/element/{id}/click
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                      Appium Server                              │
│  (协议转换层，运行在 Mac 上)                                     │
│  - 监听端口: 4723                                               │
│  - 接收 WebDriver 命令                                          │
│  - 转换为 Appium 内部命令                                       │
│  - 管理会话生命周期                                             │
└────────────────────────────┬────────────────────────────────────┘
                             │ HTTP/JSON
                             │ (通过 webDriverAgentUrl)
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│              WebDriverAgent (WDA)                               │
│  (设备端执行层，运行在 iPhone 上)                                │
│  - HTTP 服务器: 8100 端口                                       │
│  - 通过 XCUITest 框架操作 iOS                                   │
│  - 执行点击、滑动、获取元素等操作                               │
└────────────────────────────┬────────────────────────────────────┘
                             │ XCUITest API
                             │ (iOS 私有框架)
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                    iOS 系统 / LightWAN App                      │
│  - 系统级操作（解锁、返回桌面等）                                │
│  - 应用级操作（启动 App、点击按钮等）                            │
└─────────────────────────────────────────────────────────────────┘
```

## 二、核心组件详解

### 2.1 Robot Framework

**位置**: Mac 本地  
**作用**: 测试脚本执行引擎

**关键文件**:
- `testcases/*.robot`: 测试用例文件
- `keywords/*.robot`: 可复用的关键字定义
- `libraries/*.py`: Python 自定义库
- `Common/Setups_And_Teardowns_iOS/`: 通用设置和清理

**执行流程**:
1. 读取 `.robot` 文件
2. 解析关键字和变量
3. 调用 AppiumLibrary 发送 HTTP 请求到 Appium
4. 等待响应并断言结果

**依赖库**:
```
robotframework==7.0.1
robotframework-appiumlibrary==2.0.0
Appium-Python-Client==3.2.1
```

### 2.2 Appium Server

**位置**: Mac 本地  
**监听端口**: 4723  
**作用**: WebDriver 协议转换层

**核心功能**:
1. **会话管理**:
   - 创建 Session（接收 capabilities）
   - 维护 Session 状态
   - 销毁 Session

2. **命令转发**:
   - 接收 WebDriver 标准命令（如 `POST /session/{id}/element`）
   - 转换为 Appium 内部格式
   - 转发给对应的驱动（xcuitest）

3. **设备管理**:
   - 通过 `usbmux` 查找 USB 连接的设备
   - 获取设备信息（iOS 版本、型号等）
   - 管理设备连接状态

**启动方式**:
```bash
appium --address 127.0.0.1 --port 4723
```

**关键配置** (来自 `configs/ios_capabilities.yaml`):
```yaml
platformName: "iOS"
automationName: "XCUITest"
udid: "00008110-00167DA1368B801E"  # 设备 UDID
webDriverAgentUrl: "http://10.30.26.147:8100"  # WDA 地址
usePrebuiltWDA: true  # 使用已启动的 WDA
```

### 2.3 WebDriverAgent (WDA)

**位置**: iPhone 设备上（通过 Xcode Test Runner）  
**HTTP 端口**: 8100  
**作用**: iOS 设备端实际执行层

**核心功能**:
1. **HTTP 服务器**:
   - 监听 8100 端口
   - 接收 Appium 转发的命令
   - 返回操作结果

2. **XCUITest 封装**:
   - 通过 XCUITest 框架访问 UI 元素
   - 执行点击、滑动、输入等操作
   - 获取元素属性（accessibility id、label 等）

3. **设备控制**:
   - 启动/关闭应用
   - 截图
   - 获取页面源码

**启动方式**:
```bash
cd /Users/kai/Desktop/iosAuto/WebDriverAgent
xcodebuild -project WebDriverAgent.xcodeproj \
           -scheme WebDriverAgentRunner \
           -destination "id=00008110-00167DA1368B801E" \
           test-without-building
```

**关键输出**:
```
ServerURLHere->http://10.30.26.147:8100<-ServerURLHere
```
这个 IP 地址需要配置到 `ios_capabilities.yaml` 的 `webDriverAgentUrl`。

## 三、项目目录结构

```
iosAuto/
├── app/                          # 应用文件
│   ├── LightWAN.ipa             # iOS 应用安装包
│   └── Payload/                 # 解压后的应用内容
│       └── LightWAN.app/
│           ├── Info.plist       # 应用配置（Bundle ID 等）
│           └── embedded.mobileprovision  # 签名文件
│
├── configs/                      # 配置文件
│   ├── ios_capabilities.yaml     # Appium 能力配置（核心）
│   ├── device_list.yaml         # 设备列表
│   └── env.yaml                 # 环境变量
│
├── testcases/                    # 测试用例
│   ├── test_lightwan_connect.robot
│   ├── test_login.robot
│   └── test_vpn_connect.robot
│
├── keywords/                     # 关键字定义
│   ├── AppKeywords.robot
│   ├── LoginKeywords.robot
│   ├── VPNKeywords.robot
│   └── SystemKeywords.py
│
├── Common/                       # 通用资源
│   ├── Keywords/                # 通用关键字
│   └── Setups_And_Teardowns_iOS/  # iOS 专用设置/清理
│       ├── Suite_Setup/
│       │   └── setup_services.robot  # 服务启动
│       └── Suite_Teardown/
│           └── teardown_services.robot  # 服务清理
│
├── libraries/                    # Python 库
│   └── yaml_loader.py           # YAML 配置加载器
│
├── scripts/                      # 启动脚本
│   ├── setup_services.sh        # 传统方式启动（后台进程）
│   ├── setup_services_pm2.sh     # PM2 方式启动（推荐）
│   ├── teardown_services.sh     # 停止服务
│   ├── teardown_services_pm2.sh # PM2 停止服务
│   └── ecosystem.config.js      # PM2 配置文件
│
├── WebDriverAgent/               # WDA 源码（项目本地）
│   ├── WebDriverAgent.xcodeproj
│   ├── WebDriverAgentRunner/    # Runner Target
│   └── WebDriverAgentLib/       # 核心库
│
├── resources/                    # 资源文件
│   ├── certs/                   # 证书
│   ├── provisioning/            # 描述文件
│   └── screenshots/             # 截图
│
├── docs/                         # 文档
│   ├── architecture_overview.md  # 本文档
│   └── appium_wda_startup_guide.md  # 启动指南
│
├── venv/                         # Python 虚拟环境
├── requirements.txt              # Python 依赖
└── README.md                     # 项目说明
```

## 四、配置文件详解

### 4.1 ios_capabilities.yaml（核心配置）

```yaml
platformName: "iOS"                    # 平台名称
automationName: "XCUITest"              # 自动化引擎（必须）
deviceName: "iPhone"                   # 设备名称（占位符）
udid: "00008110-00167DA1368B801E"      # 设备 UDID（必须，用于 Appium 查找设备）
platformVersion: "26.1"                 # iOS 版本（帮助识别设备）
bundleId: "com.LightWAN"               # 目标应用 Bundle ID

# 关键配置：WDA 连接
webDriverAgentUrl: "http://10.30.26.147:8100"  # WDA 的 IP:Port
usePrebuiltWDA: true                    # 使用已启动的 WDA（不自动启动）

# 应用行为
autoLaunch: false                       # 不自动启动 App（手动激活）
noReset: true                          # 不重置应用状态
newCommandTimeout: 300                  # 命令超时时间（秒）

# 设备管理
appium:useCoreDeviceManager: false      # 禁用新版设备管理（USB 连接时）
```

**关键配置说明**:

1. **webDriverAgentUrl**: 
   - WDA 启动后输出的 IP 地址
   - Appium 通过这个地址连接 WDA
   - 可以是 Wi-Fi IP（如 `10.30.26.147`）或 localhost（如果使用 iproxy）

2. **usePrebuiltWDA: true**:
   - 告诉 Appium "WDA 已经启动了，不要自己启动"
   - 如果设为 false，Appium 会尝试自己编译和启动 WDA（很慢）

3. **autoLaunch: false**:
   - 因为 USB 连接问题，Appium 无法自动安装/启动 App
   - 需要在测试用例中手动调用 `Activate Application`

### 4.2 设备连接方式

**USB 连接**（当前使用）:
- Appium 通过 `usbmux` 查找设备
- 需要 USB 线连接
- 稳定可靠

**Wi-Fi 连接**（实验性）:
- 设备需要先在 Xcode 中配对（"Connect via Network"）
- Appium 初始化阶段仍需要 USB（获取设备信息）
- WDA 通信可以通过 Wi-Fi（`webDriverAgentUrl` 使用 Wi-Fi IP）

## 五、数据流详解

### 5.1 测试用例执行流程

```
1. Robot Framework 读取测试用例
   testcases/test_lightwan_connect.robot
   │
   ├─ 加载配置: Load Yaml File → ios_capabilities.yaml
   │
   └─ 执行关键字: Open Application
      │
      ├─ AppiumLibrary 发送 HTTP POST /session
      │  Body: {capabilities: {...}}
      │
      └─ Appium Server 接收请求
         │
         ├─ 解析 capabilities
         │  ├─ 通过 usbmux 查找设备 (udid)
         │  ├─ 获取设备信息 (iOS 版本等)
         │  └─ 连接 WDA (webDriverAgentUrl)
         │
         └─ 返回 Session ID
            │
            └─ Robot 保存 Session，继续执行
```

### 5.2 元素操作流程

```
Robot: Click Element accessibility_id=连接
   │
   ├─ AppiumLibrary 发送 HTTP POST /session/{id}/element
   │  Body: {"using": "accessibility id", "value": "连接"}
   │
   └─ Appium Server 转发
      │
      └─ WDA 接收请求
         │
         ├─ 通过 XCUITest 查找元素
         │  XCUIApplication().descendants(matching: .button)
         │    .matching(identifier: "连接")
         │
         ├─ 找到元素，返回 element ID
         │
         └─ Appium 发送点击命令
            │
            └─ WDA 执行点击
               │
               └─ 返回成功
                  │
                  └─ Robot 继续执行下一步
```

### 5.3 服务启动流程

**方式一：手动启动（调试推荐）**

```
Terminal 1: appium --port 4723
   │
   └─ Appium Server 启动，监听 4723

Terminal 2: xcodebuild ... test-without-building
   │
   ├─ Xcode 编译 WebDriverAgentRunner（如果没编译过）
   ├─ 安装到设备
   ├─ 启动 Runner 进程
   └─ WDA HTTP 服务器启动（8100 端口）

Terminal 3: robot testcases/xxx.robot
   │
   └─ 连接已启动的服务
```

**方式二：PM2 自动启动（生产推荐）**

```
执行: ./scripts/setup_services_pm2.sh
   │
   ├─ pm2 start ecosystem.config.js
   │  ├─ 启动 appium-server
   │  └─ 启动 wda-runner
   │
   └─ 服务常驻后台
      │
      └─ robot -v MANUAL_SERVICES:True testcases/xxx.robot
         └─ 连接已启动的服务
```

## 六、关键技术点

### 6.1 为什么需要三个组件？

1. **Robot Framework**: 
   - 提供高级测试语言（.robot 文件）
   - 关键字驱动，易于维护
   - 支持数据驱动测试

2. **Appium Server**:
   - 标准化接口（WebDriver Protocol）
   - 支持多平台（iOS、Android）
   - 协议转换和会话管理

3. **WebDriverAgent**:
   - iOS 系统限制，必须通过 XCUITest 框架
   - 需要在设备上运行才能操作 UI
   - 提供 HTTP 接口供 Appium 调用

### 6.2 为什么 WDA 必须手动启动？

1. **编译和签名**:
   - WDA 需要 Xcode 编译
   - 需要开发者证书签名
   - 首次编译耗时 10-20 秒

2. **设备安装**:
   - 需要将 Runner 安装到设备
   - 需要设备信任证书
   - 可能弹出密码确认

3. **调试需求**:
   - 手动启动可以看到实时日志
   - 方便排查问题
   - 可以保持服务运行，快速迭代测试

### 6.3 为什么 Appium 需要 USB 连接？

1. **设备查找**:
   - Appium 通过 `usbmux` 查找设备
   - `usbmux` 只能看到 USB 连接的设备
   - 需要获取设备信息（iOS 版本、型号等）

2. **初始化阶段**:
   - 创建 Session 时需要设备信息
   - 验证设备连接状态
   - 虽然 WDA 可以通过 Wi-Fi，但 Appium 初始化需要 USB

3. **未来改进**:
   - Appium 2.x 正在支持 CoreDevice（支持 Wi-Fi）
   - 但目前还不完全稳定

### 6.4 元素定位策略

**支持的定位方式**:

1. **accessibility id**（推荐）:
   ```robot
   Click Element    accessibility_id=连接
   ```
   - 对应 iOS 的 `accessibilityIdentifier`
   - 最稳定，不受语言影响

2. **xpath**:
   ```robot
   Click Element    xpath=//XCUIElementTypeButton[@name="连接"]
   ```
   - 灵活但性能较差
   - 容易因 UI 变化失效

3. **class name**:
   ```robot
   Click Element    class=XCUIElementTypeButton
   ```
   - 按元素类型定位
   - 通常需要结合其他属性

**如何查看元素属性**:
```robot
# 在测试用例中添加
${page_source}=    Get Source
Log    ${page_source}    console=True
```

## 七、启动方式对比

### 7.1 传统方式（setup_services.sh）

**优点**:
- 简单直接
- 不需要额外工具

**缺点**:
- 进程管理困难
- 日志分散
- 崩溃后需要手动重启

**适用场景**: 临时测试、快速验证

### 7.2 PM2 方式（setup_services_pm2.sh）

**优点**:
- 进程自动管理
- 崩溃自动重启
- 日志集中管理
- 支持开机自启
- 可以监控资源使用

**缺点**:
- 需要安装 pm2
- 配置稍复杂

**适用场景**: 生产环境、长期运行、CI/CD

## 八、测试用例编写规范

### 8.1 基本结构

```robot
*** Settings ***
Library    AppiumLibrary
Library    ../libraries/yaml_loader.py
Resource   ../Common/Setups_And_Teardowns_iOS/Suite_Setup/setup_services.robot
Resource   ../Common/Setups_And_Teardowns_iOS/Suite_Teardown/teardown_services.robot

Suite Setup       Start Appium And WDA Services
Suite Teardown    Stop Appium And WDA Services

*** Test Cases ***
Test Case Name
    [Documentation]    测试用例说明
    # 加载配置
    &{CAPS}=    Load Yaml File    ${CURDIR}/../configs/ios_capabilities.yaml
    
    # 连接 Appium
    Open Application    http://127.0.0.1:4723    &{CAPS}
    
    # 激活应用
    Activate Application    com.LightWAN
    Sleep    3
    
    # 执行操作
    Click Element    accessibility_id=连接
    Sleep    3
    
    # 清理
    Close Application
```

### 8.2 关键字封装

**在 keywords/ 目录下创建可复用关键字**:

```robot
*** Keywords ***
Connect To VPN
    [Documentation]    连接到 VPN
    ${status}    ${value}=    Run Keyword And Ignore Error    Page Should Contain Element    accessibility_id=连接
    Run Keyword If    '${status}' == 'PASS'    Click Element    accessibility_id=连接
    ...    ELSE    Log    已连接，跳过     console=True
    Sleep    3
    Capture Page Screenshot
```

### 8.3 条件判断

```robot
# 检查元素是否存在
${status}    ${value}=    Run Keyword And Ignore Error    Page Should Contain Element    accessibility_id=连接
Run Keyword If    '${status}' == 'PASS'    Click Element    accessibility_id=连接
```

## 九、故障排查指南

### 9.1 Appium 无法启动

**症状**: `Connection refused` 错误

**排查步骤**:
1. 检查 Appium 是否运行: `lsof -i :4723`
2. 查看 Appium 日志: `pm2 logs appium-server` 或 `cat appium.log`
3. 检查端口是否被占用: `lsof -i :4723`
4. 确认 Appium 路径正确: `which appium`

### 9.2 WDA 无法启动

**症状**: 找不到设备或编译失败

**排查步骤**:
1. 检查设备连接: `xcrun devicectl list devices`
2. 检查证书配置: Xcode → Signing & Capabilities
3. 查看 WDA 日志: `pm2 logs wda-runner` 或 `cat wda.log`
4. 确认 UDID 正确: 与 `ios_capabilities.yaml` 中的一致

### 9.3 元素定位失败

**症状**: `Element not found` 错误

**排查步骤**:
1. 获取页面源码: 在测试中添加 `Get Source` 并打印
2. 检查 accessibility id: 确认元素确实有这个属性
3. 等待元素出现: 使用 `Wait Until Page Contains Element`
4. 截图查看: `Capture Page Screenshot`

### 9.4 应用无法启动

**症状**: `Activate Application` 失败

**排查步骤**:
1. 确认 Bundle ID: 与 `Info.plist` 中的 `CFBundleIdentifier` 一致
2. 检查应用是否安装: 在设备上手动确认
3. 检查设备是否解锁: 必须解锁才能操作
4. 尝试手动启动: 在设备上手动打开应用

## 十、最佳实践

### 10.1 服务管理

1. **开发阶段**: 使用手动启动，方便查看日志
2. **生产环境**: 使用 PM2，自动管理和重启
3. **CI/CD**: 使用自动化脚本，确保服务稳定

### 10.2 测试用例编写

1. **使用关键字封装**: 提高可维护性
2. **添加等待机制**: 避免因加载慢导致失败
3. **条件判断**: 处理不同状态（如已连接/未连接）
4. **截图保存**: 失败时自动截图，便于排查

### 10.3 配置管理

1. **使用 YAML**: 易于阅读和修改
2. **环境分离**: 不同环境使用不同配置
3. **敏感信息**: 不要提交密码、证书等到版本控制

### 10.4 性能优化

1. **复用 Session**: 一个 Suite 只创建一次 Session
2. **减少等待**: 使用智能等待而非固定 Sleep
3. **批量操作**: 合并多个操作减少网络请求

## 十一、扩展能力

### 11.1 多设备支持

修改 `configs/device_list.yaml`:
```yaml
devices:
  - name: "iPhone 13"
    udid: "00008110-00167DA1368B801E"
    wda_url: "http://10.30.26.147:8100"
  - name: "iPhone 14"
    udid: "00008120-00167DA1368B802F"
    wda_url: "http://10.30.26.148:8100"
```

### 11.2 并行测试

使用 Robot Framework 的并行执行:
```bash
pabot --processes 2 testcases/
```

### 11.3 报告生成

Robot Framework 自动生成:
- `report.html`: 测试报告
- `log.html`: 详细日志
- `output.xml`: XML 格式（用于 CI 集成）

## 十二、总结

### 核心要点

1. **三层架构**: Robot → Appium → WDA → iOS
2. **协议转换**: WebDriver Protocol → Appium → XCUITest
3. **设备连接**: USB（初始化）+ Wi-Fi（WDA 通信）
4. **服务管理**: 手动启动（调试）或 PM2（生产）

### 关键配置

- `webDriverAgentUrl`: WDA 的 IP 地址（最重要）
- `usePrebuiltWDA: true`: 使用已启动的 WDA
- `autoLaunch: false`: 手动激活应用
- `udid`: 设备标识（Appium 查找设备用）

### 常见问题

1. **服务启动失败**: 检查端口、路径、权限
2. **元素定位失败**: 检查 accessibility id、等待时间
3. **应用无法启动**: 检查 Bundle ID、设备解锁状态

### 下一步优化

1. 支持纯 Wi-Fi 连接（等待 Appium 完善）
2. 增加更多关键字封装
3. 集成 CI/CD 流程
4. 添加性能监控

