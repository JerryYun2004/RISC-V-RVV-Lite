ENTRY(_start)

MEMORY
{
  RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 32M
}

/*
 * Packed-planar layout for the packed RGB benchmark.
 *
 * Must match min_tb_vec_planar.cpp:
 *   R packed plane  @ 0x00100000
 *   G packed plane  @ 0x00500000
 *   B packed plane  @ 0x00900000
 *   Y output plane  @ 0x00D00000
 *
 * For NPIX = 1,000,000:
 *   NWORDS          = 250,000
 *   packed plane    = 250,000 * 4 = 1,000,000 bytes = 0x000F4240
 *   output plane    = 1,000,000 * 4 = 4,000,000 bytes = 0x003D0900
 */
SECTIONS
{
  /* Program image starts at 0. */
  . = ORIGIN(RAM);

  .text : ALIGN(4) {
    *(.text.init)
    *(.text*)
  } > RAM

  .rodata : ALIGN(4) {
    *(.rodata*)
  } > RAM

  .data : ALIGN(4) {
    *(.data*)
    *(.sdata*)
  } > RAM

  .bss (NOLOAD) : ALIGN(4) {
    *(.sbss*)
    *(.bss*)
    *(COMMON)
  } > RAM

  /* Fixed benchmark buffers at absolute addresses. */
  .in_r 0x00100000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.in_r))
  } > RAM

  .in_g 0x00500000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.in_g))
  } > RAM

  .in_b 0x00900000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.in_b))
  } > RAM

  .out_luma32 0x00D00000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.out_luma32))
  } > RAM

  . = ALIGN(16);
  _end = .;
  PROVIDE(end = .);

  _stack_top = ORIGIN(RAM) + LENGTH(RAM);

  ASSERT(SIZEOF(.text) + SIZEOF(.rodata) + SIZEOF(.data) + SIZEOF(.bss) <= 0x00100000,
         "Program image overlaps packed R plane at 0x00100000")
  ASSERT(SIZEOF(.in_r) <= 1000000, ".in_r exceeds packed size of 250000 x 4 bytes")
  ASSERT(SIZEOF(.in_g) <= 1000000, ".in_g exceeds packed size of 250000 x 4 bytes")
  ASSERT(SIZEOF(.in_b) <= 1000000, ".in_b exceeds packed size of 250000 x 4 bytes")
  ASSERT(SIZEOF(.out_luma32) <= 4000000, ".out_luma32 exceeds 1000000 x 4 bytes")
  ASSERT((ADDR(.in_r) + SIZEOF(.in_r)) <= ADDR(.in_g),
         ".in_r overlaps .in_g region")
  ASSERT((ADDR(.in_g) + SIZEOF(.in_g)) <= ADDR(.in_b),
         ".in_g overlaps .in_b region")
  ASSERT((ADDR(.in_b) + SIZEOF(.in_b)) <= ADDR(.out_luma32),
         ".in_b overlaps .out_luma32 region")
  ASSERT((ADDR(.out_luma32) + SIZEOF(.out_luma32)) <= (ORIGIN(RAM) + LENGTH(RAM)),
         ".out_luma32 exceeds RAM size")
}