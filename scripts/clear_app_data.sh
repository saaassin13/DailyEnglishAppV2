#!/bin/bash

# 清除模拟器上的App数据
# 用法: ./scripts/clear_app_data.sh

PACKAGE_NAME="com.dailyenglish.daily_english_app"

echo "清除 App 数据: $PACKAGE_NAME"

# 停止App
adb shell am force-stop $PACKAGE_NAME

# 清除数据
adb shell pm clear $PACKAGE_NAME

echo "已清除数据。请重新运行 flutter run 启动App。"
