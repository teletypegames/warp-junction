; Warp Junction - screen helpers

; screen_init: the game's video setup
screen_init
        lda #BLACK
        sta VIC_BORDER
        sta VIC_BG
        lda #MEM_GAME
        sta VIC_MEM
        lda #CR2_HIRES
        sta VIC_CR2
        lda #0
        sta VIC_SPREN
        rts

; clear_screen: spaces in light grey
clear_screen
        ldx #0
-       lda #CH_SPACE
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2e8,x
        lda #LGREY
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2e8,x
        inx
        bne -
        rts

; clear_rows: spaces on rows X..Y-1
clear_rows
        stx tmp3
        sty tmp4
-       ldx #0
        ldy tmp3
        jsr set_pos
        ldy #39
        lda #CH_SPACE
--      sta (ptr1),y
        dey
        bpl --
        inc tmp3
        lda tmp3
        cmp tmp4
        bne -
        rts

; set_pos: ptr1 = screen, ptr2 = colour RAM at column X, row Y
set_pos
        stx sp_col
        lda row_lo,y
        clc
        adc sp_col
        sta ptr1
        sta ptr2
        lda row_hi,y
        adc #0
        sta ptr1+1
        clc
        adc #COLOFF
        sta ptr2+1
        rts

; put_char: character A in colour text_col at column X, row Y
put_char
        pha
        jsr set_pos
        pla
        ldy #0
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        rts

; print: the zero-terminated screen-code text at ptr3, at column X, row Y, in text_col
print
        jsr set_pos
        ldy #0
-       lda (ptr3),y
        beq +
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        iny
        bne -
+       rts

; print_at: like print, the text address in A (low) and X (high), the position in tmp1 (column), tmp2 (row)
print_at
        sta ptr3
        stx ptr3+1
        ldx tmp1
        ldy tmp2
        jmp print

; print_centre: like print, centred on row Y
print_centre
        sty tmp2
        ldy #0
-       lda (ptr3),y
        beq +
        iny
        bne -
+       tya
        lsr
        sta tmp1
        lda #20
        sec
        sbc tmp1
        tax
        ldy tmp2
        jmp print

; num_to_dec: the 16-bit number in A (low), X (high) to five screen-code digits at numbuf
num_to_dec
        sta nd_lo
        stx nd_hi
        ldy #0
-       ldx #CH_ZERO
--      lda nd_lo
        sec
        sbc dec_lo,y
        sta nd_t
        lda nd_hi
        sbc dec_hi,y
        bcc +
        sta nd_hi
        lda nd_t
        sta nd_lo
        inx
        bne --
+       txa
        sta numbuf,y
        iny
        cpy #5
        bne -
        lda #0
        sta numbuf+5
        rts
nd_lo  !byte 0
nd_hi  !byte 0
nd_t   !byte 0
dec_lo !byte <10000, <1000, <100, <10, <1
dec_hi !byte >10000, >1000, >100, >10, >1
numbuf !fill 6, 0

; print_num: the 16-bit number in A/X as N digits (tmp5: 1..5, the last ones) at column tmp1, row tmp2
print_num
        jsr num_to_dec
        lda #5
        sec
        sbc tmp5
        clc
        adc #<numbuf
        sta ptr3
        lda #>numbuf
        adc #0
        sta ptr3+1
        ldx tmp1
        ldy tmp2
        jmp print

; print_hex: A as two hex digits at column X, row Y
print_hex
        pha
        jsr set_pos
        pla
        pha
        lsr
        lsr
        lsr
        lsr
        tax
        lda hex_digits,x
        ldy #0
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        pla
        and #15
        tax
        lda hex_digits,x
        ldy #1
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        rts
hex_digits !scr "0123456789abcdef"

row_lo
!for r, 0, 24 { !byte <(SCREEN + r * 40) }
row_hi
!for r, 0, 24 { !byte >(SCREEN + r * 40) }
