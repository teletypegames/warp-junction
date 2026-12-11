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
        jsr irq_init
!ifdef AUTOPLAY {
        jmp selftest
}
        jmp *

!source "irq.asm"
!source "input.asm"
!source "sound.asm"
!source "screen.asm"
!source "sim.asm"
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
