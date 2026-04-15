#include "Vtop.h"
#include <verilated.h>
#include <verilated_vcd_c.h>

int main(int argc, char **argv) {
  Verilated::commandArgs(argc, argv);
  const std::unique_ptr<VerilatedContext> contextp{new VerilatedContext};

  Vtop *top = new Vtop{contextp.get()};

  // Setup Tracing
  contextp->traceEverOn(true);
  VerilatedVcdC *tfp = new VerilatedVcdC;
  top->trace(tfp, 99);
  tfp->open("waveform.vcd");

  top->clk = 0;
  top->rst = 1;
  for (int i = 0; i < 10; i++) {
    contextp->timeInc(1);
    top->clk = !top->clk; // Toggle clk
    top->eval();
    tfp->dump(contextp->time());
  }
  top->rst = 0;

  // Main Simulation Loop
  while (!contextp->gotFinish() && contextp->time() < 100000) {
    contextp->timeInc(1);

    // --- THIS IS THE TICK ---
    top->clk = !top->clk;

    top->eval();
    tfp->dump(contextp->time());
  }

  tfp->close();
  delete top;
  return 0;
}
