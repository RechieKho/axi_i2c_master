#include "Vmain.h"
#include "i2csim.h"
#include "verilated.h"
#include "verilated_vcd_c.h"
#include <cstdio>
#include <iostream>

int main(int argc, char **argv) {
  // Create a Verilated context
  VerilatedContext *contextp = new VerilatedContext;
  contextp->commandArgs(argc, argv);

  // Instantiate the top-level module
  Vmain *top = new Vmain{contextp};
  VerilatedVcdC *tfp = new VerilatedVcdC;

  auto tick = [top, contextp] {
    top->eval();
    contextp->timeInc(1);
  };

  // Disappointment arrised from the lack of time.

  // I2CSIMSLAVE slave(0x50);

  // top->S_AXI_AWADDR = 0x50;
  // top->S_AXI_WDATA = 0xDEADBEEF;
  // top->S_AXI_WSTRB = 0xFF;

  // top->S_AXI_AWVALID = 1;
  // top->S_AXI_WVALID = 1;

  // top->S_AXI_ACLK = 1;

  // vluint64_t simtime = 0;

  // while (!contextp->gotFinish()) {
  //   // 1. Evaluate logic at the current time
  //   top->S_AXI_ACLK = 0;
  //   top->eval();
  //   tfp->dump(simtime++);
  //   top->S_AXI_ACLK = 1;
  //   top->eval();
  //   tfp->dump(simtime++);

  //  std::cout << "SCL: " << bool(top->S_SCL_PAD_O)
  //            << "SDA: " << bool(top->S_SDA_PAD_O) << std::endl;
  //}

  // Cleanup
  delete tfp;
  delete top;
  delete contextp;
  return 0;
}
