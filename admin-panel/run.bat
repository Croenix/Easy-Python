@echo off
setlocal
echo ==============================================================
echo   Compiling and Starting Easy Python Java Admin Server...
echo ==============================================================

if not exist "bin" mkdir "bin"

echo Compiling Java 17 source files...
javac -d bin src/com/easypython/admin/config/*.java src/com/easypython/admin/security/*.java src/com/easypython/admin/service/*.java src/com/easypython/admin/handlers/*.java src/com/easypython/admin/*.java

if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Compilation failed. Please check Java 17 installation.
    pause
    exit /b %ERRORLEVEL%
)

echo.
echo Starting Easy Python Admin Server on http://localhost:8085 ...
java -cp bin com.easypython.admin.AdminServer
pause
