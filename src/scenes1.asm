; ===========================================================================
;  scenes that run on the line kernels: Meltdown, Eruption, Twister, Curtain
; ===========================================================================
; six cycles, or five if the loop's branch crosses a page and takes one more
pad     .macro
        .if (\1>>8) == (\2>>8)
        nop
        nop
        nop
        .else
        nop
        bit t
        .endif
        .endm

; Tables for the kernels, all inside one page each
TC      = $1140                 ; colours, first line of a pair
TD      = $1240                 ; colours, second line
TF      = $1340                 ; line inside the character
TCB      = $1540                 ; character base
TX      = $1640                 ; sideways scroll
T32A    = $0780
T32B    = $07a0
T06     = $0700                 ; $ff06 for every pair of lines: no bad ones

mk06    ldx #0                  ; line 4+2x: scroll register = line+4
_l      txa
        asl a
        and #7
        ora #$18
        sta T06,x
        inx
        cpx #104
        bne _l
        ldx #31                 ; line n of a picture 32 lines tall:
-       txa                     ; line inside the character...
        and #7
        sta T32A,x
        txa
        lsr a
        lsr a
        and #6
        asl a
        ora #$10                ; ...and set
        sta T32B,x
        dex
        bpl -
        rts

; ---- 1. MELTDOWN -----------------------------------------------------------
; The screen BASIC left behind.  $ff07 is written on every line.
MW      = $1100
i_melt  lda loops
        beq _real
        jsr blackout            ; second time round: a new one
        lda #$71
        sta $ff15
        lda #0
        jsr fillcol
        lda #$20
        jsr fillscr
        ldx #mtxte-mtxt-1
-       lda mtxt,x
        cmp #$ff
        beq +
        sta screen+40,x
+       dex
        bpl -
_real   lda #$08
        jsr mksway
        lda #4
        sta rom12
        lda #$d0
        sta s13
        lda #$08
        sta $ff07
        sta $ff14
        lda #$71
        sta u3
        lda #$6e
        sta u2
        ldx #0
        lda #8
-       sta MW,x
        inx
        bne -
        ldx #39                 ; how far each column has melted
-       lda #0
        sta P2,x
        dex
        bpl -
        jsr show
        lda #<k_melt
        ldx #>k_melt
        ldy #3
        jsr setkern
        lda #2
        sta klih
        rts
mtxt    .text " commodore basic v3.5 12277 bytes free  "
        .text "                                        "
        .text "ready."
mtxte
f_melt  jsr vs
        lda kick                ; the border jumps with the drum
        lsr a
        lsr a
        and #3
        asl a
        asl a
        asl a
        asl a
        ldx bar
        ora mbor,x
        sta u2
        lda mbg,x
        sta u3
        cpx #1
        bcs +
        rts
+       inc time
        lda time                ; wobble: grows bar by bar
        asl a
        asl a
        sta t
        lda mamp,x
        sta t2
        ldx #0
        ldy t
_w      lda SWAY,y
        and t2
        sta MW,x
        iny
        iny
        iny
        inx
        cpx #202
        bne _w
        lda bar
        cmp #3
        bcs +
        rts
+       bne +
        lda step                ; paper becomes ink: looks the same, but now
        ora u0                  ; the paper itself can fall off the screen
        bne +
        inc u0
        ldx #0
-       lda screen,x
        ora #$80
        sta screen,x
        lda screen+$100,x
        ora #$80
        sta screen+$100,x
        lda screen+$200,x
        ora #$80
        sta screen+$200,x
        lda screen+$2e8,x
        ora #$80
        sta screen+$2e8,x
        lda #$51
        sta colram,x
        sta colram+$100,x
        sta colram+$200,x
        sta colram+$2e8,x
        inx
        bne -
        rts
+       lda #7                  ; seven columns fall one row
        sta cnt
_m      jsr rnd
        and #63
        cmp #40
        bcs _m
        sta t
        tax
        lda P2,x
        cmp #25
        bcs _nx
        inc P2,x
        txa
        clc
        adc #<(screen+23*40)
        sta p
        lda #>(screen+23*40)
        adc #0
        sta p+1
        sec
        ldx #24
_r      lda p+1                 ; colours go with them
        sbc #4
        sta q+1
        lda p
        sta q
        ldy #0
        lda (p),y
        ldy #40
        sta (p),y
        lda membr,x
        sta (q),y
        lda p
        sec
        sbc #40
        sta p
        bcs +
        dec p+1
        sec
+       dex
        bne _r
        ldy #40
        lda #$20
        sta (p),y
_nx     dec cnt
        bne _m
        rts
mbor    .byte $0e,$0e,$0b,$02,$02,$02,$02,$00
mbg     .byte $71,$71,$61,$00,$00,$00,$00,$00
mamp    .byte 8,9,11,15,15,15,15,15

k_melt  pha
        txa
        pha
        tya
        pha
        lda u2
        sta $ff19
        lda u3
        sta $ff15
        ldy #3
        ldx #0
-       cpy $ff1d               ; (not "bne": a line missed is a frame lost)
        bcs -
        nop
        nop
        nop
        lda MW,x
        sta $ff07
        inx
        iny
        cpy #203
        bne -
        lda #$08
        sta $ff07
        jmp kend

; ---- 2. ERUPTION -----------------------------------------------------------
; One row of characters, 32 lines tall in four sets, is stretched and bent
; over the whole screen: every line chooses which line of it to show.
; 130 cycles for each pair of lines, colours in the border as well.
i_erup  jsr blackout
        jsr clrwork
        lda #$77
        jsr fillcol
        lda #36
        jsr fillscr
        ldx #35
-       txa
        sta screen+2,x
        dex
        bpl -
        ldx #8                  ; nine letters
_l      stx cnt
        lda logo,x
        jsr bigchr              ; 4 x 32 bytes at BC
        lda cnt                 ; to characters 4*n in four sets
        asl a
        asl a
        asl a
        asl a
        asl a
        sta p
        lda #$10
        adc #0                  ; carry of the fifth shift
        sta t5
        ldx #0
_c      lda t5
        sta p+1
        lda #4                  ; four slices of a column
        sta t
_s      ldy #0
-       lda BC,x
        sta (p),y
        inx
        iny
        cpy #8
        bne -
        lda p+1
        adc #3                  ; (carry is set)
        sta p+1
        dec t
        bne _s
        lda p
        clc
        adc #8
        sta p
        cpx #128
        bne _c
        ldx cnt
        dex
        bpl _l
        jsr mk06
        lda #$08
        jsr mksway
        jsr f_erup
        jsr show
        lda #<k_erup
        ldx #>k_erup
        ldy #KLINE
        jmp setkern
logo    .text "flashover"

NBAR    = 5
f_erup  jsr vs
        inc time
        ldx #99                 ; start with nothing
        lda time
        asl a
        tay
-       lda #0
        sta TC,x
        sta TD,x
        dex
        bpl -
        lda time                ; sway: one half of the screen each time
        lsr a
        ldx #49
        bcc +
        ldx #99
        tya
        sbc #150
        tay
+       txa
        sec
        sbc #50
        sta t
-       lda SWAY,y
        sta TX,x
        iny
        iny
        iny
        dex
        cpx t
        bne -
        ldy #NBAR-1             ; the bars
_b      sty cnt
        lda barsp,y
        tax
        lda time
        clc
        adc barph,y
        asl a
        tay
        lda sine,y
        sta t
        lda time
        clc
        adc barsp,x
        tay
        lda sine,y
        cmp #$80
        ror a
        clc
        adc t
        cmp #$80
        ror a
        clc
        adc #40                 ; pair of lines 0..
        tax
        ldy cnt
        lda barcl,y
        sta t
        ldy #0
-       lda barsh,y
        bmi _e
        ora t
        sta TC,x
        lda barsh+1,y
        ora t
        sta TD,x
        inx
        iny
        iny
        bne -
_e      ldy cnt
        dey
        bpl _b

        lda time                ; height: a swinging stretch
        asl a
        tay
        lda sine,y
        cmp #$80
        ror a
        sta t
        lda kick
        asl a
        clc
        adc t
        clc
        adc #168                ; (never taller than what is left below)
        sta t3                  ; step through the picture, 1/256 lines
        lda time
        clc
        adc #64
        asl a
        tay
        lda sine,y
        cmp #$80
        ror a
        cmp #$80
        ror a
        clc
        adc #28                 ; top
        tax
        pha
        jsr _none               ; nothing above it
        pla
        tax
        lda #0
        sta t
        tay
_z      lda T32A,y              ; y = line of the picture
        sta TF,x
        lda T32B,y
        sta TCB,x
        inx
        cpx #100
        bcs _zz
        lda t
        clc
        adc t3
        sta t
        bcc _z
        iny
        cpy #32
        bne _z
        stx t2                  ; nor below
        ldx #99
        jsr _nonx
_zz
        lda bar                 ; logo colour
        cmp #11
        bcc +
        rts
+       lda snare
        beq +
        lda #$71
        bne _cl
+       lda #$67
_cl     ldx #39
-       sta colram,x
        dex
        bpl -
        rts
_none   lda #0
        sta t2
        dex
_nonx   ldy #5                  ; a line that is empty in the picture
        lda #$1c
-       sta TCB,x
        pha
        tya
        sta TF,x
        pla
        dex
        cpx t2
        bpl -
        rts
k_erup  pha
        txa
        pha
        tya
        pha
        jsr ksync               ; (X is 0 now)
        lda TC,x                ; nine cycles, to the dot: one less or more
        ldy #$1c                ; and the bars break at the edge
        bit t
k_el    sta $ff19               ; right-hand blank of the line above; the
        sta $ff15               ; border first, it is seen first
        sty $ff13
        lda TF,x
        sta $ff1f
        lda T06,x
        sta $ff06
        lda TD,x
        ldy TX,x
        jsr dly12
        jsr dly12
        nop
        bit t
        sta $ff19
        sta $ff15
        sty $ff07
        lda TF,x
        sta $ff1f
        inx
        jsr dly12
        jsr dly12
        #pad k_el,k_ex
        lda TC,x
        ldy TCB,x
        cpx #100
        bne k_el
k_ex
        lda #0
        sta $ff15
        sta $ff19
        lda #$1b
        sta $ff06
        jmp kend

; ---- 7. TWISTER ------------------------------------------------------------
; 32 pictures of one quarter turn, one raster line each, eight to a character
; set.  Every line of the screen picks its own.
NW      = 14                    ; characters across
i_twis  jsr blackout
        jsr clrwork
        jsr mk06
        lda #$0f                ; bright pixels are the edges
        ora #$70
        jsr fillcol
        lda #NW
        jsr fillscr
        ldx #NW-1
-       txa
        sta screen+13,x
        dex
        bpl -
        lda #0
        sta cnt                 ; picture
_p      ldx #3                  ; four corners
_k      txa
        lsr a
        ror a
        ror a                   ; 64*corner
        sta t
        lda cnt
        asl a
        clc
        adc t
        tay
        lda sine,y              ; -63..63 -> 1..54
        cmp #$80
        ror a                   ; -32..31
        sta t2
        cmp #$80
        ror a
        cmp #$80
        ror a
        sta t
        lda t2
        sec
        sbc t                   ; *7/8
        clc
        adc #28
        sta tb,x
        dex
        bpl _k
        ldx #3                  ; faces that look at us: left corner first
_f      txa
        clc
        adc #1
        and #3
        tay
        lda tb,x
        sta t2                  ; from
        lda tb,y
        sta t3                  ; to
        cmp t2
        bcc _nf
        beq _nf
        sbc t2                  ; wide faces are lighter
        lsr a
        lsr a
        lsr a
        tay
        lda twsh,y
        sta t4
        ldy t2
_x      lda t4
        jsr twplot
        iny
        lda t4                  ; dither: turn by one pixel
        asl a
        rol t4
        asl a
        rol t4
        cpy t3
        bcc _x
        lda #$ff
        ldy t2
        jsr twplot
        lda #$ff
        ldy t3
        jsr twplot
_nf     dex
        bpl _f
        inc cnt
        lda cnt
        cmp #32
        bne _p
        lda #$18
        jsr mksway
        ldx #100                ; fill the column before it is seen
-       txa
        pha
        jsr f_twu
        pla
        tax
        dex
        bne -
        jsr show
        lda #<k_twis
        ldx #>k_twis
        ldy #KLINE
        jmp setkern
; shades as four 2-bit pixels, turned by one pixel after each
twsh    .byte $55,$55,$55,$66,$66,$66,$aa,$aa
; colour A (its low pair, repeated) at pixel Y of picture cnt
twplot  and #3
        sta t5
        asl a
        asl a
        ora t5
        sta t5
        asl a
        asl a
        asl a
        asl a
        ora t5
        sta t5
        tya
        and #$fc
        asl a
        sta p
        lda cnt                 ; set
        lsr a
        and #$0c
        ora #$10
        sta p+1
        tya
        pha
        and #3
        tay
        lda twmsk,y
        sta s
        lda cnt
        and #7
        tay
        lda s
        eor #$ff
        and (p),y
        sta s+1
        lda s
        and t5
        ora s+1
        sta (p),y
        pla
        tay
        rts
twmsk   .byte $c0,$30,$0c,$03

f_twis  jsr vs
        lda bar                 ; two more columns join in: the same characters
        cmp #4
        bne +
        ldx #12
-       txa
        sta screen+27,x
        clc
        adc #1
        sta screen,x
        dex
        bpl -
f_twu
+       inc time
        ldx time
        lda sine,x              ; how tight, and how far it has turned
        sta t
        lda bar
        lsr a
        tay
        lda twspd,y
        clc
        adc time2
        sta time2
        sta t2                  ; angle, 8.8
        lda #0
        sta t3
        lda kick
        asl a
        adc t2
        sta t2
        ldx #0
        stx u1
        lda t
        bpl +
        dec u1
+       asl a                   ; step per pair of lines: t*4/256
        rol u1
        asl a
        rol u1
        sta u0
_l      lda t2
        and #31
        tay
        lda T32A,y
        sta TF,x
        lda T32B,y
        sta TCB,x
        lda t3
        clc
        adc u0
        sta t3
        lda t2
        adc u1
        sta t2
        inx
        cpx #100
        bne _l
        ldx #0                  ; colours and sway run up the column: move
-       lda TC+1,x              ; everything by one...
        sta TC,x
        lda TD+1,x
        sta TD,x
        lda TX+1,x
        sta TX,x
        inx
        cpx #99
        bne -
        lda bar                 ; ...and add one at the end
        lsr a
        and #3
        tay
        lda time
        lsr a
        lsr a
        lsr a
        and #7
        tax
        lda twlum,x
        ora twcol,y
        sta TC+99
        lda twlum,x
        clc
        adc #$20
        ora twcol,y
        sta TD+99
        lda time
        asl a
        tay
        lda SWAY,y
        sta TX+99
        rts
twspd   .byte 1,2,254,3
twcol   .byte $02,$08,$06,$0e,$05
twlum   .byte $10,$20,$30,$40,$50,$40,$30,$20

k_twis  pha
        txa
        pha
        tya
        pha
        jsr ksync
        ldx #0
        jsr dly12
        ldy TCB,x
k_tl    lda TX,x
        sta $ff07
        sty $ff13
        lda TF,x
        sta $ff1f
        lda TC,x
        sta $ff16
        lda TD,x
        sta $ff17
        lda T06,x
        sta $ff06
        ldy TCB,x
        jsr dly12
        nop
        bit t
        lda TF,x                ; line 2
        sta $ff1f
        jsr dly12
        jsr dly12
        jsr dly12
        nop
        nop
        #pad k_tl,k_tx
        inx
        ldy TCB,x
        cpx #100
        bne k_tl
k_tx
        lda #$1b
        sta $ff06
        jmp kend

; ---- 10. CURTAIN -----------------------------------------------------------
; Kefrens bars.  The TED shows the first line of one row of characters 200
; times, while the processor draws one more ribbon into it every two lines.
CP      = $1140                 ; pixel shift
CO      = $1240                 ; column * 8
CK      = $1340                 ; colours
CL      = $1540
i_curt  jsr blackout
        jsr clrwork
        jsr mk06
        lda #$79
        jsr fillcol
        lda #35
        jsr fillscr
        ldx #33
-       txa
        sta screen+3,x
        dex
        bpl -
        lda #$98
        sta $ff07
        lda #$10
        sta s13
        lda #100                ; let the colours fill up
        sta cnt
-       jsr fcurt
        dec cnt
        bne -
        jsr show
        lda #<k_curt
        ldx #>k_curt
        ldy #KLINE
        jmp setkern
f_curt  jsr vs
fcurt
        inc time
        lda time
        asl a
        sta u0
        lda time2
        sec
        sbc #3
        sta time2
        sta u1
        ldx bar
        lda cuta,x
        sta u3
        lda cutb,x
        sta u4
        ldx #99
_l      ldy u0
        lda sine,y
        ldy u1
        clc
        adc sine,y              ; -126..126
        cmp #$80
        ror a
        clc
        adc #63                 ; 0..126
        tay
        and #3
        sta CP,x
        tya
        and #$fc
        asl a
        sta CO,x
        lda u0
        clc
        adc u3
        sta u0
        lda u1
        clc
        adc u4
        sta u1
        dex
        bpl _l
        inx                     ; colours run upwards
-       lda CK+1,x
        sta CK,x
        lda CL+1,x
        sta CL,x
        inx
        cpx #99
        bne -
        lda time
        lsr a
        lsr a
        lsr a
        and #7
        tay
        lda cuc1,y
        sta CK+99
        lda cuc2,y
        sta CL+99
        rts
cuta    .byte 1,3,2,5,3,7,9,5
cutb    .byte 4,5,7,3,8,4,6,11
cuc1    .byte $22,$32,$28,$38,$27,$2a,$25,$24
cuc2    .byte $42,$52,$58,$58,$57,$5a,$55,$54
; a ribbon of eight pixels, 0 1 2 3 3 2 1 0, at four shifts
cum0    .byte $00,$c0,$f0,$fc
cud0    .byte $1b,$06,$01,$00
cud1    .byte $e4,$f9,$be,$6f
cum2    .byte $ff,$3f,$0f,$03
cud2    .byte $00,$00,$40,$90

k_curt  pha
        txa
        pha
        tya
        pha
        jsr ksync
        lda #0
        sta kx
        jsr dly12
        nop
        nop
        nop
k_cl    lda #0                  ; first line
        sta $ff1f
        ldx kx
        lda T06,x
        sta $ff06
        lda CK,x
        sta $ff16
        lda CL,x
        sta $ff17
        ldy CP,x
        lda CO,x
        tax
        lda CSA,x
        and cum0,y
        ora cud0,y
        sta CSA,x
        nop
        bit t
        lda #0                  ; second line
        sta $ff1f
        lda cud1,y
        sta CSA+8,x
        lda CSA+16,x
        and cum2,y
        ora cud2,y
        sta CSA+16,x
        jsr dly12
        nop
        #pad k_cl,k_cx
        inc kx
        lda kx
        cmp #98
        bne k_cl
k_cx
        lda #$1b
        sta $ff06
        ldx #0                  ; the curtain comes down for the next frame
        txa
-       sta CSA,x
        sta CSA+$20,x
        sta CSA+$40,x
        sta CSA+$60,x
        sta CSA+$80,x
        sta CSA+$a0,x
        sta CSA+$c0,x
        sta CSA+$e0,x
        sta CSA+$100,x
        pha
        txa
        clc
        adc #8
        tax
        pla
        cpx #$20
        bne -
        jmp kend
