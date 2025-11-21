*** Settings ***
Library    Process
Library    BuiltIn

*** Keywords ***
Start Appium And WDA Services
    [Documentation]    后台启动 Appium 和 WDA 服务。
    ...    如果传入 MANUAL_SERVICES=True，则跳过启动（适用于调试）。
    
    # 默认值为 False，即自动启动
    ${manual_mode}=    Get Variable Value    ${MANUAL_SERVICES}    False
    
    Run Keyword If    '${manual_mode}' == 'True'    Log    [Setup] Manual mode enabled. Skipping service startup.    console=True
    Return From Keyword If    '${manual_mode}' == 'True'
    
    Log    [Setup] Starting Appium and WDA automatically...    console=True
    ${script_path}=    Set Variable    ${CURDIR}/../../../../scripts/setup_services.sh
    Run Process    /bin/bash    ${script_path}    stdout=DEVNULL    stderr=DEVNULL
    
    Log    [Setup] Waiting for Appium port 4723 to be ready...    console=True
    Wait Until Keyword Succeeds    30x    2s    Check Appium Port
    Log    [Setup] Appium is ready!    console=True

Check Appium Port
    [Documentation]    检查 127.0.0.1:4723 是否开放
    ${result}=    Run Process    nc    -z    127.0.0.1    4723
    Should Be Equal As Integers    ${result.rc}    0    msg=Appium port is not ready yet
