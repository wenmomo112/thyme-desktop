@echo off
chcp 65001 >nul
title thyme Sunshine
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0thyme-sunshine-connect.ps1"