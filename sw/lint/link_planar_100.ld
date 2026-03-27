ENTRY(_start)

MEMORY
{
  /*
   * Need enough RAM to hold fixed planar buffers at 0x00010000+
   * used by min_tb_vec_planar_logscale.cpp.
   *
   * Highest used address for NPIX=100:
   *   out_luma32 base 0x00013000 + 400 bytes = 0x00013190
   * so 128 KiB is sufficient.
   */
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

  /*
   * Fixed planar benchmark buffers for NPIX = 100.
   * Must match the 100-pixel block in min_tb_planar_logscale.cpp
   * and min_tb_vec_planar_logscale.cpp.
   *
   * each plane = 100 * 4 = 400 bytes = 0x190
   */
  .in_r 0x00010000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.in_r))
  } > RAM

  .in_g 0x00011000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.in_g))
  } > RAM

  .in_b 0x00012000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.in_b))
  } > RAM

  .out_luma32 0x00013000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.out_luma32))
  } > RAM

  .bss (NOLOAD) : ALIGN(4) {
    *(.bss*)
    *(COMMON)
  } > RAM

  . = ALIGN(8);
  _stack_top = ORIGIN(RAM) + LENGTH(RAM);

  ASSERT(SIZEOF(.in_r) <= 400,       ".in_r exceeds 100 x 4 bytes")
  ASSERT(SIZEOF(.in_g) <= 400,       ".in_g exceeds 100 x 4 bytes")
  ASSERT(SIZEOF(.in_b) <= 400,       ".in_b exceeds 100 x 4 bytes")
  ASSERT(SIZEOF(.out_luma32) <= 400, ".out_luma32 exceeds 100 x 4 bytes")
}