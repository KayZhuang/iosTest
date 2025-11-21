*** Settings ***
Library    AppiumLibrary
Library    ../driver/ios_session.py

Suite Setup     Start App
Suite Teardown  Close Application

*** Keywords ***
Start App
    ${driver}=    Create IOS Driver    ../configs/ios_capabilities.yaml
    Set Appium Driver    ${driver}

*** Test Cases ***
Test Open App
    Sleep    3s
    Log    App launched successfully
