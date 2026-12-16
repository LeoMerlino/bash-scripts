#!/bin/bash
if [ "$(cat /sys/devices/system/cpu/cpufreq/boost)" == "1" ]; then
    echo 0 | sudo tee /sys/devices/system/cpu/cpufreq/boost
    notify-send "CPU Boost Disabled"
else
    echo 1 | sudo tee /sys/devices/system/cpu/cpufreq/boost
    notify-send "CPU Boost Enabled"
fi
