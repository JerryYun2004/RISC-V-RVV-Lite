#include <stdint.h>

#define N 256u
#define DONE_MMIO_ADDR       0xFFFF0000u
#define PERF_START_MMIO_ADDR 0xFFFF0004u
#define PERF_END_MMIO_ADDR   0xFFFF0008u

__attribute__((section(".x_in")))  volatile uint32_t x_in[N];
__attribute__((section(".y0_in"))) volatile uint32_t y0_in[N];
__attribute__((section(".y1_in"))) volatile uint32_t y1_in[N];
__attribute__((section(".y2_in"))) volatile uint32_t y2_in[N];
__attribute__((section(".y3_in"))) volatile uint32_t y3_in[N];

static const uint32_t coeffs[4] = {3u, 5u, 7u, 11u};

volatile uint32_t checksum_total;
volatile uint32_t checksum_diag;

extern void reuse4_vec(volatile uint32_t *x,
                       volatile uint32_t *y0,
                       volatile uint32_t *y1,
                       volatile uint32_t *y2,
                       volatile uint32_t *y3,
                       uint32_t n,
                       const uint32_t *coeffs);

int main(void) {
  *(volatile uint32_t *)PERF_START_MMIO_ADDR = 1u;

  reuse4_vec(x_in, y0_in, y1_in, y2_in, y3_in, N, coeffs);

  *(volatile uint32_t *)PERF_END_MMIO_ADDR = 1u;

  uint32_t total = 0;
  uint32_t diag = 0;
  for (uint32_t i = 0; i < N; ++i) {
    total += y0_in[i] + y1_in[i] + y2_in[i] + y3_in[i];
    diag += y0_in[i] + y1_in[(i + 1u) & (N - 1u)] +
            y2_in[(i + 2u) & (N - 1u)] + y3_in[(i + 3u) & (N - 1u)];
  }
  checksum_total = total;
  checksum_diag = diag;

  *(volatile uint32_t *)DONE_MMIO_ADDR = 1u;
  while (1) { }
  return 0;
}
