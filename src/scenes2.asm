; ===========================================================================
;  scenes made of 40 x 50 coloured blocks: Magma, The vent, Wildfire
; ===========================================================================
CMA     = $0800                 ; colours of the upper half rows
CMB     = $1000                 ; and of the lower ones
PAL     = $1400                 ; palette, twice
UNR     = $0600                 ; generated code

; address of half row X in A (low) and Y (high)
hrow    txa
        lsr a                   ; row, carry = lower half
        php
        sta t
        asl a
        asl a
        adc t                   ; *5
        asl a                   ; *10, <= 240
        sta t
        lda #0
        asl t
        rol a
        asl t
        rol a
        plp
        bcs +
        adc #>CMA
        bcc _o
+       adc #>CMB-1
_o      tay
        lda t
        rts

; ---- palette ramp A: 32 colours stretched to 256, softened, at PAL ---------
mkpal   sta p
        sty p+1
        ldx #0
-       txa
        lsr a
        lsr a
        lsr a
        tay
        lda (p),y
        sta PAL,x
        sta PAL+$100,x
        inx
        bne -
        rts

; ---- 3. MAGMA --------------------------------------------------------------
; 50 times "lda PAL+n,y / sta block,x", with n rewritten for every picture
i_magm  jsr fliset
        ldx #0
        lda #<UNR
        sta q
        lda #>UNR
        sta q+1
-       jsr hrow
        sta t2
        sty t3
        ldy #5
        lda t3
        sta (q),y
        dey
        lda t2
        sta (q),y
        dey
        lda #$9d                ; sta abs,x
        sta (q),y
        dey
        lda #>PAL
        sta (q),y
        dey
        lda #0
        sta (q),y
        dey
        lda #$b9                ; lda abs,y
        sta (q),y
        lda q
        clc
        adc #6
        sta q
        bcc +
        inc q+1
+       inx
        cpx #50
        bne -
        ldy #0
        lda #$60
        sta (q),y
        rts
f_magm  ldx bar                 ; a palette for every four bars
        txa
        lsr a
        lsr a
        cmp u1
        beq +
        sta u1
        bcs _np
+       lda u0
        bne _go
        inc u0
        lda #0
_np     tax
        lda mgpl,x
        ldy mgph,x
        jsr mkpal
_go     inc time
        lda frames              ; phases follow the clock, not the picture rate
        sta u2
        asl a
        sta u3
        lda #0
        sec
        sbc frames
        sta u4
        lda #<UNR+1
        sta q
        lda #>UNR+1
        sta q+1
        ldx #50
_r      ldy u2                  ; offset of a row
        lda sine,y
        ldy u4
        clc
        adc sine,y
        ldy u3
        adc sine,y
        clc
        adc frames
        clc
        adc kick
        ldy #0
        sta (q),y
        lda u2
        clc
        adc #3
        sta u2
        lda u4
        clc
        adc #7
        sta u4
        dec u3
        dec u3
        lda q
        clc
        adc #6
        sta q
        bcc +
        inc q+1
+       dex
        bne _r
        lda time
        sta u5
        asl a
        sta u6
        ldx #39
_c      ldy u5
        lda sine,y
        ldy u6
        clc
        adc sine,y
        tay
        jsr UNR
        lda u5
        clc
        adc #5
        sta u5
        lda u6
        sec
        sbc #9
        sta u6
        dex
        bpl _c
        rts
mgpl    .byte <pal1,<pal2,<pal3
mgph    .byte >pal1,>pal2,>pal3
pal1    .byte $00,$00,$02,$02,$12,$12,$22,$22,$32,$32,$42,$48,$48,$58,$58,$67
        .byte $77,$67,$58,$58,$48,$48,$42,$32,$32,$22,$22,$12,$12,$02,$02,$00
pal2    .byte $00,$06,$06,$16,$16,$26,$2e,$2e,$3e,$3e,$4e,$5e,$53,$63,$63,$73
        .byte $71,$73,$63,$53,$5e,$4e,$4b,$3b,$3b,$34,$24,$24,$14,$14,$04,$04
pal3    .byte $02,$12,$22,$32,$42,$48,$58,$67,$77,$67,$5a,$4a,$45,$35,$25,$15
        .byte $13,$23,$33,$43,$53,$63,$5e,$4e,$3e,$2e,$26,$24,$24,$14,$04,$02

; ---- 9. WILDFIRE -----------------------------------------------------------
; Every block takes the colour of one below it, a step cooler or not.
; 49 times "ldy below,x / lda cool,y / sta block,x".  There are four copies
; of this, each with its own random choices, and every column of every picture
; is made by one of them.
COOL    = $0600                 ; one step cooler; +128: the same colour
FNC     = 4
i_fire  jsr fliset
        ldx #127
-       lda #0
        sta COOL,x
        txa
        sta COOL+128,x
        dex
        bpl -
        ldx #fpe-fp-2
-       ldy fp+1,x
        lda fp,x
        sta COOL,y
        dex
        bpl -
        ldy #FNC-1
_n      sty cnt2
        lda fcl,y
        sta q
        lda fch,y
        sta q+1
        ldx #0
_g      jsr hrow
        sta t2
        sty t3
        inx
        jsr hrow
        sta t4
        sty t5
        ldy #8
-       lda fcode,y
        sta (q),y
        dey
        bpl -
        jsr rnd                 ; from the left, the middle or the right
        and #3
        cmp #3
        bne +
        lda #1
+       clc
        adc t4
        bcc +
        inc t5
+       sec
        sbc #1
        bcs +
        dec t5
+       ldy #1
        sta (q),y
        iny
        lda t5
        sta (q),y
        ldy #7
        lda t2
        sta (q),y
        iny
        lda t3
        sta (q),y
        jsr q9
        cpx #49
        bne _g
        ldy #0
        lda #$60
        sta (q),y
        ldy cnt2
        dey
        bpl _n
        rts
q9      lda q
        clc
        adc #9
        sta q
        bcc +
        inc q+1
+       rts
fcl     .byte $80,$40,$00,$c0
fch     .byte $14,$16,$19,$1a
fcode   ldy $ffff,x
        lda COOL,y
        sta $ffff,x
fp      .byte $00,$02,$12,$22,$32,$42,$48,$58,$68,$67,$77,$71
fpe
f_fire  inc time                ; new choices for one copy
        lda time
        and #FNC-1
        tax
        lda fcl,x
        clc
        adc #4
        sta q
        lda fch,x
        sta q+1
        ldx #48
        ldy #0
_l      jsr rnd
        cmp #$44                ; one in four cools
        lda #0
        ror a
        sta (q),y
        jsr q9
        dex
        bpl _l
        lda kick                ; fuel: more of it on the drum
        asl a
        asl a
        asl a
        adc #$84
        sta u1
        ldx #39
_f      jsr rnd
        cmp u1
        lda #$48
        bcs +
        lda #$71
+       sta CMB+24*40,x
        jsr rnd
        and #FNC-1
        tay
        lda fcl,y
        sta _j+1
        lda fch,y
        sta _j+2
        stx cnt                 ; from the left and from the right in turn,
        lda time                ; or the flames would lean over
        lsr a
        bcc _j
        lda #39
        sbc cnt
        tax
_j      jsr $ffff
        ldx cnt
        dex
        bpl _f
        rts

; ---- 8. THE VENT -----------------------------------------------------------
; Which piece of the wall does a block show?  VTAB has the answer for the
; upper half, the lower one is its mirror image.  Moving means adding.
VTAB    = $1400                 ; 25 half rows of 40: depth*16+angle
WLA     = $1900                 ; the wall, twice
WLB     = $1b00                 ; the same seen in the mirror
i_vent  jsr fliset
        ldx #23                 ; three thinner characters for the dark
-       lda vchr,x
        sta CSB+8,x
        dex
        bpl -
        lda #0                  ; code: 25 times 15 bytes
        sta cnt
        lda #<UNR
        sta q
        lda #>UNR
        sta q+1
        lda #<VTAB
        sta s
        lda #>VTAB
        sta s+1
_g      ldy #14
-       lda vcode,y
        sta (q),y
        dey
        bpl -
        ldy #1
        lda s
        sta (q),y
        iny
        lda s+1
        sta (q),y
        ldx cnt
        jsr hrow
        sty t2
        ldy #7
        sta (q),y
        iny
        lda t2
        sta (q),y
        lda #49
        sec
        sbc cnt
        tax
        jsr hrow
        sty t2
        ldy #13
        sta (q),y
        iny
        lda t2
        sta (q),y
        lda s
        clc
        adc #40
        sta s
        bcc +
        inc s+1
+       jsr q15
        inc cnt
        lda cnt
        cmp #25
        bne _g
        lda #$60
        ldy #0
        sta (q),y
        ldx #0
        jsr vwall
        ldx #0
        ; fall through
; ---- the map for depth table X (0 or 48) -----------------------------------
vmap    stx t5
        ldx #47                 ; radius, in quarter characters
_r      stx cnt
        txa                     ; factors for the multiplication
        sta pc1
        sta ps1
        eor #$ff
        clc
        adc #1
        sta pn1
        sta pm1
        lda #>sqt
        sta pc1+1
        sta pn1+1
        txa
        clc
        adc t5
        tax
        lda vdep,x
        asl a
        asl a
        asl a
        asl a
        sta u7
        ldx #63                 ; angle within a quarter
_a      ldy sine+64,x           ; across
        lda (pc1),y
        sec
        sbc (pn1),y
        lsr a
        lsr a
        cmp #20
        bcs _na
        sta t2
        ldy sine,x              ; up
        lda (pc1),y
        sec
        sbc (pn1),y
        lsr a
        cmp #25
        bcc +
        bne _na
        lda #24                 ; close the gap at the very top
+       sta t
        lda #24
        sec
        sbc t                   ; row 0-24
        jsr vrow
        txa
        lsr a
        lsr a
        lsr a
        sta t3                  ; 0-7: right-hand side
        lda #20
        clc
        adc t2
        tay
        lda u7
        ora t3
        sta (p),y
        lda #19
        sec
        sbc t2
        tay
        lda u7
        ora #15
        sec
        sbc t3
        sta (p),y
        lda t                   ; and the block below, in case it is missed
        beq _na
        tya
        clc
        adc #40
        tay
        lda u7
        ora #15
        sec
        sbc t3
        sta (p),y
        lda #60
        clc
        adc t2
        tay
        lda u7
        ora t3
        sta (p),y
_na     dex
        bpl _a
        ldx cnt
        dex
        bne _r
        ; darkness in the depths
        ldx #0
_s      stx cnt
        txa
        asl a
        jsr vrow                ; map -> p
        ldx cnt
        txa
        asl a
        tax
        jsr hrow                ; colours -> screen
        sta q
        sta r
        tya
        ora #4
        sta q+1
        lda #24
        sec
        sbc cnt
        asl a
        tax
        jsr hrow
        sta r
        tya
        ora #4
        sta r+1
        ldy #39
-       lda (p),y
        lsr a
        lsr a
        lsr a
        lsr a
        ldx t5
        beq +
        eor #15
+       tax
        lda vdark,x
        sta (q),y
        sta (r),y
        dey
        bpl -
        ldx cnt
        inx
        cpx #13
        bne _s
        rts
; row A of the map -> p
vrow    sta p
        asl a
        asl a
        adc p                   ; *5, < 128
        ldy #0
        sty p+1
        asl a
        asl a
        rol p+1
        asl a
        rol p+1
        sta p
        lda p+1
        adc #>VTAB
        sta p+1
        rts
q15     lda q
        clc
        adc #15
        sta q
        bcc +
        inc q+1
+       rts
vdark   .byte 0,0,0,0,0,1,1,1,2,2,2,3,3,3,4,4
vchr    .byte $77,$ff,$dd,$ff,$77,$ff,$dd,$ff, $aa,$55,$aa,$55,$aa,$55,$aa,$55
        .byte $88,$00,$22,$00,$88,$00,$22,$00
vcode   ldy $ffff,x
        lda WLA,y
        sta $ffff,x
        lda WLB,y
        sta $ffff,x
vdep    ; 1/r, then the logarithm of r
        .byte 0,15,15,15,15,15,15,13,11,10,9,8,7,6,5,5,4,4,4,3,3,3,3,2
        .byte 2,2,2,2,2,1,1,1,1,1,1,1,1,1,0,0,0,0,0,0,0,0,0,0
        .byte 0,0,3,4,5,6,7,8,8,9,9,9,10,10,10,11,11,11,11,11,12,12,12,12
        .byte 12,13,13,13,13,13,13,13,14,14,14,14,14,14,14,14,14,14,15,15,15,15,15,15
; ---- the wall, in the colours of palette X
vwall   lda mgpl,x
        sta s
        lda mgph,x
        sta s+1
        ldy #0
        txa
        bne _w
_t      tya                     ; X=0: staggered bricks
        and #4
        asl a
        sta t
        tya
        lsr a
        lsr a
        and #$fc
        adc t
        and #31
        jsr _put
        bne _t
        rts
_w      tya                     ; else chevrons
        and #7
        cmp #4
        bcc +
        eor #7
+       asl a
        sta t
        tya
        lsr a
        lsr a
        lsr a
        and #$fe
        clc
        adc t
        and #31
        jsr _put
        bne _w
        rts
_put    sty t2
        tay
        lda (s),y
        ldy t2
        sta WLA,y
        sta WLA+$100,y
        tax
        tya
        eor #15
        tay
        txa
        sta WLB,y
        sta WLB+$100,y
        ldy t2
        iny
        rts

f_vent  lda bar                 ; from tunnel to whirl
        cmp #6
        bcc +
        lda u0
        bne +
        inc u0
        ldx #2
        jsr vwall
        ldx #48
        jsr vmap
+       lda frames
        sec
        sbc time                ; frames since the last picture
        cmp #8
        bcc +
        lda #8
+       tay
        lda frames
        sta time
        tya
        ldx u0
        beq +
        eor #$ff                ; the whirl comes towards us
        clc
        adc #1
+       clc
        adc time2
        sta time2               ; way flown
        asl a
        and #$f0
        sta t2
        lda frames
        lsr a
        lsr a
        tay
        lda sine,y              ; roll
        cmp #$80
        ror a
        cmp #$80
        ror a
        cmp #$80
        ror a
        sta t3
        clc
        adc t2
        sta t4                  ; offset, upper half
        lda t2
        sec
        sbc t3
        sta t5
        lda #<UNR
        sta q
        lda #>UNR
        sta q+1
        ldx #25
-       ldy #4
        lda t4
        sta (q),y
        ldy #10
        lda t5
        sta (q),y
        jsr q15
        dex
        bne -
        ldx #39
-       jsr UNR
        dex
        bpl -
        rts
