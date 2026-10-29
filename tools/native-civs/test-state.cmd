@echo off
setlocal
set "VS90COMNTOOLS=C:\Program Files (x86)\Microsoft Visual Studio 9.0\Common7\Tools\"
call "C:\Program Files (x86)\Microsoft Visual Studio 9.0\VC\bin\vcvars32.bat"
if errorlevel 1 exit /b 1
if not exist "%~dp0local" mkdir "%~dp0local"
cl.exe /nologo /EHsc /MT "%~dp0test-state.cpp" /Fo"%~dp0local\test-state.obj" /Fe"%~dp0local\test-state.exe"
if errorlevel 1 exit /b 1
"%~dp0local\test-state.exe"
