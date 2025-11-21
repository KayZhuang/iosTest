*** Settings ***
Library    AppiumLibrary
Library    ../libraries/yaml_loader.py
Resource   ../Common/Setups_And_Teardowns_iOS/Suite_Setup/setup_services.robot
Resource   ../Common/Setups_And_Teardowns_iOS/Suite_Teardown/teardown_services.robot

#Suite Setup       Start Appium And WDA Services
#Suite Teardown    Stop Appium And WDA Services

*** Test Cases ***
Open LightWAN And Connect
    [Documentation]    启动 LightWAN iOS App，并点击“连接”
    &{CAPS}=    Load Yaml File    ${CURDIR}/../configs/ios_capabilities.yaml
    Log To Console    CAPS → ${CAPS}

    Open Application    http://127.0.0.1:4723    &{CAPS}
    
    # 手动激活 App，因为 autoLaunch=false
    Activate Application    com.LightWAN
    Sleep    3

    # 判断是否已连接：如果显示"断开"说明已连接，直接返回成功；否则点击"连接"
    ${status}    ${value}=    Run Keyword And Ignore Error    Page Should Contain Element    accessibility_id=连接
    
    Run Keyword If    '${status}' == 'PASS'    Click Element    accessibility_id=连接
    ...    ELSE    Log    应用已自动连接，显示"断开"按钮，跳过点击操作    console=True
    
    # 无论是否点击，都截图并等待
    Capture Page Screenshot
    Sleep    3

    Close Application
