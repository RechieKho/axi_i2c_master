#include "Vmain.h"
#include "verilated.h"

int main(int argc, char **argv) {
  // Create a Verilated context
  VerilatedContext *contextp = new VerilatedContext;
  contextp->commandArgs(argc, argv);

  // Instantiate the top-level module
  Vmain *top = new Vmain{contextp};

  // Run simulation until $finish is called
  while (!contextp->gotFinish()) {
    top->eval();
  }

  // Cleanup
  delete top;
  delete contextp;
  return 0;
}
