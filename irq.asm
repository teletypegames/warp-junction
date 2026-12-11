; Warp Junction - the raster interrupt at the bottom of the screen: sound and the frame tick

irq_init
        sei
        lda #$7f
        sta CIA1_ICR
        sta CIA2_ICR
        lda CIA1_ICR
        lda CIA2_ICR
        lda #<irq_bottom
        sta IRQVEC
        lda #>irq_bottom
        sta IRQVEC+1
        lda #RASTER_BOT
        sta VIC_RASTER
        lda #CR1_ON
        sta VIC_CR1
        lda #1
        sta VIC_IRQEN
        lda #$ff
        sta VIC_IRQ
        cli
        rts

irq_bottom
        lda #$ff
        sta VIC_IRQ
        jsr sound_tick
        inc frame_count
        bne +
        inc frame_count+1
+       lda #1
        sta frame_flag
        jmp IRQ_EXIT

; wait_frame: waits for the next bottom interrupt
wait_frame
        lda #0
        sta frame_flag
-       lda frame_flag
        beq -
        rts

; wait_frames: waits A frames
wait_frames
        sta tmp5
-       jsr wait_frame
        dec tmp5
        bne -
        rts
