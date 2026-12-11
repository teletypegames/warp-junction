; Warp Junction - drawing the junction: the map, the ships, the gates, the HUD
;
; Ships are drawn with characters only (no hardware sprites, so the Plus/4 port
; keeps the same drawing): a ship moves in 2-pixel steps, and gen_ships makes
; the three shifted copies of every ship shape from the Paint character set.

GEN_SHAPES  = 12                        ; normal E W S N, courier E W S N, barge E W S N
COL_EDGE    = BLUE
COL_STAR    = DGREY
COL_ARROW   = DGREY
COL_HUD     = LGREY
COL_VALUE   = WHITE
COL_CURSOR  = WHITE
STARS       = 70

; gen_ships: the shifted ship characters CH_GEN.. from the base shapes
gen_ships
        lda #0
        sta gk
gk_loop
        ldx gk
        lda gs_base,x
        jsr char_addr
        lda ptr1
        sta gsrc
        lda ptr1+1
        sta gsrc+1
        lda gs_cells,x
        sta gn
        lda #1
        sta gsft
gs_loop
        lda gk                          ; the first character of shift gsft
        asl
        clc
        adc gk
        adc gsft
        tax
        lda gen_first-1,x
        jsr char_addr                   ; ptr1 = the destination
        lda gsrc
        sta ptr2
        lda gsrc+1
        sta ptr2+1
        lda gsft
        asl
        sta gp                          ; pixels
        lda gk
        and #2
        bne gs_vert
        lda #0                          ; horizontal: shift each pixel row right across n+1 cells
        sta gy
gh_row
        ldx #0
        ldy gy
-       lda (ptr2),y
        sta gbuf,x
        tya
        clc
        adc #8
        tay
        inx
        cpx gn
        bne -
        lda #0
        sta gbuf,x
        ldy gp
--      lsr gbuf
        ldx #1
-       ror gbuf,x
        inx
        cpx #4
        bne -
        dey
        bne --
        ldx #0
        ldy gy
-       lda gbuf,x
        sta (ptr1),y
        tya
        clc
        adc #8
        tay
        inx
        cpx gn
        bcc -
        beq -
        inc gy
        lda gy
        cmp #8
        bne gh_row
        jmp gs_next
gs_vert
        lda gn                          ; vertical: the n*8 rows moved down p rows in (n+1)*8
        asl
        asl
        asl
        sta gtot                        ; n * 8
        clc
        adc #8
        sta gy                          ; (n+1) * 8
        ldy #0
-       tya
        sec
        sbc gp
        bcc +
        cmp gtot
        bcs +
        sty gt
        tay
        lda (ptr2),y
        ldy gt
        jmp ++
+       lda #0
++      sta (ptr1),y
        iny
        cpy gy
        bne -
gs_next
        inc gsft
        lda gsft
        cmp #4
        beq +
        jmp gs_loop
+       inc gk
        lda gk
        cmp #GEN_SHAPES
        beq +
        jmp gk_loop
+       rts

; char_addr: ptr1 = the 8 bytes of character A
char_addr
        sta ptr1
        lda #0
        asl ptr1
        rol
        asl ptr1
        rol
        asl ptr1
        rol
        clc
        adc #>CHARSET
        sta ptr1+1
        rts

gs_base  !byte CH_SHIP, CH_SHIP+1, CH_SHIP+2, CH_SHIP+3, CH_SHIP+4, CH_SHIP+5, CH_SHIP+6, CH_SHIP+7
         !byte CH_BARGE, CH_BARGE+2, CH_BARGE+4, CH_BARGE+6
gs_cells !byte 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2
gen_first
!for k, 0, 7 { !for s, 1, 3 { !byte CH_GEN + k * 6 + (s - 1) * 2 } }
!for k, 0, 3 { !for s, 1, 3 { !byte CH_GEN + 48 + k * 9 + (s - 1) * 3 } }
!if CH_GEN + 48 + 4 * 9 != CH_GEN_END { !error "the shifted ships do not fill CH_GEN..CH_GEN_END" }
ship_col !byte WHITE, YELLOW, ORANGE

gk    !byte 0
gn    !byte 0
gsft  !byte 0
gp    !byte 0
gy    !byte 0
gt    !byte 0
gtot  !byte 0
gsrc  !word 0
gbuf  !fill 4, 0

; draw_map: the junction of the level in lvraw, after sim_load
draw_map
        jsr clear_screen
        lda lvraw+LV_SEED               ; stars from the level's seed, with a generator of their own
        eor #$5a
        sta star_rng
        lda #STARS
        sta tmp6
-       jsr star_rnd
        and #31
        cmp #23
        bcs -
        clc
        adc #1
        tay
--      jsr star_rnd
        and #63
        cmp #40
        bcs --
        tax
        jsr star_rnd
        and #3
        clc
        adc #CH_STAR
        pha
        lda #COL_STAR
        sta text_col
        pla
        jsr put_char
        dec tmp6
        bne -
        lda #COL_EDGE
        sta text_col
        ldx lvraw+LV_NH                 ; horizontal edges
        dex
        stx tmp6
dm_hedge
        ldx tmp6
        lda l_rc,x
        tay
        dey
        lda #CH_EDGE_UP
        jsr fill_row
        ldx tmp6
        lda l_rc,x
        tay
        iny
        lda #CH_EDGE_DN
        jsr fill_row
        dec tmp6
        bpl dm_hedge
        ldx lvraw+LV_NV                 ; vertical edges and the lane itself
        dex
        stx tmp6
dm_vedge
        lda tmp6
        clc
        adc lvraw+LV_NH
        tax
        lda l_rc,x
        tax
        dex
        lda #CH_EDGE_LT
        jsr fill_col
        lda tmp6
        clc
        adc lvraw+LV_NH
        tax
        lda l_rc,x
        tax
        inx
        lda #CH_EDGE_RT
        jsr fill_col
        lda tmp6
        clc
        adc lvraw+LV_NH
        tax
        lda l_rc,x
        tax
        lda #CH_SPACE
        jsr fill_col
        dec tmp6
        bpl dm_vedge
        ldx lvraw+LV_NH                 ; the horizontal lanes cut through the vertical edges
        dex
        stx tmp6
-       ldx tmp6
        lda l_rc,x
        tay
        lda #CH_SPACE
        jsr fill_row
        dec tmp6
        bpl -
        jsr draw_hud_labels
        lda #$ff
        ldx #MAX_GATES-1
-       sta g_dstate,x
        dex
        bpl -
        rts

star_rnd
        lda star_rng
        asl
        bcc +
        eor #$1d
+       sta star_rng
        rts
star_rng !byte 1

; fill_row: character A in text_col along row Y
fill_row
        sta tmp5
        ldx #0
        jsr set_pos
        ldy #39
-       lda tmp5
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        dey
        bpl -
        rts

; fill_col: character A in text_col down column X, rows 1 to 23
fill_col
        sta tmp5
        ldy #1
        jsr set_pos
        ldx #23
-       ldy #0
        lda tmp5
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        lda ptr1
        clc
        adc #40
        sta ptr1
        sta ptr2
        bcc +
        inc ptr1+1
        inc ptr2+1
+       dex
        bne -
        rts

; draw_ships: moves the ships on the screen to where the game has them
draw_ships
        ldx #MAX_SHIPS-1
dsh_erase
        lda s_used,x
        beq dsh_gone
        jsr ship_place
        lda s_dn,x
        beq dsh_store
        lda np
        cmp s_dlo,x
        bne +
        lda np+1
        cmp s_dhi,x
        bne +
        lda nch
        cmp s_dch,x
        beq dsh_keep
+       jsr ship_erase
dsh_store
        lda np
        sta s_dlo,x
        lda np+1
        sta s_dhi,x
        lda nch
        sta s_dch,x
        lda ncnt
        sta s_dn,x
        lda nstep
        sta s_dstep,x
        lda ncol
        sta s_dcol,x
        jmp dsh_keep
dsh_gone
        lda s_dn,x
        beq dsh_keep
        jsr ship_erase
        lda #0
        sta s_dn,x
dsh_keep
        dex
        bpl dsh_erase
        ldx #MAX_SHIPS-1                ; every ship again: an erased crossing may have hidden one
dsh_draw
        lda s_dn,x
        beq dsh_next
        sta tmp4
        lda s_dlo,x
        sta ptr1
        sta ptr2
        lda s_dhi,x
        sta ptr1+1
        clc
        adc #COLOFF
        sta ptr2+1
        lda s_dch,x
        sta tmp3
        ldy #0
-       lda tmp3
        sta (ptr1),y
        lda s_dcol,x
        sta (ptr2),y
        inc tmp3
        tya
        clc
        adc s_dstep,x
        tay
        dec tmp4
        bne -
dsh_next
        dex
        bpl dsh_draw
        rts

; ship_erase: blanks the cells ship X was drawn in
ship_erase
        lda s_dn,x
        sta tmp4
        lda s_dlo,x
        sta ptr1
        lda s_dhi,x
        sta ptr1+1
        ldy #0
-       lda #CH_SPACE
        sta (ptr1),y
        tya
        clc
        adc s_dstep,x
        tay
        dec tmp4
        bne -
        rts

; ship_place: where ship X is to be drawn: np (first cell), nch, ncnt, nstep, ncol
ship_place
        ldy s_lane,x
        lda l_fwd,y
        beq +
        lda s_d,x                       ; forward: the distance from the start
        jmp ++
+       lda l_len,y                     ; backward: from the far end
        sec
        sbc s_d,x
        sec
        sbc s_len,x
++      sta tmp1                        ; units from the top or left
        lda l_axis,y                    ; the shape: type * 4 + direction (E W S N)
        asl
        sta tmp2
        lda l_fwd,y
        eor #1
        ora tmp2
        sta tmp2
        lda s_type,x
        asl
        asl
        ora tmp2
        sta tmp2
        lda s_len,x
        lsr
        lsr
        sta ncnt
        lda s_type,x
        tay
        lda ship_col,y
        sta ncol
        lda tmp1
        and #3
        bne +
        ldy tmp2                        ; on a cell boundary: the base shape
        lda gs_base,y
        sta nch
        jmp ++
+       sta tmp3                        ; shifted: gen_first[shape * 3 + shift - 1]
        lda tmp2
        asl
        adc tmp2
        adc tmp3
        tay
        lda gen_first-1,y
        sta nch
        inc ncnt
++      lda tmp1
        lsr
        lsr
        sta tmp1                        ; the cell
        ldy s_lane,x
        lda l_axis,y
        bne +
        lda #1
        sta nstep
        lda l_rc,y                      ; row l_rc, column cell
        tay
        lda row_lo,y
        clc
        adc tmp1
        sta np
        lda row_hi,y
        adc #0
        sta np+1
        rts
+       lda #40
        sta nstep
        lda l_rc,y                      ; row 1 + cell, column l_rc
        sta tmp2
        ldy tmp1
        lda row_lo+1,y
        clc
        adc tmp2
        sta np
        lda row_hi+1,y
        adc #0
        sta np+1
        rts

np    !word 0
nch   !byte 0
ncnt  !byte 0
nstep !byte 0
ncol  !byte 0

; draw_gates: the four pylons of each gate: open way, flipping, and the meter as a colour
draw_gates
        ldx ngates
        dex
dg_loop
        lda g_timer,x                   ; the state: 0 open across, 1 open down, 2 flipping
        beq +
        lda #2
        bne ++
+       lda g_open,x
++      sta tmp1
        ldy g_meter,x
        lda meter_col,y
        sta tmp2
        lda g_flare,x
        beq +
        lda frame_count
        and #8
        beq +
        lda #PURPLE
        sta tmp2
+       cpx cur_gate
        bne +
        lda frame_count
        and #16
        beq +
        lda #COL_CURSOR
        sta tmp2
+       lda tmp2                        ; the key: colour * 4 + state
        asl
        asl
        ora tmp1
        cmp g_dstate,x
        beq dg_next
        sta g_dstate,x
        stx gi
        lda tmp1
        asl
        asl
        clc
        adc #CH_PYLON
        sta tmp3
        lda tmp2
        sta text_col
        ldy g_row,x
        dey
        lda g_col,x
        tax
        dex
        jsr set_pos
        ldy #0
        jsr pylon_pair
        ldx gi
        ldy g_row,x
        iny
        lda g_col,x
        tax
        dex
        jsr set_pos
        jsr pylon_pair
        ldx gi
dg_next
        dex
        bpl dg_loop
        rts

; pylon_pair: two pylons, character tmp3 and the next, at ptr1 and ptr1+2; tmp3 moves on by 2
pylon_pair
        ldy #0
        lda tmp3
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        ldy #2
        inc tmp3
        lda tmp3
        sta (ptr1),y
        lda text_col
        sta (ptr2),y
        inc tmp3
        rts

meter_col
!for m, 0, METER_MAX {
  !if m < 12 { !byte LGREEN } else { !if m < 24 { !byte YELLOW } else { !if m < 36 { !byte ORANGE } else { !byte RED } } }
}

; draw_lanes: the sign where each lane enters: a meteor swarm, ships waiting, or an arrow
draw_lanes
        ldx nlanes
        dex
dl_loop
        stx li
        lda l_frozen,x
        beq +
        lda #BROWN
        sta text_col
        lda #CH_METEOR
        jmp dl_put
+       lda l_pend,x
        beq +
        tay
        lda pend_col,y
        sta text_col
        tya
        clc
        adc #CH_ZERO
        jmp dl_put
+       lda #COL_ARROW
        sta text_col
        lda l_axis,x
        asl
        ora l_fwd,x
        tay
        lda arrow_ch,y
dl_put
        pha
        ldx li
        lda l_axis,x
        bne +
        lda l_rc,x                      ; across: the edge above the lane, at the side it enters
        tay
        dey
        lda l_fwd,x
        beq ++
        ldx #0
        jmp dl_go
++      ldx #39
        jmp dl_go
+       ldy #1                          ; down or up: the left edge, at the end it enters
        lda l_fwd,x
        bne +
        ldy #23
+       lda l_rc,x
        tax
        dex
dl_go
        pla
        jsr put_char
        ldx li
        dex
        bpl dl_loop
        rts

arrow_ch !byte CH_ARROW+1, CH_ARROW, CH_ARROW+3, CH_ARROW+2  ; across W/E, down N/S: by axis * 2 + forward
pend_col !byte DGREY, LGREEN, LGREEN, LGREEN, YELLOW, YELLOW, YELLOW, LRED, LRED, LRED

; draw_hud_labels: the fixed words of the top and bottom rows
draw_hud_labels
        lda #COL_HUD
        sta text_col
        lda #0
        sta tmp1
        sta tmp2
        lda #<hud_score
        ldx #>hud_score
        jsr print_at
        lda #13
        sta tmp1
        lda #<hud_ships
        ldx #>hud_ships
        jsr print_at
        lda #COL_VALUE
        sta text_col
        lda #23
        sta tmp1
        lda #3
        sta tmp5
        lda lvraw+LV_QUOTA
        ldx lvraw+LV_QUOTA+1
        jsr print_num
        lda #COL_HUD
        sta text_col
        lda #27
        sta tmp1
        lda level_label
        ldx level_label+1
        jsr print_at
        lda #24
        sta tmp2
        lda #0
        sta tmp1
        lda status_label
        ldx status_label+1
        jmp print_at

hud_score !scr "score", 0
hud_ships !scr "ships    /", 0

level_label  !word hud_blank         ; set by the game: the text of the top right and of the bottom row
status_label !word hud_blank
hud_blank    !byte 0

; draw_hud: the numbers of the top row and the danger bar
draw_hud
        lda #COL_VALUE
        sta text_col
        lda #0
        sta tmp2
        lda #6
        sta tmp1
        lda #5
        sta tmp5
        lda score
        ldx score+1
        jsr print_num
        lda #19
        sta tmp1
        lda #3
        sta tmp5
        lda delivered
        ldx delivered+1
        jsr print_num
        lda #0                          ; the fullest meter
        ldx ngates
        dex
-       cmp g_meter,x
        bcs +
        lda g_meter,x
+       dex
        bpl -
        sta tmp6
!ifdef DEBUGFRAME {
        lda #34
        sta tmp1
        lda #5
        sta tmp5
        lda frame
        ldx frame+1
        jsr print_num
        lda #34
        sta tmp1
        lda #1
        sta tmp2
        lda frame_count
        ldx frame_count+1
        jsr print_num
}
        ldy tmp6
        lda meter_col,y
        sta text_col
        lda #0
        sta tmp3
-       lda tmp6                        ; six cells of 8 meter steps
        sec
        sbc tmp3
        bcs +
        lda #0
+       cmp #8
        bcc +
        lda #8
+       lsr
        clc
        adc #CH_BAR
        pha
        lda tmp3
        lsr
        lsr
        lsr
        clc
        adc #33
        tax
        ldy #24
        pla
        jsr put_char
        lda tmp3
        clc
        adc #8
        sta tmp3
        cmp #METER_MAX
        bne -
        rts
