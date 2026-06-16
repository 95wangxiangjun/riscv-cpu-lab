# 计算机设计实践实验代码

本仓库为计算机设计实践实验代码，主要完成了单周期 CPU、流水线 CPU 的指令扩展、仿真测试，以及单周期 CPU 的 Vivado 下板验证。

本实验使用的学号数据为：

```text
原始学号：02181147
排序结果：01112478
```

开发板显示逻辑为：

```text
SW8 = 0：显示原始学号 02181147
SW8 = 1：显示排序结果 01112478
```

---

## 一、目录结构

```text
计算机设计实验
├─ 01_sccpu_modelsim
│  ├─ 单周期 CPU 源码
│  ├─ tb/sc_final_tb.v
│  ├─ testcode
│  ├─ run_Test30.do
│  └─ run_sort.do
│
├─ 02_plcpu_modelsim
│  ├─ 流水线 CPU 源码
│  ├─ tb/pl_final_tb.v
│  ├─ testcode
│  ├─ run_Test30.do
│  └─ run_sort.do
│
├─ 03_sccpu_vivado
│  ├─ Vivado 下板工程
│  ├─ source
│  ├─ constraints
│  └─ rebuild_vivado_project.tcl
│
├─ run_tests_54_print_all.bat
└─ README.md
```

---

## 二、实现内容

### 1. 单周期 CPU

单周期 CPU 支持 30 条 RV32I 指令，包括：

```text
add, sub, xor, or, and,
sll, srl, sra,
slt, sltu,
addi, xori, ori, andi,
slli, srli, srai,
slti, sltiu,
lw, sw,
beq, bne, blt, bge, bltu, bgeu,
lui, jal, jalr
```

主要修改文件包括：

```text
01_sccpu_modelsim/alu.v
01_sccpu_modelsim/ctrl.v
01_sccpu_modelsim/EXT.v
01_sccpu_modelsim/NPC.v
01_sccpu_modelsim/SCCPU.v
01_sccpu_modelsim/RF.v
```

单周期 CPU 中，一条指令在一个周期内完成取指、译码、读寄存器、ALU 运算、访存、写回以及 PC 更新。

---

### 2. 流水线 CPU

流水线 CPU 按照五级流水线实现：

```text
IF  ：取指
ID  ：译码、读寄存器
EX  ：ALU 运算、分支判断
MEM ：数据存储器访问
WB  ：写回寄存器
```

流水线中增加了以下段寄存器：

```text
IF/ID
ID/EX
EX/MEM
MEM/WB
```

主要修改文件包括：

```text
02_plcpu_modelsim/PLCPU.v
02_plcpu_modelsim/pl_reg.v
02_plcpu_modelsim/PC.v
02_plcpu_modelsim/alu.v
02_plcpu_modelsim/ctrl.v
02_plcpu_modelsim/EXT.v
02_plcpu_modelsim/NPC.v
```

流水线冲突处理方式：

```text
RAW 数据冲突：通过 EX/MEM 和 MEM/WB 到 EX 阶段的数据前递解决。
load-use 冲突：通过暂停 PC、保持 IF/ID、清空 ID/EX 插入 bubble 解决。
控制冲突：分支或跳转成立后，通过 flush 清空错误路径指令。
store 数据相关：对 sw 写入数据进行转发，避免写入旧值。
```

---

## 三、仿真测试说明

本实验包含四个主要测试：

```text
测试1：单周期 CPU + Test_30_Instr.dat
测试2：流水线 CPU + Test_30_Instr.dat
测试3：单周期 CPU + riscv_sidascsorting_sim.dat
测试4：流水线 CPU + riscv_sidascsorting_sim.dat
```

其中 `Test_30_Instr.dat` 用于检查 30 条指令是否实现正确，学号排序程序用于检查循环、分支、跳转、访存、子程序调用以及流水线相关处理是否正确。

---

## 四、使用 VSCode / Icarus Verilog 运行

如果使用 VSCode 终端运行，需要先安装 Icarus Verilog，并确认以下命令可用：

```powershell
iverilog -V
vvp -V
```

在仓库根目录下运行：

```powershell
.\run_tests_54_print_all.bat
```

运行后会自动完成：

```text
单周期 CPU 编译
单周期 Test_30_Instr 测试
单周期学号排序测试
流水线 CPU 编译
流水线 Test_30_Instr 测试
流水线学号排序测试
```

测试输出会保存在：

```text
test_results
```

其中包含：

```text
test1_sc_Test30.txt
test2_pl_Test30.txt
test3_sc_sort.txt
test4_pl_sort.txt
四个测试完整寄存器内存输出.txt
```

---

## 五、关键正确结果

学号排序测试的关键结果应为：

```text
[REG] x16=02181147
[REG] x15=01112478
```

或在数据存储器中显示为：

```text
[MEM] m96=02181147
[MEM] m97=01112478
```

其中：

```text
x16 / m96：保存原始学号 02181147
x15 / m97：保存排序结果 01112478
```

如果以上结果正确，说明学号排序程序执行正确。

---

## 六、ModelSim 运行方法

### 1. 单周期 CPU

进入单周期目录：

```tcl
cd {01_sccpu_modelsim}
```

运行 30 条指令测试：

```tcl
do run_Test30.do
```

运行学号排序测试：

```tcl
quit -sim
do run_sort.do
```

### 2. 流水线 CPU

进入流水线目录：

```tcl
cd {02_plcpu_modelsim}
```

运行 30 条指令测试：

```tcl
do run_Test30.do
```

运行学号排序测试：

```tcl
quit -sim
do run_sort.do
```

---

## 七、Vivado 下板说明

Vivado 下板工程位于：

```text
03_sccpu_vivado
```

主要源码位于：

```text
03_sccpu_vivado/source
```

约束文件位于：

```text
03_sccpu_vivado/source/constraints/Nexys4DDR_CPU.xdc
```

如需重新生成 Vivado 工程，可在 Vivado Tcl Console 中进入 `03_sccpu_vivado` 目录后执行：

```tcl
source rebuild_vivado_project.tcl
```

下板验证时，通过 SW8 选择显示内容：

```text
SW8 = 0：显示原始学号 02181147
SW8 = 1：显示排序结果 01112478
```

---

## 八、关键代码说明

### 1. 运算指令 add

以 `add x3, x1, x2` 为例，该指令属于 R-type 指令。CPU 从指令中取出 `rs1=x1`、`rs2=x2`、`rd=x3`。控制器根据 `opcode/funct3/funct7` 判断为 `add` 指令，设置：

```text
RegWrite = 1
MemWrite = 0
ALUSrc = 0
WDSel = ALU
```

执行时，寄存器堆读出 `x1` 和 `x2`，ALU 执行加法运算，结果通过写回通路写入 `x3`，PC 更新为 `PC + 4`。

---

### 2. 分支指令 bne

以 `bne x5, x7, label` 为例，该指令属于 B-type 条件分支指令。控制器根据 `opcode=1100011` 和 `funct3=001` 判断为 `bne`。寄存器堆读出 `x5` 和 `x7` 后送入 ALU 进行比较。

当 `x5 != x7` 时，分支条件成立，下一条 PC 选择：

```text
PC = 当前 PC + B-type 立即数
```

当 `x5 == x7` 时，分支不成立，PC 继续顺序执行：

```text
PC = PC + 4
```

在流水线 CPU 中，如果分支成立，需要清空已经取入的错误路径指令，避免错误指令继续执行。

---

## 九、说明

本仓库中的 `work`、`vsim.wlf`、Vivado 生成目录等文件属于仿真或综合过程产生的中间文件，不影响源码查看。老师如果主要检查代码实现，可重点查看：

```text
01_sccpu_modelsim
02_plcpu_modelsim
03_sccpu_vivado/source
```

主要测试入口为：

```text
run_tests_54_print_all.bat
```
