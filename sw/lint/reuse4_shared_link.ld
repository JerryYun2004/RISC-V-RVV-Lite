ENTRY(_start)

MEMORY
{
  /*
   * Fixed data layout for the reuse4 benchmark testbench.
   * Highest fixed address used:
   *   Y3 base 0x00014000 + 256*4 bytes = 0x00014400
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

  .x_in 0x00010000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.x_in))
  } > RAM

  .y0_in 0x00011000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.y0_in))
  } > RAM

  .y1_in 0x00012000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.y1_in))
  } > RAM

  .y2_in 0x00013000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.y2_in))
  } > RAM

  .y3_in 0x00014000 (NOLOAD) : ALIGN(4) {
    KEEP(*(.y3_in))
  } > RAM

  .bss (NOLOAD) : ALIGN(4) {
    *(.bss*)
    *(COMMON)
  } > RAM

  . = ALIGN(8);
  _stack_top = ORIGIN(RAM) + LENGTH(RAM);

  ASSERT(SIZEOF(.x_in)  <= 1024, ".x_in exceeds 256 x 4 bytes")
  ASSERT(SIZEOF(.y0_in) <= 1024, ".y0_in exceeds 256 x 4 bytes")
  ASSERT(SIZEOF(.y1_in) <= 1024, ".y1_in exceeds 256 x 4 bytes")
  ASSERT(SIZEOF(.y2_in) <= 1024, ".y2_in exceeds 256 x 4 bytes")
  ASSERT(SIZEOF(.y3_in) <= 1024, ".y3_in exceeds 256 x 4 bytes")
}
