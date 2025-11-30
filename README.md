# Element-Wise Multiplication (EWM) Block

This repository contains a **Verilog implementation** of an **Element-Wise Multiplication (EWM) block** for fixed-point signal processing. It multiplies pre-calculated FFT data with complex-valued filters (kernels) using a pipelined complex multiplier.

---

## 📁 Project Files

| File | Description |
|------|-------------|
| `ewm_block.v` | Top-level module: controls process, SRAM addresses, and FSM. |
| `fixed_point_complex_multiplier_16b_32b_out.v` | Complex multiplier module: performs $(A_r + jA_i) \times (B_r + jB_i)$ with 3-cycle latency. |
| `tb_ewm_block.v` | Testbench: simulates the EWM block using behavioral SRAM models. |

---

## ✨ Features

- **Fixed-Point Complex Multiplication:** 16-bit operands → 32-bit results.  
- **Pipelined:** 3-cycle latency for the complex multiplier.  
- **Sequential Processing:** Multiplies all FFT elements with all kernels.  
- **SRAM Interface:** Reads FFT and kernel data in 1 cycle.  
- **FSM Control:** Manages reading, waiting, multiplying, and output validation.  

---

## 🛠️ Key Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| `NUM_FILTERS_PARAM` | 6 | Number of complex kernels. |
| `KERNEL_VALUES_PARAM` | 16 | Complex values per kernel. |
| `CLK_PERIOD` | 10 ns | Clock period (100 MHz). |
| `FFT_SRAM_DEPTH` | 16 | FFT SRAM size. |
| `KERNEL_SRAM_DEPTH` | 96 | Kernel SRAM size (6 × 16). |
| `FFT_SRAM_DATA_WIDTH` | 32 | Width per complex value (real + imag). |
| `KERNEL_SRAM_DATA_WIDTH` | 32 | Width per complex value (real + imag). |

---

## 🚀 How It Works

The **FSM states**:

1. **IDLE:** Waits for start signal.  
2. **READ FFT:** Read FFT value from SRAM.  
3. **WAIT FFT:** Latch FFT data.  
4. **READ KERNEL:** Read kernel value from SRAM.  
5. **WAIT KERNEL:** Latch kernel data.  
6. **START MULT:** Begin complex multiplication.  
7. **WAIT MULT:** Wait for result (3 cycles).  
8. **OUTPUT:** Provide result, update indices, repeat or finish.

**Data format in SRAM:**

Data = { Imaginary[31:16], Real[15:0] } // 16-bit signed each


**Complex multiplication formula:**

For A = (Ar + jAi) and B = (Br + jBi):

- Real: Rr = Ar*Br - Ai*Bi  
- Imag: Ri = Ar*Bi + Ai*Br  

---

## 🧪 Simulation

The testbench:

- Generates 100 MHz clock and applies reset.  
- Initializes FFT and kernel SRAMs with known data.  
- Starts the EWM process and monitors outputs.  
- Verifies results against expected complex multiplication.  
- Confirms all 96 (6 × 16) results are processed correctly.
