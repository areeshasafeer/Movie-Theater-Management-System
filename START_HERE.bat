@echo off
chcp 65001 >nul
title Movie Theater Management System
cd /d "%~dp0"
echo ==================================================
echo  Movie Theater Management System
echo  SQL Server Database + Web CRUD Interface
echo  Developed by: Areesha Safeer (Roll No. 36, IT 2nd Semester)
echo  Please wait, do not close this window.
echo ==================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run_all.ps1"
echo.
pause
