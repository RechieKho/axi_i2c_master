#include "Vi2c_master_axil_tb.h"
#include <verilated.h>
#include <verilated_vcd_c.h>
// This header is often needed to reach internal signals like 'clk'
#include "Vi2c_master_axil_tb___024root.h"

int main(int argc, char **argv) {
  Verilated::commandArgs(argc, argv);
  const std::unique_ptr<VerilatedContext> contextp{new VerilatedContext};

  Vi2c_master_axil_tb *top = new Vi2c_master_axil_tb{contextp.get()};

  // Setup Tracing
  contextp->traceEverOn(true);
  VerilatedVcdC *tfp = new VerilatedVcdC;
  top->trace(tfp, 99);
  tfp->open("waveform.vcd");

  // Initial Reset
  top->rootp->clk = 0;
  top->rootp->rst = 1;
  for (int i = 0; i < 10; i++) {
    contextp->timeInc(1);
    top->rootp->clk = !top->rootp->clk; // Toggle clock
    top->eval();
    tfp->dump(contextp->time());
  }
  top->rootp->rst = 0;

  // Main Simulation Loop
  while (!contextp->gotFinish() && contextp->time() < 100000) {
    contextp->timeInc(1);

    // --- THIS IS THE TICK ---
    top->rootp->clk = !top->rootp->clk;

    top->eval();
    tfp->dump(contextp->time());
  }

  tfp->close();
  delete top;
  return 0;
}
