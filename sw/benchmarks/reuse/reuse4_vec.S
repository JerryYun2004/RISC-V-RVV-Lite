    .section .text
    .globl reuse4_vec
    .align 2

/*
 * reuse4_vec(a0=x, a1=y0, a2=y1, a3=y2, a4=y3, a5=n, a6=&coeffs[0])
 *   For each stripmine block:
 *     y0 = a0*x + y0
 *     y1 = a1*x + y1
 *     y2 = a2*x + y2
 *     y3 = a3*x + y3
 *
 * Supported subset only:
 *   - vsetvli
 *   - vle32.v / vse32.v
 *   - vmul.vx
 *   - vadd.vv
 */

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

reuse4_vec:
    beqz a5, 2f

    lw   t2, 0(a6)   /* coeff[0] -> x7  */
    lw   t3, 4(a6)   /* coeff[1] -> x28 */
    lw   t4, 8(a6)   /* coeff[2] -> x29 */
    lw   t5, 12(a6)  /* coeff[3] -> x30 */

1:
    /* vtype = e32,m1,ta,ma ; vl = min(a5, 8) */
    RVV_VSETVLI(5, 15, 0x0D0)     /* rd=t0(x5), rs1=a5(x15) */

    /* Load one X block and four resident output blocks. */
    RVV_VLE32(1, 10)              /* v1 = X  ; rs1=a0 */
    RVV_VLE32(2, 11)              /* v2 = Y0 ; rs1=a1 */
    RVV_VLE32(3, 12)              /* v3 = Y1 ; rs1=a2 */
    RVV_VLE32(4, 13)              /* v4 = Y2 ; rs1=a3 */
    RVV_VLE32(5, 14)              /* v5 = Y3 ; rs1=a4 */

    /* y0 += c0 * x */
    RVV_OPIVX(F6_VMUL, 6, 7, 1)   /* v6 = t2 * v1 */
    RVV_OPIVV(F6_VADD, 2, 2, 6)   /* v2 += v6 */

    /* y1 += c1 * x */
    RVV_OPIVX(F6_VMUL, 6, 28, 1)  /* v6 = t3 * v1 */
    RVV_OPIVV(F6_VADD, 3, 3, 6)   /* v3 += v6 */

    /* y2 += c2 * x */
    RVV_OPIVX(F6_VMUL, 6, 29, 1)  /* v6 = t4 * v1 */
    RVV_OPIVV(F6_VADD, 4, 4, 6)   /* v4 += v6 */

    /* y3 += c3 * x */
    RVV_OPIVX(F6_VMUL, 6, 30, 1)  /* v6 = t5 * v1 */
    RVV_OPIVV(F6_VADD, 5, 5, 6)   /* v5 += v6 */

    /* Store updated outputs. */
    RVV_VSE32(2, 11)
    RVV_VSE32(3, 12)
    RVV_VSE32(4, 13)
    RVV_VSE32(5, 14)

    /* Advance all pointers by vl*4 bytes. */
    slli t1, t0, 2
    add  a0, a0, t1
    add  a1, a1, t1
    add  a2, a2, t1
    add  a3, a3, t1
    add  a4, a4, t1
    sub  a5, a5, t0
    bnez a5, 1b

2:
    ret
