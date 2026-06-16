@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ============================================================
REM  Four Official Tests - Print ALL registers and ALL memory
REM  Put this file in: C:\Users\Lenovo\Desktop\54
REM  Run in VSCode terminal:
REM      .\run_tests_54_print_all.bat
REM ============================================================

set "ROOT=%~dp0"
set "OUT=%ROOT%test_results"
set "SUM=%OUT%\四个测试完整寄存器内存输出.txt"

if not exist "%OUT%" mkdir "%OUT%"
if exist "%SUM%" del "%SUM%"

echo ============================================================>>"%SUM%"
echo 四个测试用例完整输出：全部寄存器 + 全部内存>>"%SUM%"
echo ROOT=%ROOT%>>"%SUM%"
echo OUT=%OUT%>>"%SUM%"
echo ============================================================>>"%SUM%"
echo.>>"%SUM%"

echo.
echo ============================================================
echo  Four Official Tests - Print ALL registers and ALL memory
echo  ROOT = %ROOT%
echo  OUT  = %OUT%
echo ============================================================
echo.

where iverilog >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Cannot find iverilog. Please install Icarus Verilog.
    pause
    exit /b 1
)

where vvp >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Cannot find vvp. Please install Icarus Verilog.
    pause
    exit /b 1
)

REM ============================================================
REM Compile and run single-cycle
REM ============================================================

echo [STEP] Compile Single-cycle CPU
cd /d "%ROOT%01_sccpu_modelsim"

iverilog -g2012 -I . -s sc_final_tb -o "%OUT%\sccpu_test.vvp" ^
    ctrl_encode_def.v alu.v ctrl.v dm.v EXT.v im.v NPC.v PC.v RF.v ^
    sccomp.v SCCPU.v tb/sc_final_tb.v > "%OUT%\compile_sc.txt" 2>&1

if errorlevel 1 (
    echo [FAIL] Single-cycle CPU compile failed.
    type "%OUT%\compile_sc.txt"
    pause
    exit /b 1
)

echo [PASS] Single-cycle CPU compile passed.

echo [TEST 1] Single-cycle CPU + Test_30_Instr.dat
vvp "%OUT%\sccpu_test.vvp" +IMEM=testcode/Test_30_Instr.dat +CYCLES=500 > "%OUT%\test1_sc_Test30.txt" 2>&1
echo [DONE] test1_sc_Test30.txt

echo [TEST 3] Single-cycle CPU + riscv_sidascsorting_sim.dat
vvp "%OUT%\sccpu_test.vvp" +IMEM=testcode/riscv_sidascsorting_sim.dat +CYCLES=5000 > "%OUT%\test3_sc_sort.txt" 2>&1
echo [DONE] test3_sc_sort.txt

REM ============================================================
REM Compile and run pipeline
REM ============================================================

echo [STEP] Compile Pipeline CPU
cd /d "%ROOT%02_plcpu_modelsim"

iverilog -g2012 -I . -s pl_final_tb -o "%OUT%\plcpu_test.vvp" ^
    ctrl_encode_def.v RF.v PC.v EXT.v NPC.v alu.v dm.v im.v ^
    pl_reg.v ctrl.v PLCPU.v plcomp.v tb/pl_final_tb.v > "%OUT%\compile_pl.txt" 2>&1

if errorlevel 1 (
    echo [FAIL] Pipeline CPU compile failed.
    type "%OUT%\compile_pl.txt"
    pause
    exit /b 1
)

echo [PASS] Pipeline CPU compile passed.

echo [TEST 2] Pipeline CPU + Test_30_Instr.dat
vvp "%OUT%\plcpu_test.vvp" +IMEM=testcode/Test_30_Instr.dat +CYCLES=800 > "%OUT%\test2_pl_Test30.txt" 2>&1
echo [DONE] test2_pl_Test30.txt

echo [TEST 4] Pipeline CPU + riscv_sidascsorting_sim.dat
vvp "%OUT%\plcpu_test.vvp" +IMEM=testcode/riscv_sidascsorting_sim.dat +CYCLES=8000 > "%OUT%\test4_pl_sort.txt" 2>&1
echo [DONE] test4_pl_sort.txt

REM ============================================================
REM Print all REG and MEM lines
REM ============================================================

echo.
echo ============================================================
echo  完整结果截图区域：从这里开始截图
echo  说明：下面会打印每个测试的全部 [REG] 和全部 [MEM]
echo ============================================================

call :print_all "%OUT%\test1_sc_Test30.txt" "测试1：单周期 CPU - Test_30_Instr.dat"
call :print_all "%OUT%\test2_pl_Test30.txt" "测试2：流水线 CPU - Test_30_Instr.dat"
call :print_all "%OUT%\test3_sc_sort.txt" "测试3：单周期 CPU - 学号排序"
call :print_all "%OUT%\test4_pl_sort.txt" "测试4：流水线 CPU - 学号排序"

echo ============================================================
echo  完整结果截图区域结束
echo ============================================================
echo.
echo 已生成完整汇总文件：
echo %SUM%
echo.
echo 四个原始日志在：
echo %OUT%
echo.
pause
exit /b


:print_header
echo.
echo ------------------------------------------------------------
echo %~1
echo ------------------------------------------------------------
echo.>>"%SUM%"
echo ------------------------------------------------------------>>"%SUM%"
echo %~1>>"%SUM%"
echo ------------------------------------------------------------>>"%SUM%"
exit /b


:print_all
set "LOG=%~1"
set "TITLE=%~2"
call :print_header "%TITLE%"

echo 结果文件：%LOG%
echo 结果文件：%LOG%>>"%SUM%"

findstr /I /C:"Errors: 0" "%LOG%" >nul 2>nul
if not errorlevel 1 (
    echo 状态：PASS，找到 Errors: 0
    echo 状态：PASS，找到 Errors: 0>>"%SUM%"
) else (
    findstr /I /C:"ERROR" "%LOG%" >nul 2>nul
    if not errorlevel 1 (
        echo 状态：FAIL，日志中出现 ERROR
        echo 状态：FAIL，日志中出现 ERROR>>"%SUM%"
    ) else (
        echo 状态：PASS-RUN，仿真结束且未发现 ERROR
        echo 状态：PASS-RUN，仿真结束且未发现 ERROR>>"%SUM%"
    )
)

echo.
echo [全部寄存器 REG]
echo [全部寄存器 REG]>>"%SUM%"
findstr /R /C:"^\[REG\] x[0-9][0-9]*=" "%LOG%"
findstr /R /C:"^\[REG\] x[0-9][0-9]*=" "%LOG%" >>"%SUM%"

echo.
echo [全部数据存储器 MEM]
echo [全部数据存储器 MEM]>>"%SUM%"
findstr /R /C:"^\[MEM\] m[0-9][0-9]*=" "%LOG%"
findstr /R /C:"^\[MEM\] m[0-9][0-9]*=" "%LOG%" >>"%SUM%"

echo.
echo [关键排序判断]
echo [关键排序判断]>>"%SUM%"
findstr /R /C:"^\[REG\] x15=" /C:"^\[REG\] x16=" /C:"^\[MEM\] m96=" /C:"^\[MEM\] m97=" "%LOG%"
findstr /R /C:"^\[REG\] x15=" /C:"^\[REG\] x16=" /C:"^\[MEM\] m96=" /C:"^\[MEM\] m97=" "%LOG%" >>"%SUM%"

exit /b
