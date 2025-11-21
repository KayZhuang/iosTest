import yaml
from appium import webdriver

def create_ios_driver(config_path="configs/ios_capabilities.yaml"):
    with open(config_path, "r") as f:
        caps = yaml.safe_load(f)

    appium_server_url = "http://127.0.0.1:4723/wd/hub"
    driver = webdriver.Remote(appium_server_url, caps)
    return driver


# 用于 Robot Framework
def Create_IOS_Driver(config_path="configs/ios_capabilities.yaml"):
    return create_ios_driver(config_path)
