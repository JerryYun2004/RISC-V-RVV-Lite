    .section .text
    .globl matmul8_vec
    .align 2

#define OPV      0x57
#define LOADFP   0x07
#define STOREFP  0x27

#define RVV_VSETVLI(rd, rs1, vtypei) \
  .word (((vtypei) << 20) | ((rs1) << 15) | (7 << 12) | ((rd) << 7) | OPV)

#define RVV_VLE32(vd, rs1) \
  .word ((1 << 25) | ((rs1) << 15) | (6 << 12) | ((vd) << 7) | LOADFP)

#define RVV_VSE32(vs3, rs1) \
  .word ((1 << 25) | ((rs1) << 15) | (6 << 12) | ((vs3) << 7) | STOREFP)

#define F3_OPIVV 0
#define F3_OPIVX 4
#define F6_VADD  0x00
#define F6_VMUL  0x25

#define RVV_OPIVV(f6, vd, vs1, vs2) \
  .word (((f6) << 26) | (1 << 25) | ((vs2) << 20) | ((vs1) << 15) | (F3_OPIVV << 12) | ((vd) << 7) | OPV)

#define RVV_OPIVX(f6, vd, rs1, vs2) \
  .word (((f6) << 26) | (1 << 25) | ((vs2) << 20) | ((rs1) << 15) | (F3_OPIVX << 12) | ((vd) << 7) | OPV)

/*
 * matmul8_vec(a=a0, bt=a1, c=a2, tmp=a3)
 *
 * A  is 8x8 row-major.
 * BT is 8x8 row-major, where row j is column j of B.
 * C  is 8x8 row-major.
 * tmp is 8 words used as a scratch reduction buffer.
 *
 * Uses only the minimal ops already present in your design:
 *   vsetvli, vle32.v, vse32.v, vmul.vv
 *
 * Reuse strategy:
 *   - preload 4 rows of BT into VRF and reuse across all 8 rows of A
 *   - then preload the next 4 rows of BT and repeat
 */
matmul8_vec:
    addi sp, sp, -28
    sw   ra, 24(sp)
    sw   s0, 20(sp)
    sw   s1, 16(sp)
    sw   s2, 12(sp)
    sw   s3,  8(sp)
    sw   s4,  4(sp)
    sw   s5,  0(sp)

    mv   s0, a0              /* base A */
    mv   s1, a1              /* base BT */
    mv   s2, a2              /* base C */
    mv   s3, a3              /* tmp scratch */

    li   t0, 8
    RVV_VSETVLI(5, 5, 0x0D0) /* t0 gets VL, e32,m1,ta,ma */

    /* ---------------- block j = 0..3 ---------------- */
    mv   t1, s1
    RVV_VLE32(4, 6)          /* v4 = BT row 0 */
    addi t1, t1, 32
    mv   t2, t1
    RVV_VLE32(5, 7)          /* v5 = BT row 1 */
    addi t2, t2, 32
    mv   t3, t2
    RVV_VLE32(6, 28)         /* v6 = BT row 2 */
    addi t3, t3, 32
    mv   t4, t3
    RVV_VLE32(7, 29)         /* v7 = BT row 3 */

    mv   s4, s0              /* A row pointer */
    mv   s5, s2              /* C row pointer */
    li   t5, 8               /* row count */
1:
    mv   a4, s4
    RVV_VLE32(1, 14)         /* v1 = A row */

    /* C[i][0] */
    RVV_OPIVV(F6_VMUL, 2, 4, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 0(s5)

    /* C[i][1] */
    RVV_OPIVV(F6_VMUL, 2, 5, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 4(s5)

    /* C[i][2] */
    RVV_OPIVV(F6_VMUL, 2, 6, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 8(s5)

    /* C[i][3] */
    RVV_OPIVV(F6_VMUL, 2, 7, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 12(s5)

    addi s4, s4, 32
    addi s5, s5, 32
    addi t5, t5, -1
    bnez t5, 1b

    /* ---------------- block j = 4..7 ---------------- */
    addi t1, s1, 128
    mv   t2, t1
    RVV_VLE32(4, 7)          /* v4 = BT row 4 */
    addi t2, t2, 32
    mv   t3, t2
    RVV_VLE32(5, 28)         /* v5 = BT row 5 */
    addi t3, t3, 32
    mv   t4, t3
    RVV_VLE32(6, 29)         /* v6 = BT row 6 */
    addi t4, t4, 32
    mv   t5, t4
    RVV_VLE32(7, 30)         /* v7 = BT row 7 */

    mv   s4, s0
    addi s5, s2, 16          /* column offset 4 */
    li   t6, 8
2:
    mv   a4, s4
    RVV_VLE32(1, 14)

    RVV_OPIVV(F6_VMUL, 2, 4, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 0(s5)

    RVV_OPIVV(F6_VMUL, 2, 5, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 4(s5)

    RVV_OPIVV(F6_VMUL, 2, 6, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 8(s5)

    RVV_OPIVV(F6_VMUL, 2, 7, 1)
    mv   a5, s3
    RVV_VSE32(2, 15)
    lw   a6,  0(s3)
    lw   a7,  4(s3)
    add  a6, a6, a7
    lw   a7,  8(s3)
    add  a6, a6, a7
    lw   a7, 12(s3)
    add  a6, a6, a7
    lw   a7, 16(s3)
    add  a6, a6, a7
    lw   a7, 20(s3)
    add  a6, a6, a7
    lw   a7, 24(s3)
    add  a6, a6, a7
    lw   a7, 28(s3)
    add  a6, a6, a7
    sw   a6, 12(s5)

    addi s4, s4, 32
    addi s5, s5, 32
    addi t6, t6, -1
    bnez t6, 2b

    lw   ra, 24(sp)
    lw   s0, 20(sp)
    lw   s1, 16(sp)
    lw   s2, 12(sp)
    lw   s3,  8(sp)
    lw   s4,  4(sp)
    lw   s5,  0(sp)
    addi sp, sp, 28
    ret
