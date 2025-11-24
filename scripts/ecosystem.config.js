// pm2 配置文件，用于管理 Appium 和 WDA 服务
module.exports = {
  apps: [
    {
      name: 'appium-server',
      script: '/Users/kai/.nvm/versions/node/v22.21.1/bin/appium',
      args: '--address 127.0.0.1 --port 4723',
      interpreter: 'none',
      instances: 1,
      autorestart: true,
      watch: false,
      max_memory_restart: '1G',
      error_file: './logs/appium-error.log',
      out_file: './logs/appium-out.log',
      log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
      merge_logs: true,
    },
    {
      name: 'wda-runner',
      // 使用 xcodebuild 启动 WDA
      script: 'xcodebuild',
      args: [
        '-project', 'WebDriverAgent.xcodeproj',
        '-scheme', 'WebDriverAgentRunner',
        '-destination', 'id=00008110-00167DA1368B801E',
        'test-without-building'
      ],
      cwd: '/Users/kai/Desktop/iosAuto/WebDriverAgent',
      interpreter: 'none',
      instances: 1,
      autorestart: true,
      watch: false,
      max_memory_restart: '2G',
      error_file: './logs/wda-error.log',
      out_file: './logs/wda-out.log',
      log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
      merge_logs: true,
    }
  ]
};

