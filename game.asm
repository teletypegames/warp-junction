; Warp Junction - playing one junction
;
; play_level plays the level at ptr1 with the joystick: the cursor picks a gate,
; fire flips it. Every flip the gate takes goes into the replay at REPLAY
; (frame low, frame high, gate) for the leaderboard's check.

play_level
        jsr sim_load
        jsr draw_map
        lda #0
        sta cur_h
        sta cur_v
        sta cur_gate
        sta quit
        sta rflips
        sta rflips+1
        lda #<REPLAY
        sta rp
        lda #>REPLAY
        sta rp+1
        jsr draw_lanes
        jsr draw_hud
        jsr wait_release
pl_frame
        jsr wait_frame
        jsr read_input
        lda key
        cmp #KEY_STOP
        bne +
        lda #1
        sta quit
        lda #LOST
        sta outcome
        rts
+       jsr move_cursor
        lda joy_new
        and #JOY_FIRE
        bne +
        lda key
        cmp #KEY_SPACE
        bne ++
+       jsr flip_cursor
++      lda delivered
        sta pl_dl
        lda flarecd
        sta pl_fl
        lda meteorcd
        sta pl_me
        jsr sim_step
        lda flarecd                     ; an event or a ship out makes a sound
        cmp pl_fl
        beq +
        bcc +
        lda #SFX_FLARE
        jsr sfx
+       lda meteorcd
        cmp pl_me
        beq +
        bcc +
        lda #SFX_METEOR
        jsr sfx
+       lda delivered
        cmp pl_dl
        beq +
        lda #SFX_DELIVER
        jsr sfx
+
        jsr draw_ships
        jsr draw_gates
        lda frame
        and #3
        bne +
        jsr draw_lanes
+       lda frame
        and #7
        cmp #1
        bne +
        jsr draw_hud
+       lda outcome
        bne +
        jmp pl_frame
+       ldx #SFX_WIN
        cmp #WON
        beq +
        ldx #SFX_LOSE
+       txa
        jsr sfx
        jsr draw_lanes
        jsr draw_hud
        rts
pl_dl !byte 0
pl_fl !byte 0
pl_me !byte 0

quit !byte 0                            ; set when the player left with run/stop

; flip_cursor: flips the gate under the cursor and records it
flip_cursor
        lda cur_gate
        jsr sim_flip
        bcs ++
        lda #SFX_DENIED
        jmp sfx
++      lda #SFX_FLIP
        jsr sfx
        lda rp+1
        cmp #>REPLAY_END
        bcs +
        ldy #0
        lda frame
        sta (rp),y
        iny
        lda frame+1
        sta (rp),y
        iny
        lda cur_gate
        sta (rp),y
        lda rp
        clc
        adc #3
        sta rp
        bcc ++
        inc rp+1
++      inc rflips
        bne +
        inc rflips+1
+       rts

; move_cursor: the joystick or the cursor keys move the cursor from gate to gate
move_cursor
        lda joy_new
        sta tmp1
        lda key
        cmp #KEY_UP
        bne +
        lda #JOY_UP
        ora tmp1
        sta tmp1
+       lda key
        cmp #KEY_DOWN
        bne +
        lda #JOY_DOWN
        ora tmp1
        sta tmp1
+       lda key
        cmp #KEY_LEFT
        bne +
        lda #JOY_LEFT
        ora tmp1
        sta tmp1
+       lda key
        cmp #KEY_RIGHT
        bne +
        lda #JOY_RIGHT
        ora tmp1
        sta tmp1
+       lda tmp1
        beq mc_done
        and #JOY_UP
        beq +
        lda cur_h
        beq +
        dec cur_h
+       lda tmp1
        and #JOY_DOWN
        beq +
        ldx cur_h
        inx
        cpx lvraw+LV_NH
        bcs +
        stx cur_h
+       lda tmp1
        and #JOY_LEFT
        beq +
        lda cur_v
        beq +
        dec cur_v
+       lda tmp1
        and #JOY_RIGHT
        beq +
        ldx cur_v
        inx
        cpx lvraw+LV_NV
        bcs +
        stx cur_v
+       ldx cur_gate                    ; the old gate loses its highlight
        lda #$ff
        sta g_dstate,x
        lda #0
        ldx cur_h
        beq +
-       clc
        adc lvraw+LV_NV
        dex
        bne -
+       clc
        adc cur_v
        sta cur_gate
        tax
        lda #$ff
        sta g_dstate,x
mc_done
        rts
