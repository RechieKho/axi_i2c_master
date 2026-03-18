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

set(SIM_DIR "${CMAKE_CURRENT_SOURCE_DIR}/sim")
set(RTL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/rtl")
set(TB_DIR "${CMAKE_CURRENT_SOURCE_DIR}/tb")

set(VERILATE_TOP_MODULE "main")
set(VERILATE_SOURCES
  "${TB_DIR}/main.sv"
)

set(
  SIM_CXX_SOURCES
  "${SIM_DIR}/main.cpp"
)

add_executable("${SIMULATOR_NAME}" ${SIM_CXX_SOURCES})
verilate("${SIMULATOR_NAME}"
  SOURCES ${VERILATE_SOURCES}
  TOP_MODULE "${VERILATE_TOP_MODULE}"
)

