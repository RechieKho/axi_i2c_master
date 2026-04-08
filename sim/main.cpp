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

  // Initial Reset
  top->clock = 0;
  top->reset = 1;
  for (int i = 0; i < 10; i++) {
    contextp->timeInc(1);
    top->clock = !top->clock; // Toggle clock
    top->eval();
    tfp->dump(contextp->time());
  }
  top->reset = 0;

  // Main Simulation Loop
  while (!contextp->gotFinish() && contextp->time() < 100000) {
    contextp->timeInc(1);

    // --- THIS IS THE TICK ---
    top->clock = !top->clock;

    top->eval();
    tfp->dump(contextp->time());
  }

  tfp->close();
  delete top;
  return 0;
}
