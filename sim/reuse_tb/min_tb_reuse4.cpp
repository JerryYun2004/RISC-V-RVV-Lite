#include "Vcve2_top.h"
#include "verilated.h"

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>

#ifndef DONE_MMIO_ADDR
#define DONE_MMIO_ADDR 0xFFFF0000u
#endif

#ifndef PERF_START_MMIO_ADDR
#define PERF_START_MMIO_ADDR 0xFFFF0004u
#endif

#ifndef PERF_END_MMIO_ADDR
#define PERF_END_MMIO_ADDR 0xFFFF0008u
#endif

#ifndef UART_MMIO_ADDR
#define UART_MMIO_ADDR 0x10000000u
#endif

static vluint64_t main_time = 0;
double sc_time_stamp() { return static_cast<double>(main_time); }

static constexpr uint32_t IMEM_BASE = 0x00000000u;
static constexpr uint32_t DMEM_BASE = 0x80000000u;

static constexpr uint32_t N_ELEMS   = 256u;
static constexpr uint32_t X_ADDR    = 0x00010000u;
static constexpr uint32_t Y0_ADDR   = 0x00011000u;
static constexpr uint32_t Y1_ADDR   = 0x00012000u;
static constexpr uint32_t Y2_ADDR   = 0x00013000u;
static constexpr uint32_t Y3_ADDR   = 0x00014000u;
static constexpr uint32_t COEFFS[4] = {3u, 5u, 7u, 11u};

static constexpr uint32_t IMEM_BYTES = 32 * 1024 * 1024;
static constexpr uint32_t DMEM_BYTES = 32 * 1024 * 1024;
static std::vector<uint8_t> imem(IMEM_BYTES, 0);
static std::vector<uint8_t> dmem(DMEM_BYTES, 0);

static std::vector<uint32_t> x_init(N_ELEMS, 0);
static std::vector<uint32_t> y0_init(N_ELEMS, 0);
static std::vector<uint32_t> y1_init(N_ELEMS, 0);
static std::vector<uint32_t> y2_init(N_ELEMS, 0);
static std::vector<uint32_t> y3_init(N_ELEMS, 0);
static std::vector<uint32_t> y0_golden(N_ELEMS, 0);
static std::vector<uint32_t> y1_golden(N_ELEMS, 0);
static std::vector<uint32_t> y2_golden(N_ELEMS, 0);
static std::vector<uint32_t> y3_golden(N_ELEMS, 0);

static inline bool imem_translate(uint32_t addr, uint32_t& off) {
  if (addr >= IMEM_BASE && addr < (IMEM_BASE + IMEM_BYTES)) {
    off = addr - IMEM_BASE;
    return true;
  }
  return false;
}

static inline uint32_t load_le_u32(const std::vector<uint8_t>& mem, uint32_t off) {
  if (off + 3u >= mem.size()) return 0;
  return (uint32_t)mem[off + 0u] |
         ((uint32_t)mem[off + 1u] << 8) |
         ((uint32_t)mem[off + 2u] << 16) |
         ((uint32_t)mem[off + 3u] << 24);
}

static inline void store_le_u32(std::vector<uint8_t>& mem, uint32_t off, uint32_t wdata, uint8_t be) {
  if (off + 3u >= mem.size()) return;
  for (int i = 0; i < 4; i++) {
    if (be & (1u << i)) {
      mem[off + (uint32_t)i] = (uint8_t)((wdata >> (8 * i)) & 0xFFu);
    }
  }
}

static inline bool dmem_translate(uint32_t addr, uint32_t& idx) {
  if (addr >= DMEM_BASE && addr < (DMEM_BASE + DMEM_BYTES)) {
    idx = addr - DMEM_BASE;
    return true;
  }
  return false;
}

static inline uint32_t data_load_u32(uint32_t addr) {
  uint32_t off = 0;
  if (addr < IMEM_BYTES && imem_translate(addr, off)) {
    return load_le_u32(imem, off);
  }
  if (dmem_translate(addr, off)) {
    return load_le_u32(dmem, off);
  }
  return 0;
}

static inline void data_store_u32(uint32_t addr, uint32_t wdata, uint8_t be) {
  uint32_t off = 0;
  if (addr < IMEM_BYTES && imem_translate(addr, off)) {
    store_le_u32(imem, off, wdata, be);
    return;
  }
  if (dmem_translate(addr, off)) {
    store_le_u32(dmem, off, wdata, be);
  }
}

static void build_vectors_and_golden(void) {
  for (uint32_t i = 0; i < N_ELEMS; ++i) {
    x_init[i]  = ((i * 13u) + 1u) & 0x3FFu;
    y0_init[i] = 1000u + ((i * 3u) & 0x1FFu);
    y1_init[i] = 2000u + ((i * 5u) & 0x1FFu);
    y2_init[i] = 3000u + ((i * 7u) & 0x1FFu);
    y3_init[i] = 4000u + ((i * 11u) & 0x1FFu);

    y0_golden[i] = y0_init[i] + COEFFS[0] * x_init[i];
    y1_golden[i] = y1_init[i] + COEFFS[1] * x_init[i];
    y2_golden[i] = y2_init[i] + COEFFS[2] * x_init[i];
    y3_golden[i] = y3_init[i] + COEFFS[3] * x_init[i];
  }
}

static void preload_reuse4_inputs(void) {
  build_vectors_and_golden();
  for (uint32_t i = 0; i < N_ELEMS; ++i) {
    data_store_u32(X_ADDR  + 4u * i, x_init[i],  0xFu);
    data_store_u32(Y0_ADDR + 4u * i, y0_init[i], 0xFu);
    data_store_u32(Y1_ADDR + 4u * i, y1_init[i], 0xFu);
    data_store_u32(Y2_ADDR + 4u * i, y2_init[i], 0xFu);
    data_store_u32(Y3_ADDR + 4u * i, y3_init[i], 0xFu);
  }

  std::cout << "[TB] Preloaded reuse4 benchmark: N=" << N_ELEMS
            << " X@0x"  << std::hex << std::setw(8) << std::setfill('0') << X_ADDR
            << " Y0@0x" << std::setw(8) << Y0_ADDR
            << " Y1@0x" << std::setw(8) << Y1_ADDR
            << " Y2@0x" << std::setw(8) << Y2_ADDR
            << " Y3@0x" << std::setw(8) << Y3_ADDR
            << std::dec << "\n";
}

static size_t load_objcopy_verilog_hex_bytes(const std::string& path,
                                             std::vector<uint8_t>& imem,
                                             std::vector<uint8_t>& dmem) {
  std::ifstream f(path);
  if (!f) return 0;

  std::string tok;
  uint32_t addr = 0;
  size_t written = 0;
  enum class Target { IMEM, DMEM, NONE } tgt = Target::IMEM;

  auto hex_to_u32 = [](const std::string& s) -> uint32_t {
    return (uint32_t)std::strtoul(s.c_str(), nullptr, 16);
  };

  while (f >> tok) {
    if (tok.empty()) continue;
    if (tok[0] == '@') {
      addr = hex_to_u32(tok.substr(1));
      uint32_t off = 0;
      if (imem_translate(addr, off)) {
        tgt = Target::IMEM;
        addr = off;
      } else if (dmem_translate(addr, off)) {
        tgt = Target::DMEM;
        addr = off;
      } else {
        tgt = Target::NONE;
      }
      continue;
    }

    uint32_t b = hex_to_u32(tok) & 0xFFu;
    if (tgt == Target::IMEM) {
      if (addr < imem.size()) { imem[addr] = (uint8_t)b; written++; }
    } else if (tgt == Target::DMEM) {
      if (addr < dmem.size()) { dmem[addr] = (uint8_t)b; written++; }
    }
    addr++;
  }
  return written;
}

static int check_outputs(void) {
  uint32_t mismatches = 0;
  uint64_t total_out = 0;
  uint64_t total_golden = 0;

  for (uint32_t i = 0; i < N_ELEMS; ++i) {
    const uint32_t got0 = data_load_u32(Y0_ADDR + 4u * i);
    const uint32_t got1 = data_load_u32(Y1_ADDR + 4u * i);
    const uint32_t got2 = data_load_u32(Y2_ADDR + 4u * i);
    const uint32_t got3 = data_load_u32(Y3_ADDR + 4u * i);

    total_out += (uint64_t)got0 + got1 + got2 + got3;
    total_golden += (uint64_t)y0_golden[i] + y1_golden[i] + y2_golden[i] + y3_golden[i];

    if (got0 != y0_golden[i]) {
      if (mismatches < 8) {
        std::cout << "[TB] MISMATCH Y0[" << i << "]: got=0x" << std::hex << got0
                  << " exp=0x" << y0_golden[i] << std::dec << "\n";
      }
      ++mismatches;
    }
    if (got1 != y1_golden[i]) {
      if (mismatches < 8) {
        std::cout << "[TB] MISMATCH Y1[" << i << "]: got=0x" << std::hex << got1
                  << " exp=0x" << y1_golden[i] << std::dec << "\n";
      }
      ++mismatches;
    }
    if (got2 != y2_golden[i]) {
      if (mismatches < 8) {
        std::cout << "[TB] MISMATCH Y2[" << i << "]: got=0x" << std::hex << got2
                  << " exp=0x" << y2_golden[i] << std::dec << "\n";
      }
      ++mismatches;
    }
    if (got3 != y3_golden[i]) {
      if (mismatches < 8) {
        std::cout << "[TB] MISMATCH Y3[" << i << "]: got=0x" << std::hex << got3
                  << " exp=0x" << y3_golden[i] << std::dec << "\n";
      }
      ++mismatches;
    }
  }

  std::cout << "[TB] Output total=0x" << std::hex << total_out
            << " Golden total=0x" << total_golden << std::dec << "\n";
  std::cout << "[TB] Output check: " << (mismatches ? "FAIL" : "PASS")
            << " (mismatches=" << mismatches << ")\n";
  return mismatches ? 1 : 0;
}

int main(int argc, char** argv) {
  Verilated::commandArgs(argc, argv);

  if (argc < 2) {
    std::cerr << "Usage: " << argv[0]
              << " <prog.hex> [--max-cycles N] [--print-every N] [--trace-if] [--trace-d]\n";
    return 1;
  }

  std::string hex_path = argv[1];
  uint64_t max_cycles = 100000;
  uint64_t print_every = 10000;
  bool trace_if = false;
  bool trace_d = false;

  for (int i = 2; i < argc; i++) {
    std::string a = argv[i];
    if (a == "--max-cycles" && (i + 1) < argc) {
      max_cycles = std::stoull(argv[++i]);
    } else if (a == "--print-every" && (i + 1) < argc) {
      print_every = std::stoull(argv[++i]);
    } else if (a == "--trace-if") {
      trace_if = true;
    } else if (a == "--trace-d") {
      trace_d = true;
    } else {
      std::cerr << "Unknown arg: " << a << "\n";
      return 1;
    }
  }

  imem.assign(IMEM_BYTES, 0);
  dmem.assign(DMEM_BYTES, 0);
  const size_t loaded = load_objcopy_verilog_hex_bytes(hex_path, imem, dmem);
  std::cout << "[TB] Loaded " << hex_path << " into IMEM (bytes=" << loaded << ")\n";
  preload_reuse4_inputs();

  Vcve2_top* dut = new Vcve2_top();
  dut->clk_i = 0;
  dut->rst_ni = 0;
  dut->fetch_enable_i = 0;
  dut->hart_id_i = 0;
  dut->boot_addr_i = 0x00000000;
  dut->instr_gnt_i = 0;
  dut->instr_rvalid_i = 0;
  dut->instr_rdata_i = 0;
  dut->instr_err_i = 0;
  dut->data_gnt_i = 0;
  dut->data_rvalid_i = 0;
  dut->data_rdata_i = 0;
  dut->data_err_i = 0;

  for (int i = 0; i < 10; i++) {
    dut->clk_i = 0; dut->eval(); main_time++;
    dut->clk_i = 1; dut->eval(); main_time++;
  }
  dut->rst_ni = 1;
  for (int i = 0; i < 5; i++) {
    dut->clk_i = 0; dut->eval(); main_time++;
    dut->clk_i = 1; dut->eval(); main_time++;
  }
  dut->fetch_enable_i = 1;
  std::cout << "[TB] Reset released, fetch_enable_i=1, starting simulation loop...\n";

  bool if_resp_due = false;
  uint32_t if_resp_addr = 0;
  bool d_resp_due = false;
  uint32_t d_resp_addr = 0;
  bool d_resp_is_write = false;
  uint64_t uart_chars = 0;
  bool done_seen = false;
  uint32_t done_value = 0;
  uint64_t done_cycle = 0;

  bool perf_start_seen = false;
  bool perf_end_seen = false;
  uint64_t perf_start_cycle = 0;
  uint64_t perf_end_cycle = 0;

  bool timed_out = true;

  for (uint64_t cyc = 0; cyc < max_cycles; cyc++) {
    dut->clk_i = 0;

    dut->instr_rvalid_i = if_resp_due ? 1 : 0;
    dut->instr_err_i = 0;
    uint32_t if_insn = 0;
    if (if_resp_due) {
      uint32_t off = 0;
      if (imem_translate(if_resp_addr, off)) if_insn = load_le_u32(imem, off);
      dut->instr_rdata_i = if_insn;
    } else {
      dut->instr_rdata_i = 0;
    }

    dut->data_rvalid_i = d_resp_due ? 1 : 0;
    dut->data_err_i = 0;
    uint32_t d_rdata = 0;
    if (d_resp_due) {
      d_rdata = d_resp_is_write ? 0 : data_load_u32(d_resp_addr);
      dut->data_rdata_i = d_rdata;
    } else {
      dut->data_rdata_i = 0;
    }

    dut->instr_gnt_i = if_resp_due ? 0 : 1;
    dut->data_gnt_i  = d_resp_due  ? 0 : 1;

    dut->eval();
    main_time++;

    if (trace_if && if_resp_due) {
      std::cout << "[IF] resp pc=0x" << std::hex << std::setw(8) << std::setfill('0')
                << if_resp_addr << " insn=0x" << std::setw(8) << if_insn << std::dec << "\n";
    }
    if (trace_d && d_resp_due) {
      std::cout << "[D ] resp  addr=0x" << std::hex << std::setw(8) << std::setfill('0')
                << d_resp_addr << " (" << (d_resp_is_write ? "WR" : "RD") << ") rdata=0x"
                << std::setw(8) << d_rdata << std::dec << "\n";
    }

    const bool if_fire = (dut->instr_req_o && dut->instr_gnt_i);
    const bool d_fire  = (dut->data_req_o  && dut->data_gnt_i);

    bool if_resp_due_next = false;
    uint32_t if_resp_addr_next = 0;
    bool d_resp_due_next = false;
    uint32_t d_resp_addr_next = 0;
    bool d_resp_is_write_next = false;

    if (if_fire) {
      if_resp_due_next = true;
      if_resp_addr_next = (uint32_t)dut->instr_addr_o;
      if (trace_if) {
        std::cout << "[IF] accept pc=0x" << std::hex << std::setw(8) << std::setfill('0')
                  << if_resp_addr_next << std::dec << "\n";
      }
    }

    if (d_fire) {
      const uint32_t addr = (uint32_t)dut->data_addr_o;
      const bool we = dut->data_we_o ? true : false;
      const uint32_t wdata = (uint32_t)dut->data_wdata_o;
      const uint8_t be = (uint8_t)dut->data_be_o;

      if (we) {
        if (addr == UART_MMIO_ADDR) {
          char c = (char)(wdata & 0xFFu);
          std::cout << c << std::flush;
          uart_chars++;
        } else if (addr == PERF_START_MMIO_ADDR) {
          perf_start_seen = true;
          perf_start_cycle = cyc;
        } else if (addr == PERF_END_MMIO_ADDR) {
          perf_end_seen = true;
          perf_end_cycle = cyc;
        } else if (addr == DONE_MMIO_ADDR) {
          done_seen = true;
          done_value = wdata;
          done_cycle = cyc;
        } else {
          data_store_u32(addr, wdata, be);
        }
      }

      d_resp_due_next = true;
      d_resp_addr_next = addr;
      d_resp_is_write_next = we;

      if (trace_d) {
        std::cout << "[D ] accept addr=0x" << std::hex << std::setw(8) << std::setfill('0')
                  << addr << " (" << (we ? "WR" : "RD") << ") wdata=0x" << std::setw(8) << wdata
                  << " be=0x" << std::setw(2) << (uint32_t)be << std::dec << "\n";
      }
    }

    if (print_every != 0 && ((cyc % print_every) == 0)) {
      std::cout << "[TB] cyc=" << std::dec << cyc
                << " instr_req=" << (int)dut->instr_req_o
                << " instr_addr=0x" << std::hex << std::setw(8) << std::setfill('0') << (uint32_t)dut->instr_addr_o
                << " instr_gnt=" << std::dec << (int)dut->instr_gnt_i
                << " instr_rvalid=" << (int)dut->instr_rvalid_i
                << " data_req=" << (int)dut->data_req_o
                << " data_we=" << (int)dut->data_we_o
                << " data_addr=0x" << std::hex << std::setw(8) << std::setfill('0') << (uint32_t)dut->data_addr_o
                << " data_gnt=" << std::dec << (int)dut->data_gnt_i
                << " data_rvalid=" << (int)dut->data_rvalid_i
                << " sleep=" << (int)dut->core_sleep_o
                << " uart_chars=" << uart_chars
                << std::dec << "\n";
    }

    dut->clk_i = 1;
    dut->eval();
    main_time++;

    if_resp_due = if_resp_due_next;
    if_resp_addr = if_resp_addr_next;
    d_resp_due = d_resp_due_next;
    d_resp_addr = d_resp_addr_next;
    d_resp_is_write = d_resp_is_write_next;

    if (done_seen && (cyc > (done_cycle + 4))) {
      std::cout << "[TB] DONE seen (addr=0x" << std::hex << DONE_MMIO_ADDR
                << ") value=0x" << std::setw(8) << std::setfill('0') << done_value
                << std::dec << " at cyc=" << done_cycle << "\n";
      timed_out = false;
      break;
    }
  }

  const int rc = check_outputs();

  if (perf_start_seen) {
    std::cout << "[TB] PERF_START seen at cyc=" << perf_start_cycle << "\n";
  }
  if (perf_end_seen) {
    std::cout << "[TB] PERF_END   seen at cyc=" << perf_end_cycle << "\n";
  }
  if (perf_start_seen && perf_end_seen && perf_end_cycle >= perf_start_cycle) {
    std::cout << "[TB] KERNEL_CYCLES=" << (perf_end_cycle - perf_start_cycle) << "\n";
  }

  if (timed_out) {
    std::cout << "[TB] ERROR: timeout or premature finish\n";
  }
  std::cout << "[TB] Finished\n";
  dut->final();
  delete dut;
  return timed_out ? 2 : rc;
}
