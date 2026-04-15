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

set(THIRD_PARTY_DIR "${CMAKE_CURRENT_SOURCE_DIR}/third_party")
set(I2C_DIR "${THIRD_PARTY_DIR}/verilog-i2c")
set(SIM_DIR "${CMAKE_CURRENT_SOURCE_DIR}/sim")
set(RTL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/rtl")
set(TB_DIR "${CMAKE_CURRENT_SOURCE_DIR}/tb")

set(VERILATE_TOP_MODULE "axi_i2c_master_tb")
set(VERILATE_SOURCES
  "${RTL_DIR}/i2c_master.sv"
  "${TB_DIR}/i2c_slave_echo.sv"
  "${TB_DIR}/i2c_master_tb.sv"
  "${RTL_DIR}/axi_i2c_pkg.sv"
  "${RTL_DIR}/axi_i2c_master.sv"
  "${TB_DIR}/axi_i2c_master_tb.sv"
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
    "--trace-vcd"
  INCLUDE_DIRS ${VERILATE_INCLUDE_DIRS}
  PREFIX Vtop
)
