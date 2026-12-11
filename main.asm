; Warp Junction - a hyperspace traffic control game for the Commodore 64
;
; Build: acme -f cbm -o warp-junction.prg main.asm
; Self-test: -DAUTOPLAY=1 plays the games of levels/selftest.asm with their
; recorded gate flips and checks each ending against tools/wj.

!source "defs.asm"

* = $0801
        !word basic_end, 10
        !byte $9e
        !text "2064"
        !byte 0
basic_end
        !word 0

* = $0810
start
        sei
        cld
        lda #MAP_NOBASIC
        sta CPU_PORT
        jsr screen_init
        jsr sound_init
        lda #0
        sta frame_count
        sta frame_count+1
        jsr gen_ships
        jsr irq_init
!ifdef AUTOPLAY {
        jmp selftest
}
        lda #0
        sta lv_index
-       lda lv_index                    ; for now: the campaign, one level after the other
        jsr campaign_ptr
        lda #<system_names
        sta status_label
        lda #>system_names
        sta status_label+1
        jsr play_level
        lda #60
        jsr wait_frames
        lda outcome
        cmp #WON
        bne -
        inc lv_index
        lda lv_index
        cmp #CAMPAIGN_LEVELS
        bcc -
        lda #0
        sta lv_index
        jmp -

; campaign_ptr: ptr1 = campaign level A
campaign_ptr
        sta tmp1
        lda #<campaign_levels
        sta ptr1
        lda #>campaign_levels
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
+       rts
lv_index !byte 0

!source "irq.asm"
!source "input.asm"
!source "sound.asm"
!source "screen.asm"
!source "sim.asm"
!source "render.asm"
!source "game.asm"
!ifdef AUTOPLAY {
!source "selftest.asm"
}
!if * > CHARSET { !error "the program runs into the character set" }

* = CHARSET
!source "gfx/charset.asm"

* = DATA
!source "levels/levels.asm"
!ifdef AUTOPLAY {
!source "levels/selftest.asm"
}
