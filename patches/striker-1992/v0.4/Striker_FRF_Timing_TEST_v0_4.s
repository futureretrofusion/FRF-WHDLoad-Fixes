; Striker FRF title timing v0.4 for WHDLoad v13+.
; This retains the original Galahad slave bytes, except for a 2-byte
; loader callback redirect at file offset $126 to the new postload hook.
; Never modifies game files on disk.
        section striker,code
        incbin  "code_part0a.bin"
boot_redirect:
        bra.w   boot_hook
        incbin  "code_part0b.bin"
callback:
        incbin  "code_part0c.bin"
resload_ptr:
        incbin  "code_part1.bin"
original_load:
        incbin  "code_part2.bin"

postload:
        bsr.w   original_load
        cmpi.l  #$414d4947,(a0)    ; AMIG
        bne.w   .done
        cmpi.l  #$31414200,4(a0)  ; 1AB + NUL
        bne.w   .done
        cmpi.l  #$52790001,$266(a1)
        bne.w   .done
        cmpi.w  #$5dae,$26a(a1)
        bne.w   .done

; Read WHDLoad CUSTOM1 numeric setting. Tag value from whdload.i.
        move.l  a1,-(sp)
        clr.l   -(sp)
        clr.l   -(sp)
        move.l  #$88000007,-(sp)
        move.l  sp,a0
        movea.l resload_ptr(pc),a2
        jsr     $34(a2)            ; resload_Control
        move.l  4(sp),d0
        lea     12(sp),sp
        movea.l (sp)+,a1
        cmpi.l  #4,d0
        bls.w   .valid
        moveq   #0,d0
.valid:
        lea     fr_state(pc),a2
        move.w  d0,(a2)
        clr.w   2(a2)
; Read CUSTOM2 to control the title button guard.
; 0 = debounce (default); 1 = original immediate response; 2 = ignore
; title-screen fire entirely for diagnosis of the sound cut-off.
        move.l  a1,-(sp)
        clr.l   -(sp)
        clr.l   -(sp)
        move.l  #$88000008,-(sp)
        move.l  sp,a0
        movea.l resload_ptr(pc),a2
        jsr     $34(a2)
        move.l  4(sp),d0
        lea     12(sp),sp
        movea.l (sp)+,a1
        cmpi.l  #2,d0
        bls.w   .title_valid
        moveq   #0,d0
.title_valid:
        lea     title_state(pc),a2
        move.w  d0,(a2)
        clr.w   2(a2)             ; consecutive neutral samples
        clr.w   4(a2)             ; allow next press only after release
        clr.w   6(a2)             ; press must be stable

; Existing code in RAM: MOVE.W $4010,D0 / OR.W $4012,D0
; Replace both complete instructions (8 bytes) with JSR / NOP.
        cmpi.l  #$30384010,$27c(a1)
        bne.w   .skip_title
        cmpi.l  #$80784012,$280(a1)
        bne.w   .skip_title
        lea     title_guard(pc),a0
        move.w  #$4eb9,$27c(a1)
        move.l  a0,$27e(a1)
        move.w  #$4e71,$282(a1)
.skip_title:
        lea     fr_state(pc),a2
        cmpi.w  #4,(a2)
        beq.w   .flush
        lea     wait_frame(pc),a0
        move.w  #$4eb9,$266(a1)   ; JSR absolute.l
        move.l  a0,$268(a1)
.flush:
        movea.l resload_ptr(pc),a2
        jsr     $20(a2)            ; resload_FlushCache
.done:
        rts

; $4088 increments on every level-3/VBlank IRQ, BUT the game resets
; it once per outer loop ($7F2). We wait for a per-loop delta.
; $15DAE is the main-loop counter.
; CUSTOM1 0=50Hz, 1=37.5Hz, 2=62.5Hz, 3=75Hz, 4=unlimited.
wait_frame:
; The original game clears $4088 at $15DEC between EACH outer loop.
; Therefore do NOT treat it as a rolling timestamp.
; At this point $4088 counts actual VBlanks since prior loop ended.
        movem.l d0-d2/a0,-(sp)
        lea     fr_state(pc),a0
        moveq   #1,d2
        move.w  (a0),d0
        beq.w   .wait
        cmpi.w  #1,d0
        beq.w   .mode75
        cmpi.w  #2,d0
        beq.w   .mode125
        cmpi.w  #3,d0
        beq.w   .mode150
        bra.w   .wait
.mode75:
; Three logic updates across four PAL fields (37.5 Hz).
        addq.w  #1,2(a0)
        cmpi.w  #3,2(a0)
        bne.w   .wait
        clr.w   2(a0)
        moveq   #2,d2
        bra.w   .wait
.mode125:
; Five logic updates across four PAL fields (62.5 Hz).
        addq.w  #1,2(a0)
        cmpi.w  #5,2(a0)
        bne.w   .wait
        clr.w   2(a0)
        moveq   #0,d2
        bra.w   .wait
.mode150:
; Three logic updates across two PAL fields (75 Hz).
        addq.w  #1,2(a0)
        cmpi.w  #3,2(a0)
        bne.w   .wait
        clr.w   2(a0)
        moveq   #0,d2
.wait:
        tst.w   d2
        beq.w   .step
.poll:
        move.w  $4088.w,d0
        cmp.w   d2,d0
        bcs.w   .poll
.step:
        addq.w  #1,$00015dae.l
        movem.l (sp)+,d0-d2/a0
        rts
; $4010 and $4012 hold active-high boolean button signals that the
; game samples from the CIA fire inputs during title (0xA30C/A354).
; By default, require five consecutive released samples before
; accepting the first newly pressed button for three samples. Controls
; continue through the original input path.
title_guard:
        movem.l d1/a0,-(sp)
        move.w  $4010.w,d0
        or.w    $4012.w,d0
        lea     title_state(pc),a0
        cmpi.w  #1,(a0)
        beq.w   .return
        cmpi.w  #2,(a0)
        beq.w   .suppress
        tst.w   d0
        bne.w   .pressed
        clr.w   6(a0)
        cmpi.w  #5,2(a0)
        bcc.w   .arm
        addq.w  #1,2(a0)
        cmpi.w  #5,2(a0)
        bcs.w   .return
.arm:
        move.w  #1,4(a0)
        bra.w   .return
.pressed:
        clr.w   2(a0)
        tst.w   4(a0)
        beq.w   .suppress
        addq.w  #1,6(a0)
        cmpi.w  #3,6(a0)
        bcs.w   .suppress
        clr.w   4(a0)               ; accepted stable new press
        bra.w   .return
.suppress:
        moveq   #0,d0
.return:
        movem.l (sp)+,d1/a0
        rts

        even
fr_state:
        dc.w    0          ; CUSTOM1 mode
        dc.w    0          ; cyclic phase
        even
title_state:
        dc.w    0          ; CUSTOM2
        dc.w    0          ; quiet samples
        dc.w    0          ; armed after stable release
        dc.w    0          ; consecutive pressed samples


; Boot-time patch for the original two AMIGA loading/memory variants.
; The ORIGINAL slave reaches boot_redirect when AMIGA is not yet running.
; The game has two ten-million-iteration CPU delay loops that prematurely
; advance on a fast 68k JIT, cutting the 50-second title module to ~1 sec.
; Replace MOVE.L #10000000,D0 in RAM with a JSR to a PAL-frame wait.
boot_hook:
        bsr.w   original_load        ; resload_LoadFileDecrunch "AMIGA" -> $5800
        move.l  a2,-(sp)
        clr.l   -(sp)                ; TAG_DONE
        clr.l   -(sp)                ; CUSTOM3 numeric value output
        move.l  #$88000009,-(sp)    ; WHDLTAG_CUSTOM3_GET
        move.l  sp,a0
        movea.l resload_ptr(pc),a2
        jsr     $34(a2)              ; resload_Control
        move.l  4(sp),d0
        lea     12(sp),sp
        movea.l (sp)+,a2             ; restore base of AMIGA ($5800)
        cmpi.l  #3,d0
        bls.w   .valid
        moveq   #0,d0
.valid:
        lea     title_mode(pc),a0
        move.w  d0,(a0)
        cmpi.w  #3,d0
        beq.w   .no_wait_patch       ; original CPU countdown comparison
        lea     boot_title_wait(pc),a0

        cmpi.l  #$203c000f,$d2(a2)
        bne.w   .check_second
        cmpi.w  #$4240,$d6(a2)
        bne.w   .check_second
        move.w  #$4eb9,$d2(a2)
        move.l  a0,$d4(a2)
.check_second:
        cmpi.l  #$203c000f,$1f6(a2)
        bne.w   .no_wait_patch
        cmpi.w  #$4240,$1fa(a2)
        bne.w   .no_wait_patch
        move.w  #$4eb9,$1f6(a2)
        move.l  a0,$1f8(a2)
.no_wait_patch:
        move.l  #$60000136,8(a2)   ; bypass obsolete slow-mem check
        movem.l a2,-(sp)
        movea.l resload_ptr(pc),a2
        jsr     $20(a2)              ; resload_FlushCache (before execution)
        movea.l (sp)+,a2

; The original Galahad slave's initial boot sequence, preserved:
        lea     callback(pc),a0
        move.l  a0,4.w              ; install loader callback
        bset    #1,$bfe001
        jmp     (a2)                 ; execute AMIGA at $5800

; Called in place of MOVE.L #10000000,D0 at AMIGA+$D2 or +$1F6.
; Performs PAL beam-synchronised timeout while preserving joystick skip.
; CUSTOM3=0 60 seconds (3000 PAL frames), default
; CUSTOM3=1 10 seconds (500 PAL frames)
; CUSTOM3=2 100 seconds (5000 PAL frames)
; CUSTOM3=3 don't patch original boot timer (old fast behaviour)
boot_title_wait:
        movem.l d1-d6/a0,-(sp)
        move.w  #2999,d6
        lea     title_mode(pc),a0
        cmpi.w  #1,(a0)
        bne.w   .long_mode
        move.w  #499,d6
.long_mode:
        cmpi.w  #2,(a0)
        bne.w   .timer_start
        move.w  #4999,d6
.timer_start:
        moveq   #0,d3              ; release consecutive frames
        moveq   #0,d4              ; press consecutive frames
        moveq   #0,d5              ; armed after release

; The game's intro already uses VPOSR at $DFF004; count raster-frame
; crossings rather than CPU instruction iterations. PAL threshold 250.
.title_frame:
.high:
        move.l  $dff004.l,d1
        andi.l  #$0001ff00,d1
        cmpi.l  #$0000fa00,d1
        bcs.w   .high
.low:
        move.l  $dff004.l,d1
        andi.l  #$0001ff00,d1
        cmpi.l  #$00001400,d1
        bcc.w   .low

; CIA fire signals active low. A stuck fire button at boot should
; NOT kill intro; require 5 full released frames then 3 held frames.
        btst    #6,$bfe001
        beq.w   .pressed
        btst    #7,$bfe001
        beq.w   .pressed
        moveq   #0,d4
        addq.w  #1,d3
        cmpi.w  #5,d3
        bcs.w   .next
        moveq   #1,d5
        bra.w   .next
.pressed:
        moveq   #0,d3
        tst.w   d5
        beq.w   .next
        addq.w  #1,d4
        cmpi.w  #3,d4
        bcs.w   .next
        bra.w   .finished
.next:
        dbf     d6,.title_frame
.finished:
        moveq   #1,d0              ; original SUBQ.L D0 -> BEQ exits
        movem.l (sp)+,d1-d6/a0
        rts
        even
title_mode:
        dc.w    0
