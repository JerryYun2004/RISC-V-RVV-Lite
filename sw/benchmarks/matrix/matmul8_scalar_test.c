#include <stdint.h>

extern void putchar_uart(char c);

#define MAT_N 8

static volatile uint32_t *const DONE_MMIO       = (volatile uint32_t *)0xFFFF0000u;
static volatile uint32_t *const PERF_START_MMIO = (volatile uint32_t *)0xFFFF0004u;
static volatile uint32_t *const PERF_END_MMIO   = (volatile uint32_t *)0xFFFF0008u;

static uint32_t mat_a[MAT_N * MAT_N]   __attribute__((section(".mat_a")));
static uint32_t mat_bt[MAT_N * MAT_N]  __attribute__((section(".mat_bt")));
static uint32_t mat_c[MAT_N * MAT_N]   __attribute__((section(".mat_c")));

static void print_u32_hex(uint32_t x) {
  const char *hex = "0123456789abcdef";
  for (int i = 7; i >= 0; --i) putchar_uart(hex[(x >> (i * 4)) & 0xF]);
}

static void print_str(const char *s) {
  while (*s) putchar_uart(*s++);
}

int main(void) {
  *PERF_START_MMIO = 1u;

  for (int i = 0; i < MAT_N; ++i) {
    for (int j = 0; j < MAT_N; ++j) {
      uint32_t sum = 0;
      for (int k = 0; k < MAT_N; ++k) {
        sum += mat_a[i * MAT_N + k] * mat_bt[j * MAT_N + k];
      }
      mat_c[i * MAT_N + j] = sum;
    }
  }

  *PERF_END_MMIO = 1u;

  uint32_t total = 0;
  uint32_t diag  = 0;
  for (int i = 0; i < MAT_N; ++i) {
    for (int j = 0; j < MAT_N; ++j) {
      uint32_t v = mat_c[i * MAT_N + j];
      total += v;
      if (i == j) diag += v;
    }
  }

  print_str("[matmul8_scalar] total=");
  print_u32_hex(total);
  print_str(" diag=");
  print_u32_hex(diag);
  print_str("\n");

  *DONE_MMIO = total;
  for (;;) {}

  return 0;
}
