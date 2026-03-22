cmake_minimum_required(VERSION 3.22)

project(
  axi_i2c
  LANGUAGES CXX
  VERSION 1.0.0
)

cmake_policy(PUSH)
cmake_policy(SET CMP0144 NEW)
find_package(verilator REQUIRED)
cmake_policy(POP)

option(CMAKE_EXPORT_COMPILE_COMMANDS ON)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

set(SIMULATOR_NAME "simulator")

set(3RD_PARTY_DIR "${CMAKE_CURRENT_SOURCE_DIR}/third_party")
set(I2C_DIR "${3RD_PARTY_DIR}/verilog-i2c")
set(SIM_DIR "${CMAKE_CURRENT_SOURCE_DIR}/sim")
set(RTL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/rtl")
set(TB_DIR "${CMAKE_CURRENT_SOURCE_DIR}/tb")

set(VERILATE_TOP_MODULE "i2c_master_axil_tb")
set(VERILATE_SOURCES
  "${TB_DIR}/i2c_master_axil_tb.v"
  "${I2C_DIR}/rtl/axis_fifo.v"
  "${I2C_DIR}/rtl/i2c_init.v"
  "${I2C_DIR}/rtl/i2c_master.v"
  "${I2C_DIR}/rtl/i2c_master_axil.v"
  "${I2C_DIR}/rtl/i2c_master_wbs_16.v"
  "${I2C_DIR}/rtl/i2c_master_wbs_8.v"
  "${I2C_DIR}/rtl/i2c_single_reg.v"
  "${I2C_DIR}/rtl/i2c_slave.v"
  "${I2C_DIR}/rtl/i2c_slave_axil_master.v"
  "${I2C_DIR}/rtl/i2c_slave_wbm.v"
)
set(VERILATE_INCLUDE_DIRS
  "${APB_I2C_DIR}"
)

set(
  SIM_CXX_SOURCES
  "${SIM_DIR}/main.cpp"
)
set(
  SIM_INCLUDE_DIRS
  "${WBI2C_DIR}/bench/cpp"
)

add_executable("${SIMULATOR_NAME}" ${SIM_CXX_SOURCES})
target_include_directories(
  "${SIMULATOR_NAME}"
  PRIVATE ${SIM_INCLUDE_DIRS}
)

verilate("${SIMULATOR_NAME}"
  SOURCES ${VERILATE_SOURCES}
  TOP_MODULE "${VERILATE_TOP_MODULE}"
  VERILATOR_ARGS
    "--timing"
    "--Wno-CASEINCOMPLETE"
    "--Wno-WIDTHTRUNC"
    "--Wno-WIDTHEXPAND"
    "--Wno-SELRANGE"
    "--Wno-IMPLICIT"
    "--Wno-PINMISSING"
    "--trace-vcd"
  INCLUDE_DIRS ${VERILATE_INCLUDE_DIRS}
)
