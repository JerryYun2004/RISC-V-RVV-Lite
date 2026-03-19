ENTRY(_start)

MEMORY
{
  RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 1M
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
   * Fixed planar benchmark buffers for NPIX = 10000.
   * Must match the 10000-pixel block in min_tb_planar_logscale.cpp
   * and min_tb_vec_planar_logscale.cpp.
   *
   * each plane = 10000 * 4 = 40000 bytes = 0x9C40
   */

  . = 0x00010000;
  .in_r (NOLOAD) : ALIGN(4) {
    *(.in_r)
  } > RAM

  . = 0x00020000;
  .in_g (NOLOAD) : ALIGN(4) {
    *(.in_g)
  } > RAM

  . = 0x00030000;
  .in_b (NOLOAD) : ALIGN(4) {
    *(.in_b)
  } > RAM

  . = 0x00040000;
  .out_luma32 (NOLOAD) : ALIGN(4) {
    *(.out_luma32)
  } > RAM

  . = ALIGN(8);
  _stack_top = ORIGIN(RAM) + LENGTH(RAM);

  ASSERT(SIZEOF(.in_r) <= 40000,       ".in_r exceeds 10000 x 4 bytes")
  ASSERT(SIZEOF(.in_g) <= 40000,       ".in_g exceeds 10000 x 4 bytes")
  ASSERT(SIZEOF(.in_b) <= 40000,       ".in_b exceeds 10000 x 4 bytes")
  ASSERT(SIZEOF(.out_luma32) <= 40000, ".out_luma32 exceeds 10000 x 4 bytes")
}
