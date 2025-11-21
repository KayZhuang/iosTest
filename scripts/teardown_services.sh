#!/bin/bash

if [ -f .appium_pid ]; then
    APPIUM_PID=$(cat .appium_pid)
    if ps -p $APPIUM_PID > /dev/null; then
        echo "[Teardown] Stopping Appium Server (PID: $APPIUM_PID)..."
        kill $APPIUM_PID
    fi
    rm .appium_pid
fi

if [ -f .wda_pid ]; then
    WDA_PID=$(cat .wda_pid)
    if ps -p $WDA_PID > /dev/null; then
        echo "[Teardown] Stopping WDA (PID: $WDA_PID)..."
        kill $WDA_PID
    fi
    rm .wda_pid
fi

echo "[Teardown] Services stopped."

