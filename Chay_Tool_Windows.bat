@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo ============================================
echo   Tool Tong Hop Thi Sinh Sat Hach  v3.0
echo ============================================
set PYTHON=
for %%p in (python python3 py) do (
    if not defined PYTHON ( %%p --version >nul 2>&1 && set PYTHON=%%p )
)
if not defined PYTHON (
    echo [X] Khong co Python! Tai: https://www.python.org/downloads/
    pause & exit /b 1
)
echo [OK] %PYTHON%
%PYTHON% -c "import xlrd" >nul 2>&1 || ( echo [->] Cai xlrd... & %PYTHON% -m pip install xlrd --quiet )
%PYTHON% -c "import openpyxl" >nul 2>&1 || ( echo [->] Cai openpyxl... & %PYTHON% -m pip install openpyxl --quiet )
echo. & echo Khoi dong...
%PYTHON% tool_sat_hach.py
if errorlevel 1 ( echo [X] Gap loi. & pause )
