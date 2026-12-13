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

!source "lib/acmelib/core/c64/screen/clear.asm"
!source "lib/acmelib/core/c64/screen/clear_rows.asm"
!source "lib/acmelib/core/c64/screen/text.asm"
!source "lib/acmelib/core/c64/screen/print_at.asm"
!source "lib/acmelib/core/c64/screen/centre.asm"
!source "lib/acmelib/core/c64/screen/dec.asm"
!source "lib/acmelib/core/c64/screen/hex.asm"
!source "lib/acmelib/core/c64/screen/rows.asm"
