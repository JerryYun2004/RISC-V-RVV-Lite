ENTRY(_start)

MEMORY
{
  RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 128K
}

SECTIONS
{
  .text : {
    *(.text.init)
    *(.text*)
  } > RAM

  .rodata : {
    *(.rodata*)
  } > RAM

  .data : {
    *(.data*)
  } > RAM

  .bss (NOLOAD) : {
    *(.bss*)
    *(COMMON)
  } > RAM

  /*
   * Fixed planar benchmark buffers for NPIX = 1000.
   * Must match the 1000-pixel block in min_tb_planar_logscale.cpp
   * and min_tb_vec_planar_logscale.cpp.
   *
   * each plane = 1000 * 4 = 4000 bytes = 0xFA0
   */

  . = 0x00001000;
  .in_r (NOLOAD) : ALIGN(4) {
    *(.in_r)
  } > RAM

  . = 0x00003000;
  .in_g (NOLOAD) : ALIGN(4) {
    *(.in_g)
  } > RAM

  . = 0x00005000;
  .in_b (NOLOAD) : ALIGN(4) {
    *(.in_b)
  } > RAM

  . = 0x00007000;
  .out_luma32 (NOLOAD) : ALIGN(4) {
    *(.out_luma32)
  } > RAM

  . = ALIGN(8);
  _stack_top = ORIGIN(RAM) + LENGTH(RAM);

  ASSERT(SIZEOF(.in_r) <= 4000,       ".in_r exceeds 1000 x 4 bytes")
  ASSERT(SIZEOF(.in_g) <= 4000,       ".in_g exceeds 1000 x 4 bytes")
  ASSERT(SIZEOF(.in_b) <= 4000,       ".in_b exceeds 1000 x 4 bytes")
  ASSERT(SIZEOF(.out_luma32) <= 4000, ".out_luma32 exceeds 1000 x 4 bytes")
}
