; Warp Junction - the rule book, frame by frame, the same as tools/wj/sim
;
; sim_load copies a level (ptr1) and sets the game up, sim_flip flips gate A,
; sim_step plays one frame. The state lives at BUF (defs.asm).

; rnd: the 16-bit xorshift (7, 9, 8); A = the low byte of the new state
rnd
        lda rng+1                       ; x ^= x << 7
        lsr
        lda rng
        ror
        eor rng+1
        sta tmp6
        lda rng
        ror
        and #$80
        eor rng
        sta rng
        lda tmp6
        sta rng+1
        lsr                             ; x ^= x >> 9
        eor rng
        sta rng
        eor rng+1                       ; x ^= x << 8
        sta rng+1
        lda rng
        rts

; below: A = (rnd * A) >> 8, a number in 0..A-1
below
        sta mulb
        jsr rnd
        sta mula
        lda #0
        ldx #8
-       lsr mula
        bcc +
        clc
        adc mulb
+       ror
        ror tmp6
        dex
        bne -
        rts

; sim_load: copies the LV_SIZE bytes at ptr1 and sets the game up as sim.NewGame does
sim_load
        ldy #LV_SIZE-1
-       lda (ptr1),y
        sta lvraw,y
        dey
        bpl -
        lda lvraw+LV_SEED
        sta rng
        lda lvraw+LV_SEED+1
        sta rng+1
        lda #0
        sta frame
        sta frame+1
        sta score
        sta score+1
        sta delivered
        sta delivered+1
        sta rampcnt
        sta outcome
        lda lvraw+LV_IVSTART
        sta iv
        lda #FLARE_FIRST
        sta flarecd
        lda #METEOR_FIRST
        sta meteorcd
        ldx #MAX_SHIPS-1
        lda #0
-       sta s_used,x
        sta s_dn,x
        dex
        bpl -
        lda lvraw+LV_NH                 ; ngates = nh * nv, nlanes = nh + nv
        clc
        adc lvraw+LV_NV
        sta nlanes
        lda #0
        ldx lvraw+LV_NH
-       clc
        adc lvraw+LV_NV
        dex
        bne -
        sta ngates
        ldx #MAX_GATES-1
-       lda #0
        sta g_open,x
        sta g_timer,x
        sta g_occ,x
        sta g_meter,x
        sta g_flare,x
        sta g_q0,x
        sta g_q1,x
        sta g_cour,x
        lda #$ff
        sta g_dstate,x
        dex
        bpl -
        ldx #0                          ; gate tables: g_h, g_v, row, column
        ldy #0
-       sty tmp1                        ; h
        lda #0
        sta tmp2                        ; v
--      lda tmp1
        sta g_h,x
        lda tmp2
        sta g_v,x
        ldy tmp1
        lda lvraw+LV_H,y
        and #$7f
        sta g_row,x
        ldy tmp2
        lda lvraw+LV_V,y
        and #$7f
        sta g_col,x
        inx
        inc tmp2
        lda tmp2
        cmp lvraw+LV_NV
        bne --
        ldy tmp1
        iny
        cpy lvraw+LV_NH
        bne -
        lda #0                          ; the horizontal lanes
        sta li
sl_hlane
        ldx li
        lda #0
        sta l_axis,x
        sta l_n,x
        sta l_pend,x
        sta l_frozen,x
        lda #$ff
        sta l_dpend,x
        sta l_dfroz,x
        lda #H_LEN
        sta l_len,x
        lda lvraw+LV_NV
        sta l_ng,x
        lda lvraw+LV_H,x
        and #$7f
        sta l_rc,x
        lda lvraw+LV_H,x
        rol
        rol
        and #1
        sta l_fwd,x
        txa
        asl
        asl
        asl
        sta lg
        lda #0
        sta kk
-       lda kk                          ; v = east ? k : nv-1-k
        ldx li
        ldy l_fwd,x
        bne +
        lda lvraw+LV_NV
        sec
        sbc #1
        sbc kk
+       sta tmp2
        tay
        lda lvraw+LV_V,y                ; pos = east ? 4c : 160-4c-4
        and #$7f
        asl
        asl
        ldx li
        ldy l_fwd,x
        bne +
        eor #$ff
        sec
        adc #H_LEN-4
+       pha
        lda kk
        clc
        adc lg
        tay
        pla
        sta l_gpos,y
        lda #0                          ; gate = h * nv + v
        ldx li
        beq +
--
        clc
        adc lvraw+LV_NV
        dex
        bne --
+       clc
        adc tmp2
        sta l_gates,y
        inc kk
        lda kk
        cmp lvraw+LV_NV
        bne -
        inc li
        lda li
        cmp lvraw+LV_NH
        beq +
        jmp sl_hlane
+       lda #0                          ; the vertical lanes
        sta tmp4                        ; v
sl_vlane
        lda lvraw+LV_NH
        clc
        adc tmp4
        sta li
        tax
        lda #1
        sta l_axis,x
        lda #0
        sta l_n,x
        sta l_pend,x
        sta l_frozen,x
        lda #$ff
        sta l_dpend,x
        sta l_dfroz,x
        lda #V_LEN
        sta l_len,x
        lda lvraw+LV_NH
        sta l_ng,x
        ldy tmp4
        lda lvraw+LV_V,y
        and #$7f
        sta l_rc,x
        lda lvraw+LV_V,y
        rol
        rol
        and #1
        sta l_fwd,x
        txa
        asl
        asl
        asl
        sta lg
        lda #0
        sta kk
-       lda kk                          ; h = south ? k : nh-1-k
        ldx li
        ldy l_fwd,x
        bne +
        lda lvraw+LV_NH
        sec
        sbc #1
        sbc kk
+       sta tmp1
        tay
        lda lvraw+LV_H,y                ; pos = south ? 4(r-1) : 92-4(r-1)-4
        and #$7f
        sec
        sbc #1
        asl
        asl
        ldx li
        ldy l_fwd,x
        bne +
        eor #$ff
        sec
        adc #V_LEN-4
+       pha
        lda kk
        clc
        adc lg
        tay
        pla
        sta l_gpos,y
        lda #0                          ; gate = h * nv + v
        ldx tmp1
        beq +
--      clc
        adc lvraw+LV_NV
        dex
        bne --
+       clc
        adc tmp4
        sta l_gates,y
        inc kk
        lda kk
        cmp lvraw+LV_NH
        bne -
        inc tmp4
        lda tmp4
        cmp lvraw+LV_NV
        beq +
        jmp sl_vlane
+       lda #0                          ; first spawns: (rnd & 15) + 1
        sta li
-       jsr rnd
        and #15
        clc
        adc #1
        ldx li
        sta l_spawn,x
        inc li
        lda li
        cmp nlanes
        bne -
        rts

; sim_flip: flips gate A; C set when the gate took it
sim_flip
        tax
        lda g_timer,x
        beq +
        clc
        rts
+       lda g_open,x
        eor #1
        sta g_open,x
        lda #SWITCH_TIME
        ldy g_flare,x
        beq +
        lda #FLARE_SWITCH
+       sta g_timer,x
        sec
        rts

; sim_step: one frame
sim_step
        lda outcome
        beq +
        rts
+       ldx ngates
        dex
-       lda g_timer,x                   ; timers: a flip ends when the gate cell is empty
        beq +
        cmp #1
        bne ++
        lda g_occ,x
        bne +
++      dec g_timer,x
+       lda #0
        sta g_occ,x
        sta g_q0,x
        sta g_q1,x
        sta g_cour,x
        dex
        bpl -
        lda frame
        sta stamp
        lda #0
        sta li
ss_lane
        lda li
        asl
        asl
        asl
        sta lg
        lda li                          ; lp = l_ships + li * 32
        lsr
        lsr
        lsr
        sta lp+1
        lda li
        asl
        asl
        asl
        asl
        asl
        clc
        adc #<l_ships
        sta lp
        lda lp+1
        adc #>l_ships
        sta lp+1
        lda #0
        sta kk
ss_ship
        ldx li
        lda kk
        cmp l_n,x
        bcs ss_next
        tay
        lda (lp),y
        sta si
        tax
        lda s_stamp,x
        cmp stamp
        bne +
        inc kk
        jmp ss_ship
+       lda stamp
        sta s_stamp,x
        jsr move_ship
        bcc ss_ship
        inc kk
        jmp ss_ship
ss_next
        inc li
        lda li
        cmp nlanes
        bne ss_lane
        lda frame
        and #3
        bne +
        jsr sim_tick
+       jsr sim_pending
        lda frame
        and #7
        bne +
        jsr sim_meters
+       ldx ngates                      ; a full meter loses
        dex
-       lda g_meter,x
        cmp #METER_MAX
        bcc +
        lda #LOST
        sta outcome
+       dex
        bpl -
        lda outcome
        bne ss_frame
        lda lvraw+LV_QUOTA
        ora lvraw+LV_QUOTA+1
        beq ss_frame
        lda delivered
        cmp lvraw+LV_QUOTA
        lda delivered+1
        sbc lvraw+LV_QUOTA+1
        bcc ss_frame
        lda #WON
        sta outcome
        lda #0                          ; bonus: what the meters have left
        sta tmp1
        sta tmp2
        ldx ngates
        dex
-       lda #METER_MAX
        sec
        sbc g_meter,x
        clc
        adc tmp1
        sta tmp1
        bcc +
        inc tmp2
+       dex
        bpl -
        lda tmp1
        ldx tmp2
        jsr add_score
ss_frame
        inc frame
        bne +
        inc frame+1
+       lda frame
        and frame+1
        cmp #$ff
        bne +
        lda outcome
        bne +
        lda #LOST
        sta outcome
+       rts

; add_score: score += X:A, held at $ffff
add_score
        clc
        adc score
        sta score
        txa
        adc score+1
        sta score+1
        bcc +
        lda #$ff
        sta score
        sta score+1
+       rts

; move_ship: moves ship si, the kk-th on lane li. C set when it stays on the lane.
move_ship
        ldx si
        ldy li
        lda l_frozen,y
        beq +
        lda #1                          ; a meteor swarm holds the lane
        sta s_wait,x
        sta s_stop,x
        jmp ms_turn
+       lda s_type,x                    ; does it move this frame?
        cmp #T_COURIER
        beq ms_go
        cmp #T_BARGE
        beq +
        lda frame
        and #1
        beq ms_go
        jmp ms_turn
+       lda frame
        and #3
        beq ms_go
        jmp ms_turn
ms_go
        lda l_len,y
        sta limit
        ldy kk                          ; behind a ship: its rear minus the gap
        beq +
        dey
        lda (lp),y
        tay
        lda s_d,y
        sec
        sbc #GAP
        sta limit
+       ldy li
        lda s_ng,x                      ; a closed gate ahead
        cmp l_ng,y
        bcs +
        clc
        adc lg
        tay
        lda l_gates,y
        sty tmp1
        tay
        lda g_timer,y
        bne ++
        lda g_open,y
        ldy li
        cmp l_axis,y
        beq +
++      ldy tmp1
        lda l_gpos,y
        cmp limit
        bcs +
        sta limit
+       lda s_turn,x                    ; a ship that turns waits in its gate
        cmp #NO_GATE
        beq +
        cmp s_ng,x
        bcs +
        clc
        adc lg
        tay
        lda l_gpos,y
        clc
        adc s_len,x
        cmp limit
        bcs +
        sta limit
+       lda s_d,x                       ; d + len + 1 <= limit
        clc
        adc s_len,x
        cmp limit
        bcs +
        inc s_d,x
        lda #0
        sta s_wait,x
        beq ++
+       lda #1
        sta s_wait,x
        sta s_stop,x
++      ldy li                          ; into the next gate
        lda s_ng,x
        cmp l_ng,y
        bcs ms_turn
        clc
        adc lg
        tay
        lda s_d,x
        clc
        adc s_len,x
        sec
        sbc #1
        cmp l_gpos,y                    ; d + len > gpos  <=>  d + len - 1 >= gpos
        bcc ms_turn
        inc s_ng,x
        inc s_pass,x
ms_turn
        lda s_turn,x
        cmp #NO_GATE
        beq ms_exit
        cmp s_ng,x
        bcs ms_exit
        clc
        adc lg
        tay
        lda l_gpos,y
        cmp s_d,x
        bne ms_exit
        jsr try_turn
        bcc ms_exit
        clc
        rts
ms_exit
        ldx si
        ldy li
        lda s_d,x
        clc
        adc s_len,x
        cmp l_len,y
        bcc +
        jsr ship_exit
        clc
        rts
+       jsr count_ship
        sec
        rts

; count_ship: ship si on lane li (lg = li * 8) adds to its gate's queue and marks the gate it is in
count_ship
        ldx si
        ldy li
        lda s_wait,x
        beq cs_occ
        lda s_ng,x
        cmp l_ng,y
        bcs cs_occ
        clc
        adc lg
        tay
        lda l_gates,y
        tay
        sty gi
        ldy li
        lda l_axis,y
        ldy gi
        cmp #0
        bne +
        lda g_q0,y
        cmp #$ff
        beq ++
        clc
        adc #1
        sta g_q0,y
        jmp ++
+       lda g_q1,y
        cmp #$ff
        beq ++
        clc
        adc #1
        sta g_q1,y
++      lda s_type,x
        cmp #T_COURIER
        bne cs_occ
        lda #1
        sta g_cour,y
cs_occ
        lda s_ng,x
        beq +
        clc
        adc lg
        tay
        dey
        lda l_gpos,y                    ; d < gpos + 4
        clc
        adc #4
        sta tmp1
        lda s_d,x
        cmp tmp1
        bcs +
        lda l_gates,y
        tay
        lda #1
        sta g_occ,y
+       rts

; try_turn: ship si stands in its turning gate; moves it onto the crossing lane when there is room.
; C set when it turned.
try_turn
        ldx si
        lda s_turn,x
        clc
        adc lg
        tay
        lda l_gates,y
        sta tg
        tay
        ldx li                          ; the crossing lane
        lda l_axis,x
        bne +
        lda lvraw+LV_NH
        clc
        adc g_v,y
        jmp ++
+       lda g_h,y
++      sta ti
        asl
        asl
        asl
        sta tmp2                        ; ti * 8
        tax
        ldy #0
-       lda l_gates,x
        cmp tg
        beq +
        inx
        iny
        bne -
+       sty tmp3                        ; idx
        lda l_gpos,x
        sta tpos
        lda ti                          ; tp = l_ships + ti * 32
        lsr
        lsr
        lsr
        sta tp+1
        lda ti
        asl
        asl
        asl
        asl
        asl
        clc
        adc #<l_ships
        sta tp
        lda tp+1
        adc #>l_ships
        sta tp+1
        ldx ti
        lda l_n,x
        sta tmp4
        ldy #0                          ; j: the first ship behind the gate
-       cpy tmp4
        beq +
        lda (tp),y
        tax
        lda s_d,x
        cmp tpos
        bcc +
        iny
        bne -
+       sty jj
        cpy #0
        beq tt_room
        dey                             ; the ship ahead needs pos + len + gap
        lda (tp),y
        tax
        ldy si
        lda tpos
        clc
        adc s_len,y
        adc #GAP
        sta tmp1
        lda s_d,x
        cmp tmp1
        bcs tt_room
        clc
        rts
tt_room
        jsr lane_remove
        ldy tmp4                        ; insert at jj on the crossing lane
-       cpy jj
        beq +
        dey
        lda (tp),y
        iny
        sta (tp),y
        dey
        jmp -
+       lda si
        sta (tp),y
        ldx ti
        inc l_n,x
        ldx si
        lda ti
        sta s_lane,x
        lda tpos
        sta s_d,x
        lda tmp3
        clc
        adc #1
        sta s_ng,x
        lda #NO_GATE
        sta s_turn,x
        lda li                          ; count it on the new lane
        pha
        lda lg
        pha
        lda ti
        sta li
        lda tmp2
        sta lg
        jsr count_ship
        pla
        sta lg
        pla
        sta li
        sec
        rts

; lane_remove: takes the kk-th ship off lane li
lane_remove
        ldx li
        lda l_n,x
        sta tmp5
        dec l_n,x
        ldy kk
-       iny
        cpy tmp5
        beq +
        lda (lp),y
        dey
        sta (lp),y
        iny
        bne -
+       rts

; ship_exit: ship si leaves the screen: points, the count, the ramp
ship_exit
        jsr lane_remove
        ldx si
        lda #0
        sta s_used,x
        ldy s_type,x
        lda pts_type,y
        ldy s_stop,x
        bne +
        ldy s_pass,x
        cpy #2
        bcc +
        clc
        adc #PTS_GREEN
+       ldx #0
        jsr add_score
        inc delivered
        bne +
        inc delivered+1
        bne +
        dec delivered                   ; held at $ffff
        dec delivered+1
+       inc rampcnt
        lda rampcnt
        cmp lvraw+LV_RAMP
        bcc +
        lda #0
        sta rampcnt
        lda iv
        cmp lvraw+LV_IVMIN
        beq +
        bcc +
        dec iv
+       rts

pts_type !byte PTS_NORMAL, PTS_COURIER, PTS_BARGE

; sim_tick: every fourth frame: events, meteor and flare timers, spawns
sim_tick
        lda lvraw+LV_FLAGS
        and #FLAG_FLARE
        beq +
        dec flarecd
        bne +
        lda ngates
        jsr below
        tax
        lda #FLARE_TICKS
        sta g_flare,x
        jsr rnd
        and #127
        clc
        adc #FLARE_EVERY
        sta flarecd
+       ldx ngates
        dex
-       lda g_flare,x
        beq +
        dec g_flare,x
+       dex
        bpl -
        lda lvraw+LV_FLAGS
        and #FLAG_METEOR
        beq +
        dec meteorcd
        bne +
        lda nlanes
        jsr below
        tax
        lda #METEOR_TICKS
        sta l_frozen,x
        jsr rnd
        and #127
        clc
        adc #METEOR_EVERY
        sta meteorcd
+       lda #0
        sta li
st_lane
        ldx li
        lda l_frozen,x
        beq +
        dec l_frozen,x
+       lda l_spawn,x
        beq +
        dec l_spawn,x
+       lda l_spawn,x
        bne ++
        lda l_pend,x
        cmp #MAX_PENDING
        bcs +
        inc l_pend,x
+       jsr rnd
        and lvraw+LV_JITTER
        clc
        adc iv
        ldx li
        sta l_spawn,x
++      lda l_pend,x
        beq +
        lda l_frozen,x
        bne +
        jsr spawn
+       inc li
        lda li
        cmp nlanes
        bne st_lane
        rts

; spawn: a waiting ship enters lane li if there is room and a free slot
spawn
        ldx li
        lda l_n,x
        beq +
        sta tmp1
        txa                             ; the last ship on the lane: index li*32 + n - 1
        asl
        asl
        asl
        asl
        asl
        clc
        adc tmp1
        tay
        dey
        lda li
        cmp #8
        bcc ++
        lda l_ships+256,y
        jmp +++
++      lda l_ships,y
+++     tay
        lda s_d,y
        cmp #8+GAP
        bcs +
        rts
+       ldx #0
-       lda s_used,x
        beq +
        inx
        cpx #MAX_SHIPS
        bne -
        rts
+       stx si
        jsr rnd
        ldy #T_NORMAL
        cmp lvraw+LV_COURIER
        bcs +
        ldy #T_COURIER
        bne ++
+       sta tmp1                        ; r < courier + barge, as a 9-bit sum
        lda lvraw+LV_COURIER
        clc
        adc lvraw+LV_BARGE
        bcs +
        cmp tmp1
        beq ++
        bcc ++
+       ldy #T_BARGE
++      ldx si
        tya
        sta s_type,x
        lda #4
        cpy #T_BARGE
        bne +
        lda #8
+       sta s_len,x
        lda #1
        sta s_used,x
        lda li
        sta s_lane,x
        lda frame
        sta s_stamp,x
        lda #0
        sta s_d,x
        sta s_ng,x
        sta s_pass,x
        sta s_wait,x
        sta s_stop,x
        sta s_dn,x
        lda #NO_GATE
        sta s_turn,x
        cpy #T_NORMAL
        bne +
        jsr rnd
        cmp lvraw+LV_TURN
        bcs +
        ldx li
        lda l_ng,x
        jsr below
        ldx si
        sta s_turn,x
+       ldx li                          ; append to the lane
        lda l_n,x
        sta tmp1
        txa
        asl
        asl
        asl
        asl
        asl
        clc
        adc tmp1
        tay
        lda si
        cpx #8
        bcc +
        sta l_ships+256,y
        jmp ++
+       sta l_ships,y
++      inc l_n,x
        dec l_pend,x
        rts

; sim_pending: the ships waiting off screen join the queue of their lane's first gate
sim_pending
        ldx #0
-       lda l_pend,x
        beq ++
        sta tmp1
        txa
        asl
        asl
        asl
        tay
        lda l_gates,y
        tay
        lda l_axis,x
        bne +
        lda g_q0,y
        clc
        adc tmp1
        bcc +++
        lda #$ff
+++     sta g_q0,y
        jmp ++
+       lda g_q1,y
        clc
        adc tmp1
        bcc +++
        lda #$ff
+++     sta g_q1,y
++      inx
        cpx nlanes
        bne -
        rts

; sim_meters: every eighth frame: a queue over the limit fills its gate's meter, a short one drains it
sim_meters
        ldx ngates
        dex
-       lda g_q0,x
        cmp g_q1,x
        bcs +
        lda g_q1,x
+       sec
        sbc lvraw+LV_LIMIT
        beq +
        bcc +
        clc                             ; m += q - limit
        adc g_meter,x
        bcs sm_full
        sta tmp1
        jmp ++
+       lda g_meter,x
        beq +
        sec
        sbc #1
+       sta tmp1
++      lda g_cour,x
        beq +
        lda tmp1
        clc
        adc #2
        bcs sm_full
        sta tmp1
+       lda tmp1
        cmp #METER_MAX
        bcc +
sm_full lda #METER_MAX
+       sta g_meter,x
        dex
        bpl -
        rts
