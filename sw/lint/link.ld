ENTRY(_start)

/*
 * Packed rgba2luma 10,000-pixel benchmark memory map.
 *
 * The benchmark uses fixed-address volatile data buffers:
 *   RGBA_IN_ADDR  = 0x00010000, size = 10000 * 4 = 0x00009c40 bytes
 *   LUMA_OUT_ADDR = 0x00020000, size = 10000 * 4 = 0x00009c40 bytes
 *
 * Normal program sections are kept away from 0x00010000..0x00029c3f so the
 * testbench-preloaded pixels and output buffer cannot be overwritten by .data,
 * .bss, rodata, or stack.
 */

MEMORY
{
  RAM_TEXT (rx)  : ORIGIN = 0x00000000, LENGTH = 64K
  RAM_DATA (rwx) : ORIGIN = 0x00030000, LENGTH = 832K
}

SECTIONS
{
  .text : {
    *(.text.init)
    *(.text*)
  } > RAM_TEXT

  .rodata : {
    *(.rodata*)
  } > RAM_TEXT

  .data : {
    *(.sdata*)
    *(.data*)
  } > RAM_DATA AT > RAM_TEXT

  .bss (NOLOAD) : {
    *(.sbss*)
    *(.bss*)
    *(COMMON)
  } > RAM_DATA

  . = ALIGN(8);
  _stack_top = ORIGIN(RAM_DATA) + LENGTH(RAM_DATA);
}
