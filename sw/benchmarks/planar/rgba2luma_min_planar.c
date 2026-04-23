#include <stdint.h>

extern void putchar_uart(char c);

static volatile uint32_t *const DONE_MMIO       = (volatile uint32_t *)0xFFFF0000u;
static volatile uint32_t *const PERF_START_MMIO = (volatile uint32_t *)0xFFFF0004u;
static volatile uint32_t *const PERF_END_MMIO   = (volatile uint32_t *)0xFFFF0008u;

static void print_u32_hex(uint32_t x) {
  const char *hex = "0123456789abcdef";
  for (int i = 7; i >= 0; --i) putchar_uart(hex[(x >> (i * 4)) & 0xF]);
}

static void print_str(const char *s) {
  while (*s) putchar_uart(*s++);
}

#define NPIX 1000000u
#define NWORDS (NPIX / 4u)

static uint32_t in_r_packed[NWORDS] __attribute__((section(".in_r")));
static uint32_t in_g_packed[NWORDS] __attribute__((section(".in_g")));
static uint32_t in_b_packed[NWORDS] __attribute__((section(".in_b")));
static uint32_t out_luma32[NPIX]    __attribute__((section(".out_luma32")));

static inline uint32_t rgb2luma_scalar_u32(uint32_t r, uint32_t g, uint32_t b) {
  r &= 0xFFu;
  g &= 0xFFu;
  b &= 0xFFu;
  return ((77u * r + 150u * g + 29u * b) >> 8) & 0xFFu;
}

int main(void) {
  *PERF_START_MMIO = 1u;
  for (uint32_t w = 0; w < NWORDS; ++w) {
    uint32_t rp = in_r_packed[w];
    uint32_t gp = in_g_packed[w];
    uint32_t bp = in_b_packed[w];

    out_luma32[4u*w + 0u] = rgb2luma_scalar_u32((rp >> 0),  (gp >> 0),  (bp >> 0));
    out_luma32[4u*w + 1u] = rgb2luma_scalar_u32((rp >> 8),  (gp >> 8),  (bp >> 8));
    out_luma32[4u*w + 2u] = rgb2luma_scalar_u32((rp >> 16), (gp >> 16), (bp >> 16));
    out_luma32[4u*w + 3u] = rgb2luma_scalar_u32((rp >> 24), (gp >> 24), (bp >> 24));
  }
  *PERF_END_MMIO = 1u;

  uint32_t sum = 0;
  for (uint32_t i = 0; i < NPIX; i++) sum += (out_luma32[i] & 0xFFu);

  print_str("[rgb2luma_scalar_planar_packed] sum=");
  print_u32_hex(sum);
  print_str("\n");

  *DONE_MMIO = sum;
  for (;;) {}
  return 0;
}
