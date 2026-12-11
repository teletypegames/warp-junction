; Warp Junction - the game's flow: the campaign, the endless shift, passwords, the top 10

SEL_ROW     = 4                         ; the campaign chart: a system every 4 rows
SEL_COL     = 4
SEL_STEP    = 6

; campaign: the chart of the 24 junctions; fire plays the chosen one
campaign
        lda sv_unlocked
        sta sel
ca_chart
        jsr music_start
        jsr draw_chart
        jsr wait_release
ca_loop
        jsr wait_frame
        jsr read_input
        lda key
        cmp #KEY_STOP
        bne +
        rts
+       jsr chart_move
        bcc +
        jsr draw_chart
+       jsr any_press
        bcc ca_loop
        jsr music_stop
        lda #SFX_SELECT
        jsr sfx
        lda sel
        jsr campaign_ptr
        jsr set_labels
        jsr play_level
        jsr campaign_result
        jmp ca_chart

; chart_move: the joystick or the cursor keys move sel over the open junctions; C set when it moved
chart_move
        jsr dir_input
        beq cm_no
        sta tmp1
        lda sel
        sta tmp2
        lda tmp1
        and #JOY_LEFT
        beq +
        lda sel
        beq +
        dec sel
+       lda tmp1
        and #JOY_RIGHT
        beq +
        inc sel
+       lda tmp1
        and #JOY_UP
        beq +
        lda sel
        sec
        sbc #PER_SYSTEM
        bcc +
        sta sel
+       lda tmp1
        and #JOY_DOWN
        beq +
        lda sel
        clc
        adc #PER_SYSTEM
        sta sel
+       lda sv_unlocked                 ; never past the last open one
        cmp sel
        bcs +
        lda tmp2
        sta sel
+       lda sel
        cmp tmp2
        beq cm_no
        lda #SFX_SELECT
        jsr sfx
        sec
        rts
cm_no
        clc
        rts

; dir_input: A = the directions pressed this frame, the joystick or the cursor keys
dir_input
        lda joy_new
        and #JOY_UP|JOY_DOWN|JOY_LEFT|JOY_RIGHT
        sta di_dir
        ldx #3
-       lda key
        cmp dir_keys,x
        bne +
        lda dir_bits,x
        ora di_dir
        sta di_dir
+       dex
        bpl -
        lda di_dir
        rts
dir_keys !byte KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT
dir_bits !byte JOY_UP, JOY_DOWN, JOY_LEFT, JOY_RIGHT
di_dir   !byte 0

; draw_chart: the systems, each junction with its stars, the chosen one highlighted
draw_chart
        jsr clear_screen
        lda #WHITE
        sta text_col
        lda #<txt_select
        sta ptr3
        lda #>txt_select
        sta ptr3+1
        ldy #1
        jsr print_centre
        lda #DGREY
        sta text_col
        lda #<txt_sel_help
        sta ptr3
        lda #>txt_sel_help
        sta ptr3+1
        ldy #24
        jsr print_centre
        lda #0
        sta dc_s
        lda #<system_names
        sta ptr4
        lda #>system_names
        sta ptr4+1
dc_sys
        lda dc_s                        ; the system's name
        asl
        asl
        clc
        adc #SEL_ROW
        sta dc_row
        lda #CYAN
        sta text_col
        lda ptr4
        sta ptr3
        lda ptr4+1
        sta ptr3+1
        ldx #SEL_COL
        ldy dc_row
        jsr print
        ldy #0
-       lda (ptr4),y
        iny
        cmp #0
        bne -
        tya
        clc
        adc ptr4
        sta ptr4
        bcc +
        inc ptr4+1
+       inc dc_row
        lda #0
        sta dc_l
dc_lev
        lda dc_s                        ; level index
        asl
        sta dc_i
        asl
        clc
        adc dc_i                        ; s * 6
        adc dc_l
        sta dc_i
        lda dc_l
        asl
        adc dc_l
        asl                             ; l * 6
        clc
        adc #SEL_COL
        sta dc_col
        lda #GREY                       ; the colour: chosen, open, closed
        ldx dc_i
        cpx sel
        bne +
        lda #WHITE
        bne ++
+       cpx sv_unlocked
        bcc ++
        beq ++
        lda #DGREY
++      sta text_col
        lda dc_l
        clc
        adc #CH_ZERO+1
        ldx dc_col
        ldy dc_row
        jsr put_char
        ldx dc_i
        lda sv_stars,x
        sta dc_st
        lda #2                          ; the stars: * earned, . not yet, - closed
        sta dc_k
dc_star ldx dc_i
        lda #CH_DASH
        cpx sv_unlocked
        beq +
        bcs ++
+       lda #CH_DOT
        ldy dc_k
        cpy dc_st
        bcs ++
        lda #CH_STARCH
++      pha
        lda dc_col
        clc
        adc #1
        adc dc_k
        tax
        ldy dc_row
        pla
        jsr put_char
        dec dc_k
        bmi +
        jmp dc_star
+       inc dc_l
        lda dc_l
        cmp #PER_SYSTEM
        beq +
        jmp dc_lev
+       inc dc_s
        lda dc_s
        cmp #SYSTEMS
        beq +
        jmp dc_sys
+       lda #LGREY                      ; the chosen junction's quota
        sta text_col
        lda #<txt_quota
        sta ptr3
        lda #>txt_quota
        sta ptr3+1
        ldx #SEL_COL
        ldy #21
        jsr print
        lda sel
        jsr campaign_ptr
        ldy #LV_QUOTA
        lda (ptr1),y
        pha
        iny
        lda (ptr1),y
        tax
        pla
        ldy #WHITE
        sty text_col
        ldy #SEL_COL+16
        sty tmp1
        ldy #21
        sty tmp2
        ldy #3
        sty tmp5
        jmp print_num

CH_DASH   = 45
CH_DOT    = 46
CH_STARCH = 42
dc_s   !byte 0
dc_l   !byte 0
dc_i   !byte 0
dc_k   !byte 0
dc_st  !byte 0
dc_row !byte 0
dc_col !byte 0
sel    !byte 0

; set_labels: the HUD texts for campaign level sel: "junction s-l" and the system's name
set_labels
        lda sel
        ldx #0
-       cmp #PER_SYSTEM
        bcc +
        sbc #PER_SYSTEM
        inx
        bne -
+       clc
        adc #CH_ZERO+1
        sta lvl_text+11
        txa
        clc
        adc #CH_ZERO+1
        sta lvl_text+9
        lda #<lvl_text
        sta level_label
        lda #>lvl_text
        sta level_label+1
        txa                             ; the X-th system name
        jsr system_name
        lda ptr3
        sta status_label
        lda ptr3+1
        sta status_label+1
        rts
lvl_text !scr "junction  - ", 0

; system_name: ptr3 = the name of system A
system_name
        tax
        lda #<system_names
        sta ptr3
        lda #>system_names
        sta ptr3+1
        cpx #0
        beq ++
--      ldy #0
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
+       dex
        bne --
++      rts

; campaign_result: stars, progress and the password after a level of the campaign
campaign_result
        lda sel
        sta cr_lv
        jsr result_box
        lda outcome
        cmp #WON
        beq +
        jmp wait_fire
+       ldx #1                          ; the stars: 1 for clearing it, 2 and 3 for the score
        lda score
        cmp lvraw+LV_STAR2
        lda score+1
        sbc lvraw+LV_STAR2+1
        bcc +
        inx
        lda score
        cmp lvraw+LV_STAR3
        lda score+1
        sbc lvraw+LV_STAR3+1
        bcc +
        inx
+       stx tmp6
        ldy cr_lv
        txa
        cmp sv_stars,y
        bcc +
        sta sv_stars,y
+       lda #YELLOW                     ; show them
        sta text_col
        lda #18
        sta tmp4
-       lda #CH_STARCH
        ldx tmp4
        ldy #13
        jsr put_char
        inc tmp4
        inc tmp4
        dec tmp6
        bne -
        lda cr_lv                       ; the last junction of all
        cmp #CAMPAIGN_LEVELS-1
        bne +
        jsr save_game
        lda #<txt_all_clear
        sta ptr3
        lda #>txt_all_clear
        sta ptr3+1
        lda #YELLOW
        sta text_col
        ldy #14
        jsr print_centre
        jmp wait_fire
+       clc                             ; the next junction opens and is chosen
        adc #1
        sta sel
        cmp sv_unlocked
        bcc +
        sta sv_unlocked
+       jsr save_game
        lda sel                         ; the first of a system: show its password
        ldx #0
-       cmp #PER_SYSTEM
        bcc +
        sbc #PER_SYSTEM
        inx
        bne -
+       cmp #0
        bne cr_done
        stx tmp6
        lda #LGREY
        sta text_col
        lda #<txt_password
        sta ptr3
        lda #>txt_password
        sta ptr3+1
        ldy #14
        jsr print_centre
        lda tmp6                        ; passwords + (system - 1) * 4
        sec
        sbc #1
        asl
        asl
        tax
        ldy #0
-       lda passwords,x
        sta pw_show,y
        inx
        iny
        cpy #4
        bne -
        lda #<pw_show
        sta ptr3
        lda #>pw_show
        sta ptr3+1
        lda #WHITE
        sta text_col
        ldy #15
        jsr print_centre
cr_done
        jmp wait_fire
cr_lv   !byte 0
pw_show !fill 4, 0
        !byte 0

; result_box: the outcome and the score over the middle of the junction
result_box
        ldx #9
        ldy #17
        jsr clear_rows
        lda outcome
        cmp #WON
        beq +
        lda quit
        bne ++
        lda #<txt_jammed
        ldx #>txt_jammed
        ldy #LRED
        jmp +++
++      lda #<txt_left
        ldx #>txt_left
        ldy #GREY
        jmp +++
+       lda #<txt_cleared
        ldx #>txt_cleared
        ldy #LGREEN
+++     sta ptr3
        stx ptr3+1
        sty text_col
        ldy #10
        jsr print_centre
        lda #LGREY
        sta text_col
        lda #<txt_score
        sta ptr3
        lda #>txt_score
        sta ptr3+1
        ldx #14
        ldy #12
        jsr print
        lda #WHITE
        sta text_col
        lda #20
        sta tmp1
        lda #12
        sta tmp2
        lda #5
        sta tmp5
        lda score
        ldx score+1
        jsr print_num
        lda #DGREY
        sta text_col
        lda #<txt_fire
        sta ptr3
        lda #>txt_fire
        sta ptr3+1
        ldy #16
        jmp print_centre

; endless: a random map until a gate jams; a high score goes on the local top 10
endless
        lda frame_count
        and #ENDLESS_MAPS-1
        sta tmp1
        sta en_map
        lda #<endless_levels
        sta ptr1
        lda #>endless_levels
        sta ptr1+1
        ldx tmp1
        beq +
-       lda ptr1
        clc
        adc #LV_SIZE
        sta ptr1
        bcc ++
        inc ptr1+1
++      dex
        bne -
+       lda #<txt_shift
        sta level_label
        lda #>txt_shift
        sta level_label+1
        lda #<hud_blank
        sta status_label
        lda #>hud_blank
        sta status_label+1
        jsr music_stop
        jsr play_level
        jsr result_box
        lda #<txt_shift_end
        sta ptr3
        lda #>txt_shift_end
        sta ptr3+1
        lda #LGREY
        sta text_col
        ldy #10
        jsr print_centre
        lda quit
        bne ++
        jsr top_place
        sta en_place
        cmp #$ff
        beq +
        jsr enter_initials
        lda en_place
        jsr top_insert
        jsr save_game
+       jsr endless_net
        lda en_place
        cmp #$ff
        beq ++
        jsr wait_fire
        jmp leaderboard
++      jmp wait_fire
en_place !byte 0

; leaderboard: the local top 10 of the endless shift
leaderboard
        jsr clear_screen
        lda #WHITE
        sta text_col
        lda #<txt_board
        sta ptr3
        lda #>txt_board
        sta ptr3+1
        ldy #2
        jsr print_centre
        lda #CYAN
        sta text_col
        lda #<txt_board_loc
        sta ptr3
        lda #>txt_board_loc
        sta ptr3+1
        ldy #4
        jsr print_centre
        lda #0
        sta tmp6
lb_loop
        lda tmp6                        ; rank
        clc
        adc #7
        sta tmp2
        lda #GREY
        sta text_col
        lda #11
        sta tmp1
        lda #2
        sta tmp5
        lda tmp6
        clc
        adc #1
        ldx #0
        jsr print_num
        lda tmp6
        sta tmp2
        jsr top_offset
        sty lb_off
        lda tmp6
        clc
        adc #7
        sta tmp2
        lda #WHITE
        sta text_col
        ldy lb_off
        lda sv_top+3,y
        ora sv_top+4,y
        beq ++
        ldx #0
-       lda sv_top,y
        sta lb_ini,x
        iny
        inx
        cpx #3
        bne -
        lda #15
        sta tmp1
        lda #<lb_ini
        ldx #>lb_ini
        jsr print_at
        lda #20
        sta tmp1
        lda #5
        sta tmp5
        ldy lb_off
        lda sv_top+3,y
        ldx sv_top+4,y
        jsr print_num
++      inc tmp6
        lda tmp6
        cmp #TOP_N
        bne lb_loop
        jsr net_here
        bcs +
        lda #DGREY
        sta text_col
        lda #<txt_board_net
        sta ptr3
        lda #>txt_board_net
        sta ptr3+1
        ldy #23
        jsr print_centre
        jsr wait_release
-       jsr wait_frame
        jsr read_input
        lda key
        cmp #"N"
        bne ++
        jmp net_lists
++      cmp #KEY_STOP
        beq ++
        jsr any_press
        bcc -
++      rts
+       jmp wait_fire
lb_off !byte 0
lb_ini !fill 3, 0
       !byte 0

; enter_initials: three letters into sv_initials: up/down change, left/right/fire move, or type them
enter_initials
        lda #YELLOW
        sta text_col
        lda #<txt_new_best
        sta ptr3
        lda #>txt_new_best
        sta ptr3+1
        ldy #13
        jsr print_centre
        lda #0
        sta ei_pos
        jsr wait_release
ei_draw
        ldx #0
-       lda #LGREY
        cpx ei_pos
        bne +
        lda #WHITE
+       sta text_col
        stx tmp6
        lda sv_initials,x
        pha
        txa
        asl
        clc
        adc #18
        tax
        ldy #15
        pla
        jsr put_char
        ldx tmp6
        inx
        cpx #3
        bne -
ei_loop
        jsr wait_frame
        jsr read_input
        ldx ei_pos
        lda key
        cmp #$41                        ; PETSCII letters: unshifted a-z are $41-$5a
        bcc +
        cmp #$5b
        bcs +
        and #$1f
        sta sv_initials,x
        jmp ei_next
+       cmp #KEY_RETURN
        beq ei_done
        cmp #KEY_DEL
        bne +
        lda ei_pos
        beq ei_loop
        dec ei_pos
        jmp ei_draw
+       jsr dir_input
        sta tmp1
        and #JOY_UP
        beq +
        inc sv_initials,x
        lda sv_initials,x
        cmp #27
        bcc ei_draw2
        lda #1
        sta sv_initials,x
        jmp ei_draw
+       lda tmp1
        and #JOY_DOWN
        beq +
        dec sv_initials,x
        bne ei_draw2
        lda #26
        sta sv_initials,x
        jmp ei_draw
+       lda tmp1
        and #JOY_LEFT
        beq +
        lda ei_pos
        beq ei_loop
        dec ei_pos
        jmp ei_draw
+       lda tmp1
        and #JOY_RIGHT
        bne ei_next
        lda joy_new
        and #JOY_FIRE
        beq ei_loop
ei_next
        inc ei_pos
        lda ei_pos
        cmp #3
        bcs ei_done
ei_draw2
        jmp ei_draw
ei_done
        rts
ei_pos !byte 0

; password_entry: four letters; a right one opens its system
password_entry
        jsr clear_screen
        lda #WHITE
        sta text_col
        lda #<txt_enter_pw
        sta ptr3
        lda #>txt_enter_pw
        sta ptr3+1
        ldy #8
        jsr print_centre
        lda #0
        sta pe_n
        jsr wait_release
pe_loop
        ldx #0                          ; the letters typed so far
-       lda #CH_DOT
        cpx pe_n
        bcs +
        lda pe_buf,x
+       pha
        txa
        asl
        clc
        adc #16
        stx tmp6
        tax
        ldy #12
        lda #LGREY
        sta text_col
        pla
        jsr put_char
        ldx tmp6
        inx
        cpx #4
        bne -
        lda pe_n
        cmp #4
        beq pe_check
-       jsr wait_frame
        jsr read_input
        lda key
        beq -
        cmp #KEY_STOP
        bne +
        rts
+       cmp #KEY_DEL
        bne +
        lda pe_n
        beq -
        dec pe_n
        jmp pe_loop
+       cmp #$41
        bcc -
        cmp #$5b
        bcs -
        and #$1f
        ldx pe_n
        sta pe_buf,x
        inc pe_n
        jmp pe_loop
pe_check
        lda #0
        sta tmp6                        ; system - 1
--      lda tmp6
        asl
        asl
        tax
        ldy #0
-       lda passwords,x
        cmp pe_buf,y
        bne +
        inx
        iny
        cpy #4
        bne -
        lda tmp6                        ; open: system tmp6 + 1 starts at (tmp6 + 1) * 6
        clc
        adc #1
        asl
        sta tmp1
        asl
        adc tmp1
        cmp sv_unlocked
        bcc ++
        sta sv_unlocked
++      jsr save_game
        lda #<txt_pw_ok
        ldx #>txt_pw_ok
        ldy #LGREEN
        jmp pe_say
+       inc tmp6
        lda tmp6
        cmp #SYSTEMS-1
        bne --
        lda #<txt_pw_bad
        ldx #>txt_pw_bad
        ldy #LRED
pe_say
        sta ptr3
        stx ptr3+1
        sty text_col
        ldy #16
        jsr print_centre
        jmp wait_fire
pe_n   !byte 0
pe_buf !fill 4, 0
