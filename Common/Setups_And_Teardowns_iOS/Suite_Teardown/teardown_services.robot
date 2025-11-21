*** Settings ***
Library    Process
Library    AppiumLibrary
Library    BuiltIn

*** Keywords ***
Stop Appium And WDA Services
    [Documentation]    关闭 Appium 和 WDA 服务。
    ...    如果传入 MANUAL_SERVICES=True，则仅关闭 Session，不杀进程。
    
    Close Application
    
    ${manual_mode}=    Get Variable Value    ${MANUAL_SERVICES}    False
    
    Run Keyword If    '${manual_mode}' == 'True'    Log    [Teardown] Manual mode enabled. Keeping services alive.    console=True
    Return From Keyword If    '${manual_mode}' == 'True'
    
    Log    [Teardown] Stopping Appium and WDA automatically...    console=True
    ${script_path}=    Set Variable    ${CURDIR}/../../../../scripts/teardown_services.sh
    Run Process    /bin/bash    ${script_path}    stdout=DEVNULL    stderr=DEVNULL
