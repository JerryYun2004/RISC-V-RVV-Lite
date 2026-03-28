ENTRY(_start)

MEMORY
{
  RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 32M
}

SECTIONS
{
  /* Code and ordinary data live at the bottom of RAM. */
  .text : ALIGN(4) {
    *(.text.init)
    *(.text*)
  } > RAM

  .rodata : ALIGN(4) {
    *(.rodata*)
  } > RAM

  .data : ALIGN(4) {
    *(.data*)
  } > RAM

  .bss (NOLOAD) : ALIGN(4) {
    *(.bss*)
    *(COMMON)
  } > RAM

  /*
   * Fixed planar benchmark buffers.
   * These addresses must match:
   *   rgba2luma_vec_test_planar.c
   *   min_tb_vec_planar.cpp
   *
   * NPIX = 1,000,000
   * one plane = 1,000,000 * 4 bytes = 4,000,000 bytes = 0x003D0900
   */

  .in_r      0x00100000 (NOLOAD) : ALIGN(4) { KEEP(*(.in_r)) } > RAM
  .in_g      0x00500000 (NOLOAD) : ALIGN(4) { KEEP(*(.in_g)) } > RAM
  .in_b      0x00900000 (NOLOAD) : ALIGN(4) { KEEP(*(.in_b)) } > RAM
  .out_luma32 0x00D00000 (NOLOAD) : ALIGN(4) { KEEP(*(.out_luma32)) } > RAM

  /* Top-of-RAM stack for bare-metal startup code. */
  _stack_top = ORIGIN(RAM) + LENGTH(RAM);

  ASSERT(ADDR(.in_r)      == 0x00100000, "in_r address mismatch")
  ASSERT(ADDR(.in_g)      == 0x00500000, "in_g address mismatch")
  ASSERT(ADDR(.in_b)      == 0x00900000, "in_b address mismatch")
  ASSERT(ADDR(.out_luma32)== 0x00D00000, "out_luma32 address mismatch")

  ASSERT(SIZEOF(.in_r)       <= 0x003D0900, ".in_r exceeds 1000000 x 4 bytes")
  ASSERT(SIZEOF(.in_g)       <= 0x003D0900, ".in_g exceeds 1000000 x 4 bytes")
  ASSERT(SIZEOF(.in_b)       <= 0x003D0900, ".in_b exceeds 1000000 x 4 bytes")
  ASSERT(SIZEOF(.out_luma32) <= 0x003D0900, ".out_luma32 exceeds 1000000 x 4 bytes")
}
