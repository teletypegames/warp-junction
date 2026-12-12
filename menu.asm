; Warp Junction - the front end: the TTG splash, the title with its menu, the pages

SPLASH_TIME = 250                       ; frames before the splash moves on by itself
SPLASH_ROW  = 3
CH_BLOCK    = CH_QUARTER + 15
LOGO_PIX    = CHARSET + 224 * 8         ; the logo's pixels: characters 224-255 as a 128x16 picture
LOGO_TOP    = 3                         ; its first pixel row
GLYPH_T     = 134
GLYPH_G     = 135
MENU_ROW    = 15
MENU_COL    = 13
MENU_DAILY  = 2                         ; the daily challenge, hidden without the Command Interface

; splash: the giant TTG, TELETYPE GAMES / PRESENTS, a blue wash
splash
        jsr clear_screen
        jsr music_start
        lda #6
        sta gl_col
        lda #GLYPH_T
        jsr draw_glyph
        lda #16
        sta gl_col
        lda #GLYPH_T
        jsr draw_glyph
        lda #26
        sta gl_col
        lda #GLYPH_G
        jsr draw_glyph
        lda #WHITE
        sta text_col
        lda #<txt_ttg
        sta ptr3
        lda #>txt_ttg
        sta ptr3+1
        ldy #13
        jsr print_centre
        lda #LGREY
        sta text_col
        lda #<txt_presents
        sta ptr3
        lda #>txt_presents
        sta ptr3+1
        ldy #16
        jsr print_centre
        lda #SPLASH_TIME
        sta sp_time
        jsr wait_release
-       jsr wait_frame
        lda #SPLASH_ROW
        ldx #8
        jsr wash_rows
        jsr read_input
        jsr any_press
        bcs +
        dec sp_time
        bne -
+       rts
sp_time !byte 0

; draw_glyph: the 8x8 character A drawn as blocks at column gl_col, row SPLASH_ROW
draw_glyph
        jsr char_addr
        lda #0
        sta gl_row
--      ldy gl_row
        lda (ptr1),y
        sta gl_bits
        lda #0
        sta gl_bit
-       asl gl_bits
        bcc +
        lda gl_col
        clc
        adc gl_bit
        tax
        lda gl_row
        clc
        adc #SPLASH_ROW
        tay
        lda ptr1
        pha
        lda ptr1+1
        pha
        lda #CH_BLOCK
        jsr put_char
        pla
        sta ptr1+1
        pla
        sta ptr1
+       inc gl_bit
        lda gl_bit
        cmp #8
        bne -
        inc gl_row
        lda gl_row
        cmp #8
        bne --
        rts
gl_col  !byte 0
gl_row  !byte 0
gl_bits !byte 0
gl_bit  !byte 0

; wash_rows: colours X rows from row A with the cyan-blue ramp, moving every fourth frame
wash_rows
        sta wr_row
        stx wr_n
        lda frame_count
        lsr
        lsr
        sta wr_phase
-       ldx #0
        ldy wr_row
        jsr set_pos
        lda wr_row
        clc
        adc wr_phase
        and #7
        tax
        lda wash_col,x
        ldy #39
--      sta (ptr2),y
        dey
        bpl --
        inc wr_row
        dec wr_n
        bne -
        rts
wash_col !byte BLUE, LBLUE, CYAN, WHITE, CYAN, LBLUE, BLUE, PURPLE
wr_row   !byte 0
wr_n     !byte 0
wr_phase !byte 0

; draw_logo: WARP over JUNCTION in quarter blocks, 2x2 logo pixels a cell
draw_logo
        lda #0                          ; WARP: pixels 0-39 at column 10, rows 2-6
        sta lg_px
        lda #20
        sta lg_w
        lda #10
        sta lg_col
        lda #2
        sta lg_row
        jsr logo_part
        lda #48                         ; JUNCTION: pixels 48-127 at column 0, rows 8-12
        sta lg_px
        lda #40
        sta lg_w
        lda #0
        sta lg_col
        lda #8
        sta lg_row
        ; fall through
logo_part
        lda #0
        sta lg_cr
lp_row  lda #0
        sta lg_cc
lp_cell lda lg_cc
        asl
        clc
        adc lg_px
        sta lg_x
        lda lg_cr
        asl
        clc
        adc #LOGO_TOP
        sta lg_y
        lda #0
        sta lg_mask
        ldx lg_x
        ldy lg_y
        jsr logo_pix
        beq +
        lda #1
        sta lg_mask
+       inc lg_x
        ldx lg_x
        ldy lg_y
        jsr logo_pix
        beq +
        lda lg_mask
        ora #2
        sta lg_mask
+       inc lg_y
        ldx lg_x
        ldy lg_y
        jsr logo_pix
        beq +
        lda lg_mask
        ora #8
        sta lg_mask
+       dec lg_x
        ldx lg_x
        ldy lg_y
        jsr logo_pix
        beq +
        lda lg_mask
        ora #4
        sta lg_mask
+       lda lg_col
        clc
        adc lg_cc
        tax
        lda lg_row
        clc
        adc lg_cr
        tay
        lda lg_mask
        clc
        adc #CH_QUARTER
        jsr put_char
        inc lg_cc
        lda lg_cc
        cmp lg_w
        beq +
        jmp lp_cell
+       inc lg_cr
        lda lg_cr
        cmp #5
        beq +
        jmp lp_row
+       rts

; logo_pix: A non-zero when logo pixel X, Y is set
logo_pix
        tya
        and #8
        beq +
        lda #128
+       sta lp_t
        txa
        and #$f8
        clc
        adc lp_t
        sta lp_t
        tya
        and #7
        clc
        adc lp_t
        tay
        txa
        and #7
        tax
        lda LOGO_PIX,y
        and bit_mask,x
        rts
bit_mask !byte $80, $40, $20, $10, $08, $04, $02, $01
lp_t    !byte 0
lg_px   !byte 0
lg_w    !byte 0
lg_col  !byte 0
lg_row  !byte 0
lg_cr   !byte 0
lg_cc   !byte 0
lg_x    !byte 0
lg_y    !byte 0
lg_mask !byte 0

; title: the logo and the menu; runs the chosen item and comes back here
title
        jsr clear_screen
        jsr music_start
        jsr draw_logo
        lda #DGREY
        sta text_col
        lda #<txt_copy
        sta ptr3
        lda #>txt_copy
        sta ptr3+1
        ldy #24
        jsr print_centre
        lda #$ff                        ; with no Command Interface the daily challenge is hidden
        sta menu_skip
        jsr net_here
        bcc +
        lda #MENU_DAILY
        sta menu_skip
        lda menu_pos
        cmp #MENU_DAILY
        bne +
        dec menu_pos
+       jsr draw_menu
        jsr wait_release
ti_loop
        jsr wait_frame
        lda #2
        ldx #11
        jsr wash_rows
        jsr read_input
        lda joy_new
        and #JOY_UP
        bne ti_up
        lda key
        cmp #KEY_UP
        beq ti_up
        lda joy_new
        and #JOY_DOWN
        bne ti_down
        lda key
        cmp #KEY_DOWN
        beq ti_down
        jsr any_press
        bcc ti_loop
        lda #SFX_SELECT
        jsr sfx
        lda menu_pos
        asl
        tax
        lda menu_jump+1,x
        pha
        lda menu_jump,x
        pha
        rts
ti_up
        lda menu_pos
        beq ti_loop
        dec menu_pos
        lda menu_pos
        cmp menu_skip
        bne +
        dec menu_pos
+       jsr draw_menu
        jmp ti_loop
ti_down
        lda menu_pos
        cmp #MENU_ITEMS-1
        beq ti_loop
        inc menu_pos
        lda menu_pos
        cmp menu_skip
        bne +
        inc menu_pos
+       jsr draw_menu
        jmp ti_loop

menu_jump
        !word go_campaign-1, go_endless-1, go_daily-1, go_board-1
        !word go_password-1, go_story-1, go_credits-1, go_music-1

go_campaign
        jsr campaign
        jmp title
go_endless
        jsr endless
        jmp title
go_daily
        jsr daily
        jmp title
go_board
        jsr leaderboard
        jmp title
go_password
        jsr password_entry
        jmp title
go_story
        lda #<page_story
        ldx #>page_story
        jsr show_page
        jmp title
go_credits
        lda #<page_credits
        ldx #>page_credits
        jsr show_page
        jmp title
go_music
        lda music_pref
        eor #1
        sta music_pref
        bne +
        jsr music_stop
        jmp ++
+       jsr music_start
++      jsr save_game
        jsr draw_menu
        jmp ti_loop

; draw_menu: the items, the chosen one in white with a marker
draw_menu
        lda #<menu_items
        sta ptr3
        lda #>menu_items
        sta ptr3+1
        lda #0
        sta dm_i
        sta dm_r
dm_loop
        lda ptr3                        ; where the next item starts
        sta dm_next
        lda ptr3+1
        sta dm_next+1
        lda dm_i
        cmp #MENU_ITEMS-1
        bne +
        lda #<txt_music_on              ; the last item tells the music option
        sta ptr3
        lda #>txt_music_on
        sta ptr3+1
        lda music_pref
        bne +
        lda #<txt_music_off
        sta ptr3
        lda #>txt_music_off
        sta ptr3+1
+       lda dm_i
        cmp menu_skip
        beq dm_skip
        lda #GREY
        sta text_col
        lda #CH_SPACE
        sta dm_mark
        lda dm_i
        cmp menu_pos
        bne +
        lda #WHITE
        sta text_col
        lda #CH_ARROW                   ; the marker: the right arrow
        sta dm_mark
+       lda #MENU_ROW
        clc
        adc dm_r
        sta dm_row
        inc dm_r
        tay
        ldx #MENU_COL-2
        lda dm_mark
        jsr put_char
        ldy dm_row
        ldx #MENU_COL
        jsr print
dm_skip
        lda dm_next
        sta ptr3
        lda dm_next+1
        sta ptr3+1
        ldy #0                          ; past this item's text
-       lda (ptr3),y
        iny
        cmp #0
        bne -
        tya
        clc
        adc ptr3
        sta ptr3
        bcc +
        inc ptr3+1
+       inc dm_i
        lda dm_i
        cmp #MENU_ITEMS
        beq +
        jmp dm_loop
+       rts
dm_next  !word 0
dm_mark  !byte 0
dm_row   !byte 0
dm_i     !byte 0
dm_r     !byte 0
menu_pos !byte 0
menu_skip !byte $ff                     ; the hidden item, $ff for none

; show_page: the page at A (low), X (high), centred from row 1, until fire
show_page
        sta ptr3
        stx ptr3+1
        jsr clear_screen
        lda #LGREY
        sta text_col
        ldy #1
        jsr print_page
        jmp wait_fire

; print_page: the lines at ptr3 centred from row Y, in text_col
print_page
        sty pp_row
-       ldy #0
        lda (ptr3),y
        cmp #PAGE_END
        beq ++
        ldy pp_row
        jsr print_centre
        ldy #0
--      lda (ptr3),y
        iny
        cmp #0
        bne --
        tya
        clc
        adc ptr3
        sta ptr3
        bcc +
        inc ptr3+1
+       inc pp_row
        jmp -
++      rts
pp_row !byte 0

; wait_fire: waits for fire, space or return
wait_fire
        jsr wait_release
-       jsr wait_frame
        jsr read_input
        lda key
        cmp #KEY_STOP
        beq +
        jsr any_press
        bcc -
+       rts
