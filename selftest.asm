; Warp Junction - the self-test (-DAUTOPLAY=1): plays the games of levels/selftest.asm
; with their recorded flips and checks each ending against what tools/wj computed:
; outcome, frame, score, ships delivered and the random generator's state.

; st_got: the C64's result in the order of the expected bytes after the outcome
st_got = frame

selftest
        jsr clear_screen
        ldy #0
        sty tmp1
        sty tmp2
        lda #WHITE
        sta text_col
        lda #<st_title
        ldx #>st_title
        jsr print_at
        lda #0
        sta st_n
        sta st_bad
st_loop
        lda st_n
        asl
        tax
        lda selftest_table,x
        sta ptr4
        lda selftest_table+1,x
        sta ptr4+1
        ldy #0                          ; the name
-       lda (ptr4),y
        beq +
        iny
        bne -
+       iny
        tya
        clc
        adc ptr4
        sta ptr1
        lda ptr4+1
        adc #0
        sta ptr1+1
        jsr sim_load
        lda ptr1                        ; the expected result follows the level
        clc
        adc #LV_SIZE
        sta st_exp
        lda ptr1+1
        adc #0
        sta st_exp+1
        lda st_exp                      ; the 2-byte flip count follows the 9 bytes of result, then the flips
        clc
        adc #9
        sta ptr3
        lda st_exp+1
        adc #0
        sta ptr3+1
        ldy #0
        lda (ptr3),y
        sta st_left
        iny
        lda (ptr3),y
        sta st_left+1
        lda ptr3
        clc
        adc #2
        sta ptr3
        bcc +
        inc ptr3+1
+
st_frame
        lda st_left
        ora st_left+1
        beq st_step
        ldy #0
        lda (ptr3),y
        cmp frame
        bne st_step
        iny
        lda (ptr3),y
        cmp frame+1
        bne st_step
        iny
        lda (ptr3),y
        cmp ngates
        bcs +
        jsr sim_flip
+       lda ptr3
        clc
        adc #3
        sta ptr3
        bcc +
        inc ptr3+1
+       lda st_left
        bne +
        dec st_left+1
+       dec st_left
        jmp st_frame
st_step
        jsr sim_step
        lda outcome
        beq st_frame
        lda st_exp                      ; compare
        sta ptr2
        lda st_exp+1
        sta ptr2+1
        ldy #0
        lda (ptr2),y
        cmp outcome
        bne st_fail
        ldx #0
-       iny
        lda (ptr2),y
        cmp st_got,x
        bne st_fail
        inx
        cpx #8
        bne -
        lda #GREEN
        sta text_col
        lda #<st_ok
        ldx #>st_ok
        jmp st_show
st_fail
        inc st_bad
        lda #RED
        sta text_col
        lda #<st_no
        ldx #>st_no
st_show
        pha
        lda st_n
        asl
        clc
        adc #2
        sta tmp2
        lda #0
        sta tmp1
        pla
        jsr print_at
        lda #6
        sta tmp1
        lda ptr4
        ldx ptr4+1
        jsr print_at
        lda st_n                        ; what the C64 got: frame, score, delivered
        asl
        clc
        adc #3
        sta tmp2
        lda #2
        sta tmp1
        lda #5
        sta tmp5
        lda frame
        ldx frame+1
        jsr print_num
        lda #10
        sta tmp1
        lda score
        ldx score+1
        jsr print_num
        lda #18
        sta tmp1
        lda delivered
        ldx delivered+1
        jsr print_num
        lda tmp2
        tay
        ldx #26
        lda rng+1
        jsr print_hex
        lda st_n
        asl
        clc
        adc #3
        tay
        ldx #28
        lda rng
        jsr print_hex
        inc st_n
        lda st_n
        cmp #SELFTESTS
        beq +
        jmp st_loop
+       lda #WHITE
        sta text_col
        lda st_bad
        bne +
        lda #<st_pass
        ldx #>st_pass
        jmp ++
+       lda #<st_fails
        ldx #>st_fails
++      ldy #0
        sty tmp1
        ldy #24
        sty tmp2
        jsr print_at
-       jmp -

!if score != frame + 2 { !error "the self-test compares frame, score, delivered as they lie in zero page" }
!if delivered != frame + 4 { !error "the self-test compares frame, score, delivered as they lie in zero page" }
!if rng != frame + 6 { !error "the self-test compares the random state after the ships delivered" }

st_n     !byte 0
st_bad   !byte 0
st_left  !word 0
st_exp   !word 0
st_title !scr "warp junction self-test", 0
st_ok    !scr "ok", 0
st_no    !scr "fail", 0
st_pass  !scr "all self-tests passed", 0
st_fails !scr "self-tests failed", 0
