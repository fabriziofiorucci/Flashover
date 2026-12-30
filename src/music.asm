; ---------------------------------------------------------------------------
;  music: 125 beats a minute, 6 frames a step, 96 frames a bar.
;  Voice 1: arpeggios and tunes, written as degrees of the bar's chord.
;  Voice 2: kick, snare, hat and bass taking turns.
; ---------------------------------------------------------------------------
VOL     = 8
music   dec mt
        beq +
        jmp mplay
+       lda #6
        sta mt
        ldy step
        lda (mp),y
        beq _v2                 ; 0: hold
        cmp #$ff
        bne +
        lda #0                  ; rest
        sta v1f
        beq _v2
+       tax
        and #$f8
        ora #1
        sta v1f
        txa
        and #7
        sta v1n
        lda #0
        sta v1t
_v2     lda (dp),y
        beq _adv
        ldx #0
        stx v2t
        cmp #5
        bcc _dr
        sec                     ; bass: 5 root, 5+n semitones above
        sbc #5
        clc
        adc croot
        sta v2n
        lda #4
_dr     sta v2k
        cmp #1
        bne +
        ldx #15
        stx kick
+       cmp #2
        bne _adv
        ldx #15
        stx snare
_adv    iny
        tya
        and #15
        sta step
        bne mplay
        inc bar
        dec barleft
        bne +
        inc done
        inc msc
        jsr section
        jmp mplay
+       jsr setbar

mplay   ; --- voice 1
        lda v1f
        beq _off1
        ldx v1t
        inc v1t
        and #$40                ; short note
        beq +
        cpx #4
        bcs _off1
+       lda v1f
        bpl _n1                 ; $80: arpeggio over three degrees
        txa
        lsr a
        and #3
        cmp #3
        bne +
        lda #1
+       clc
        adc v1n
        bne _n2
_n1     lda v1n
_n2     tax
        lda degr-1,x
        cpx #2                  ; thirds
        beq +
        cpx #5
        bne _n3
+       sec
        sbc cmin
_n3     clc
        adc croot
        ldx v1f
        pha
        txa
        and #$20                ; octave up
        beq +
        pla
        clc
        adc #12
        pha
+       pla
        tay
        lda frames              ; vibrato on held notes
        lsr a
        lsr a
        and #1
        ldx v1t
        cpx #12
        bcs +
        lda #0
+       clc
        adc ntlo,y
        sta $ff0e
        lda nthi,y
        ora rom12
        sta $ff12
        lda #$10+VOL
        bne _s1
_off1   lda $ff12
        and #3
        ora rom12
        sta $ff12
        lda #VOL
_s1     sta ig
        ; --- voice 2
        ldx v2t
        inc v2t
        ldy v2k
        beq _out
        dey
        bne _sn
        cpx #6                  ; kick: a falling tone
        bcs _tail
        lda klo,x
        sta $ff0f
        lda khi,x
        sta $ff10
        lda #$20
        bne _o2
_sn     dey
        bne _ha
        cpx #5
        bcs _out
        lda snhi,x
        sta $ff10
        lda #$40
        sta $ff0f
        lda #$40
        cpx #1                  ; its second frame is a tone
        bne _o2
        lda #$20
        bne _o2
_ha     dey
        bne _tn
        cpx #1
        bcs _out
        lda #$f0
        sta $ff0f
        lda #3
        sta $ff10
        lda #$40
        bne _o2
_tail   cpx #9
        bcs _out
        ldy croot
        bpl _t2
_tn     cpx #8
        bcs _out
        ldy v2n
_t2     lda ntlo,y
        sta $ff0f
        lda nthi,y
        sta $ff10
        lda #$20
_o2     ora ig
        sta ig
_out    lda ig
        sta $ff11
        rts
klo     .byte $80,$e0,$60,$20,$00,$00
khi     .byte 3,2,2,1,1,0
snhi    .byte 3,2,3,3,3

; a new section: scene msc
section ldx msc
        cpx #NSC
        bcc +
        ldx #0
        stx msc
+       lda secbar,x
        sta barleft
        lda #0
        sta bar
setbar  ldx msc
        lda bar                 ; the chord
        and #3
        ora secprg,x
        tay
        lda prog,y
        asl a
        lda prog,y
        and #$7f
        sta croot
        lda #0
        rol a
        sta cmin
        lda bar                 ; the tune: two bars of each
        and #2
        lsr a
        ora secmel,x
        jsr pata
        sta mp
        sty mp+1
        lda bar
        and #3
        cmp #3                  ; every fourth bar ends in a fill
        bne +
        lda secdrf,x
        bne _d
+       lda secdr,x
_d      jsr pata
        sta dp
        sty dp+1
        rts
pata    asl a
        asl a
        asl a
        asl a
        php
        clc
        adc #<pats
        sta ig
        lda #0
        adc #>pats
        plp
        adc #0
        tay
        lda ig
        rts

; bars and parts of every scene
;        melt erup magm spar obsi embe twis vent fire curt aftr
secbar  .byte 8, 12, 12, 10, 16, 12,  8, 12,  8,  8, 12
secprg  .byte 0,  4,  0,  8,  4, 12,  8,  0, 12,  4,  0
secmel  .byte 0,  2,  4,  6,  2,  8,  6,  4, 10,  2,  8
secdr   .byte 12,14, 14, 13, 14, 14, 15, 13, 14, 15, 13
secdrf  .byte 13,16, 16, 16, 16, 16, 16, 16, 16, 16, 16
MI=$80                          ; minor
prog    .byte 0+MI,8,3,10, 0+MI,0+MI,8,7, 5+MI,0+MI,8,7, 8,10,0+MI,3
degr    .byte 12,16,19,24,28,31,36,40,43,48
ar_=$80                           ; arpeggio
sh_=$40                           ; short
hi_=$20                           ; octave up
rst=$ff
pats    ; tunes 0-11
        .byte rst,0,0,0,0,0,0,0, 0,0,0,0,0,0,ar_+sh_+1,0
        .byte ar_+1,0,0,0,0,0,0,0, ar_+2,0,0,0,rst,0,sh_+4,sh_+3
        .byte sh_+hi_+1,rst,sh_+4,sh_+hi_+1, rst,sh_+4,sh_+hi_+2,rst, sh_+hi_+1,rst,sh_+4,sh_+3, sh_+4,rst,sh_+5,sh_+4
        .byte ar_+4,0,0,0, sh_+5,sh_+4,sh_+3,rst, ar_+4,0,0,sh_+4, sh_+5,rst,sh_+6,sh_+5
        .byte ar_+1,0,0,ar_+2, 0,0,ar_+3,0, ar_+1,0,0,ar_+2, 0,0,ar_+4,0
        .byte ar_+4,0,0,ar_+3, 0,0,ar_+2,0, 4,0,5,0, 6,0,5,0
        .byte sh_+1,sh_+3,sh_+4,sh_+6, sh_+7,sh_+6,sh_+4,sh_+3, sh_+1,sh_+3,sh_+4,sh_+6, sh_+7,sh_+6,sh_+4,sh_+3
        .byte sh_+7,sh_+4,sh_+6,sh_+3, sh_+5,sh_+2,sh_+4,sh_+1, sh_+7,sh_+4,sh_+6,sh_+3, sh_+5,sh_+6,sh_+7,sh_+7
        .byte 4,0,0,0, 6,0,5,0, 4,0,0,3, 0,0,2,0
        .byte 3,0,4,0, 5,0,6,0, 7,0,0,6, 0,0,5,4
        .byte sh_+4,sh_+4,rst,sh_+4, sh_+4,rst,sh_+5,sh_+4, sh_+4,sh_+4,rst,sh_+6, sh_+5,sh_+4,sh_+3,sh_+2
        .byte ar_+4,0,sh_+4,ar_+4, 0,sh_+4,ar_+5,0, ar_+4,0,sh_+4,ar_+4, 0,sh_+6,sh_+5,sh_+4
        ; drums and bass 12-16.  B = bass
bas=5
        .byte 1,0,0,0, 0,0,0,0, 1,0,0,0, 0,0,3,0
        .byte 1,3,bas,3, 1,3,bas,bas, 1,3,bas,3, 1,3,bas+12,bas
        .byte 1,bas,bas+12,bas, 2,bas,bas+12,1, bas,1,bas+12,bas, 2,bas,bas+12,bas+7
        .byte 1,bas,3,bas+12, 2,3,bas,bas+12, 1,1,bas,bas+12, 2,bas,bas+10,bas+12
        .byte 1,bas,bas+12,bas, 2,bas,bas+12,1, 1,2,bas+12,1, 2,2,2,2
        .include "tables/notes.inc"
