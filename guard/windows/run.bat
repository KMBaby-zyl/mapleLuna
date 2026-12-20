@echo off
REM 一键安装依赖并启动 GUARD 监测
cd /d %~dp0\..\..
py -m pip install --upgrade pip
py -m pip install mss opencv-python pynput numpy
py guard\windows\guard_windows.py --key -
pause
