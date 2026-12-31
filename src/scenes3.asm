; ===========================================================================
;  3D: Sparks, Obsidian, Afterglow
;  The picture is 128 x 96 pixels in 192 characters, column after column, so
;  that going down one line is just the next byte.  Two sets of them.
; ===========================================================================
TLO     = $0600                 ; pixel column -> address and bit
THI     = $0680
TBT     = $0700
RIP     = $1700
YT      = $1600
RVX     = $0200                 ; turned points
RVY     = $0214
RVZ     = $0228
RVS     = $023c                 ; brightness of faces
EDL     = $0780                 ; left and right end of every line
EDR     = $0280
PL      = $0700                 ; Obsidian: pixel -> address, what to keep
PH      = $0740
PHB     = $0640                 ; the same for the other picture
ML      = $16c0
MRN     = $1620
CE      = $0600                 ; where the column of a pixel is in CH
CH      = $0246                 ; "sta column,y" sixteen times, from the right

mk3d    ldx #0                  ; tables for plotting
_l      txa
        lsr a
        lsr a
        lsr a                   ; column 0-15, *96
        sta t
        asl a
        adc t                   ; *3
        sta t
        lda #0
        sta t2
        lda t
        ldy #5
-       asl a
        rol t2
        dey
        bne -
        sta TLO,x
        lda t2
        sta THI,x
        txa
        and #7
        tay
        lda bits,y
        sta TBT,x
        inx
        bpl _l
        ldx #>sqt               ; high bytes of all multiplications
        ldy #pkm+1-pc1
-       stx pc1,y
        dey
        dey
        bpl -
        ldx #0                  ; ripples for reflections
-       txa
        asl a
        asl a
        asl a
        tay
        lda sine,y
        clc
        adc #64
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        ora #$98
        sta RIP,x
        txa                     ; line inside the character, upside down
        eor #$ff
        clc
        adc #4
        and #7
        sta YT,x
        inx
        bne -
        dex
        lda #>CSB
        sta buf
        stx cllo                ; ($ff)
        lda #95
        sta clhi
        lda #0                  ; blank character, both sets
setblk  ldx #7
-       sta CSA+BLANK*8,x
        sta CSB+BLANK*8,x
        dex
        bpl -
        rts
bits    .byte $c0,$60,$30,$18,$0c,$06,$03,$03

; the 16 x 12 window at column X; q is its first row, colours A
window  sta t3
        stx t2
        lda #0
        sta t                   ; character
_c      ldy t2
        cpy #40                 ; columns outside the screen are left out
        bcc +
        lda t
        adc #11
        sta t
        bne _nx
+       ldx #12
        lda q
        sta p
        lda q+1
        sta p+1
_r      lda p+1
        pha
        lda t
        inc t
        sta (p),y
        pla
        pha
        sec
        sbc #4
        sta p+1
        lda t3
        sta (p),y
        pla
        sta p+1
        lda p
        clc
        adc #40
        sta p
        bcc +
        inc p+1
+       dex
        bne _r
_nx     inc t2
        lda t
        cmp #BLANK
        bne _c
        rts

; show the finished picture, take the other one and wipe it
flip    jsr swap
        ldy #0                  ; high bytes in the code below
        ldx #0
-       lda _w+2,x
        and #$07
        ora buf
        sta _w+2,x
        inx
        inx
        inx
        cpx #39
        bne -
        lda #0
        ldx clhi
_w      .for i := 2, i < 15, i += 1   ; (nothing is ever drawn further out)
        sta CSA+i*96,x
        .next
        dex
        cpx cllo
        bne _w
        rts

trim    lda #88                 ; objects stay within these rows
        sta clhi
        lda #7
        sta cllo
        rts
swap    lda buf
        sta s13
        eor #>(CSA^CSB)
        sta buf
        jmp vs

; sine and cosine of angle Y as factors at X (four pointers)
setrot  lda sine,y
        sta ps1,x
        eor #$ff
        clc
        adc #1
        sta pm1,x
        tya
        clc
        adc #64
        tay
        lda sine,y
        sta pc1,x
        eor #$ff
        clc
        adc #1
        sta pn1,x
        rts

plot    .macro                  ; pixel X across, Y down
        lda TLO,x
        sta p
        lda THI,x
        ora buf
        sta p+1
        lda (p),y
        ora TBT,x
        sta (p),y
        .endm

; ---- 4. SPARKS -------------------------------------------------------------
; Shapes made of rings.  Ten angles give twenty dots: the opposite one costs
; a minus sign.  Radius and height of every ring drift towards the next shape.
NR      = 12                    ; rings
ND      = 10                    ; pairs of dots in each
RR      = $0250                 ; radius and height now
RH      = $0260
i_spar  jsr blackout
        jsr clrwork
        lda #$18                ; ($1e00-$1e07 is blank anyway)
        sta s13
        lda #0
        jsr fillcol
        lda #BLANK
        jsr fillscr
        jsr mk3d
        lda #<(screen+6*40)
        sta q
        lda #>(screen+6*40)
        sta q+1
        ldx #12
        lda #$57
        jsr window
        ldx #15                 ; colours: hot in the middle
_c      lda spcol,x
        ldy #11
        stx t
        pha
        txa
        clc
        adc #<(colram+6*40+12)
        sta p
        lda #>(colram+6*40+12)
        adc #0
        sta p+1
        ldx #12
_r      pla
        pha
        ldy #0
        sta (p),y
        jsr p40
        dex
        bne _r
        pla
        ldx t
        dex
        bpl _c
        ldx #NR-1
        lda #0
-       sta RR,x
        sta RH,x
        dex
        bpl -
        jsr flip
        jsr flip
        lda #$88
        sta $ff07
        jmp show
p40     lda p
        clc
        adc #40
        sta p
        bcc +
        inc p+1
+       rts
spcol   .byte $42,$52,$58,$58,$68,$67,$71,$71,$71,$71,$67,$68,$58,$58,$52,$42
        .byte $32,$22           ; (the edge of the last scroller)

f_spar  lda bar
        cmp #6                  ; two more of them, the same characters
        bcc +
        lda u0
        bne +
        inc u0
        lda #<(screen+6*40)
        sta q
        lda #>(screen+6*40)
        sta q+1
        ldx #26                 ; (the outer two columns of a window are empty)
        lda #$5e
        jsr window
        ldx #-2
        lda #$52
        jsr window
+       lda frames
        sta ang1
        ldy frames
        lda sine,y
        clc
        adc #20
        tay
        ldx #pc2-pc1
        jsr setrot
        lda bar                 ; which shape
        lsr a
        and #3
        asl a
        asl a
        sta t                   ; *12
        asl a
        adc t
        sta u4
        ldx #NR-1
_m      txa                     ; drift
        clc
        adc u4
        tay
        lda sprad,y
        sec
        sbc RR,x
        jsr _quart
        clc
        adc RR,x
        sta RR,x
        lda spht,y
        cpy #36
        bcc +
        sty t                   ; the last shape is a wave
        txa
        asl a
        asl a
        asl a
        asl a
        adc frames
        adc frames
        adc frames
        tay
        lda sine,y
        cmp #$80
        ror a
        cmp #$80
        ror a
+       sec
        sbc RH,x
        jsr _quart
        clc
        adc RH,x
        sta RH,x
        dex
        bpl _m
        ldx #NR-1
_ring   stx cnt
        lda RR,x                ; radius as a factor
        sta pc1
        eor #$ff
        clc
        adc #1
        sta pn1
        ldy RH,x
        lda (pc2),y             ; height * cos
        sec
        sbc (pn2),y
        sta u5
        txa                     ; every ring is turned a little
        asl a
        asl a
        asl a
        adc ang1
        sta u6
        lda #ND
        sta cnt2
_dot    ldy u6
        lda sine,y
        sta u7
        tya
        clc
        adc #64
        tay
        lda sine,y
        tay                     ; across = r*cos
        lda (pc1),y
        sec
        sbc (pn1),y
        cmp #$80
        ror a
        sta u8
        ldy u7                  ; depth = r*sin
        lda (pc1),y
        sec
        sbc (pn1),y
        cmp #$80
        ror a
        tay
        lda (ps2),y             ; tilted
        sec
        sbc (pm2),y
        sta u7
        lda u5                  ; one dot
        clc
        adc u7
        cmp #$80
        ror a
        clc
        adc #48
        tay
        lda u8
        clc
        adc #64
        tax
        #plot
        lda u5                  ; and the opposite one
        sec
        sbc u7
        cmp #$80
        ror a
        clc
        adc #48
        tay
        lda #64
        sec
        sbc u8
        tax
        #plot
        lda u6
        clc
        adc #13
        sta u6
        dec cnt2
        bne _dot
        ldx cnt
        dex
        bpl _ring
        jmp flip
_quart  cmp #0                  ; /8, never quite 0
        beq _q0
        bmi _qm
        clc
        adc #7
        lsr a
        lsr a
        lsr a
_q0     rts
_qm     sec
        ror a
        sec
        ror a
        sec
        ror a
        rts
        .include "tables/rings.inc"

; ---- solid and wire objects ------------------------------------------------
; object A (0 cube, 1 gem): its table addresses to r, s, q, faces and edges
setobj  tax
        ldy obn,x
        sty u1                  ; points
        ldy obm,x
        sty u2                  ; points and normals
        lda obx,x
        sta r
        lda obxh,x
        sta r+1
        lda oby,x
        sta s
        lda obyh,x
        sta s+1
        lda obz,x
        sta q
        lda obzh,x
        sta q+1
        rts
obn     .byte cun,gen
obm     .byte cum,gem
obx     .byte <cux,<gex
obxh    .byte >cux,>gex
oby     .byte <cuy,<gey
obyh    .byte >cuy,>gey
obz     .byte <cuz,<gez
obzh    .byte >cuz,>gez

halve   cmp #$80
        ror a
        rts
; factor pointers \1 times \2 minus \3 times \4  (\1 and \3: +, next word: -)
rot     .macro
        ldy \2
        lda (\1),y
        sec
        sbc (\1+2),y
        ldy \4
        sec
        sbc (\3),y
        clc
        adc (\3+2),y
        .endm
rotp    .macro                  ; the same with plus
        ldy \2
        lda (\1),y
        sec
        sbc (\1+2),y
        ldy \4
        clc
        adc (\3),y
        sec
        sbc (\3+2),y
        .endm

; turn all points by ang1 and ang2 -> RVX 0-127, RVY 0-95, RVS
xform   ldy ang1
        ldx #0
        jsr setrot
        ldy ang2
        ldx #pc2-pc1
        jsr setrot
        ldx u2
        dex
_l      txa
        tay
        lda (r),y
        sta rx
        lda (s),y
        sta ry
        lda (q),y
        sta rz
        #rot pc1,rx,ps1,rz
        jsr halve
        sta rxo
        #rotp pc1,rz,ps1,rx
        jsr halve
        sta rz
        #rot pc2,ry,ps2,rz
        jsr halve
        sta t
        #rotp pc2,rz,ps2,ry
        jsr halve
        cpx u1
        bcs _norm
        clc                     ; nearer is larger
        adc #64
        lsr a
        lsr a
        lsr a
        tay
        lda persp,y
        sta pk
        eor #$ff
        clc
        adc #1
        sta pkm
        ldy rxo
        lda (pk),y
        sec
        sbc (pkm),y
        clc
        adc #64
        sta RVX,x
        ldy t
        lda (pk),y
        sec
        sbc (pkm),y
        clc
        adc #48
        sta RVY,x
        jmp _nx
_norm   jsr halve               ; light from above left, before us
        sta t2
        lda rxo
        jsr halve
        clc
        adc t
        jsr halve
        eor #$ff
        sec
        sbc t2
        sta RVS,x
_nx     dex
        bpl _l
        rts
persp   .byte 28,27,25,24,23,22,21,20,20,19,18,17,16,16,15,15

; A * Y, signed, both within 63: result times 2/63
mulay   sta pk
        eor #$ff
        clc
        adc #1
        sta pkm
        lda (pk),y
        sec
        sbc (pkm),y
        rts

; ---- 5. OBSIDIAN -----------------------------------------------------------
i_obsi  jsr blackout
        jsr clrwork
        lda #BLANK
        jsr fillscr
        lda #0
        jsr fillcol
        jsr mk3d
        jsr _mirror
        ldx #63                 ; tables for four-colour pixels
-       txa
        asl a
        tay
        lda TLO,y
        sta PL,x
        lda THI,y
        ora #>CSA
        sta PH,x
        eor #>(CSA^CSB)
        sta PHB,x               ; (over what has been read of TLO)
        txa
        and #3
        tay
        lda lmsk,y
        sta ML,x
        lda rmsk,y
        sta MRN,x
        dex
        bpl -
        ldx #63
-       txa
        lsr a
        lsr a
        sta t
        asl a
        adc t
        eor #$ff
        adc #<CH+46             ; (carry is clear)
        sta CE,x
        dex
        bpl -
        lda #$60
        sta CH+48
        jsr trim
        inx
        jsr obcol
        jsr flip
        jsr flip
        lda #$98
        sta $ff07
        jsr show
        lda #<k_obsi
        ldx #>k_obsi
        ldy #103
        jmp setkern
; the reflection: rows of characters in the opposite order
_mirror ldx #0
_c      stx t
        txa
        clc
        adc #<(screen+13*40+12)
        sta p
        lda #>(screen+13*40+12)
        sta p+1
        lda t                   ; 12*column+11
        asl a
        adc t
        asl a
        asl a
 
        adc #10                 ; (the last row is always empty)
        sta t2
        ldx #6
_r      ldy #0
        lda t2
        sta (p),y
        dec t2
        lda p+1
        pha
        sec
        sbc #4
        sta p+1
        lda #$29
        cpx #4
        bcs +
        lda #$09                ; darker further down
+       sta (p),y
        pla
        sta p+1
        jsr p40
        dex
        bne _r
        ldx t
        inx
        cpx #16
        bne _c
        rts
; colours of object X
obcol   stx u3
        lda #<(screen+40)
        sta q
        lda #>(screen+40)
        sta q+1
        lda obc3,x
        ldx #12
        jmp window
obc3    .byte $7e,$7f

f_obsi  lda #0                  ; the code that fills lines, for this picture
        sta p
        lda buf
        sta p+1
        ldx #45
-       lda #$99
        sta CH,x
        lda p
        sta CH+1,x
        clc
        adc #96
        sta p
        lda p+1
        sta CH+2,x
        adc #0
        sta p+1
        dex
        dex
        dex
        bpl -
        lda bar
        lsr a
        lsr a
        lsr a
        cmp u3
        beq +
        tax
        jsr obcol
+       lda frames
        sta ang1
        asl a
        lda frames
        clc
        adc time2
        lsr a
        adc #20
        sta ang2
        lda u3
        jsr setobj
        jsr xform
        ldx u3
        lda obf,x
        sta s
        lda obfh,x
        sta s+1
        ldy #0
face   lda (s),y
        bmi _flip
        sty fi
        tax
        lda RVX,x
        lsr a
        sta ex
        lda RVY,x
        lsr a
        sta ey
        iny
        lda (s),y
        jsr diff               ; -> fx, fy
        lda fx
        sta edx
        lda fy
        sta edy
        iny
        lda (s),y
        jsr diff
        ldy fy                  ; does the face look at us?
        lda edx
        jsr mulay
        sta t
        ldy edy
        lda fx
        jsr mulay
        sec
        sbc t
        bvc +
        eor #$80
+       bmi _hid
        jsr poly
        jsr fill
_hid    ldy fi                  ; next face
-       iny
        lda (s),y
        bpl -
        iny
        inc u1                  ; its normal
        bne face
_flip   jmp flip
diff    tax
        lda RVX,x
        lsr a
        sec
        sbc ex
        sta fx
        lda RVY,x
        lsr a
        sec
        sbc ey
        sta fy
        rts

; the edges of a face: left and right ends of its lines
poly    lda #255
        sta ymin
        lda #0
        sta ymax
        ldy fi
_e      lda (s),y
        and #$7f
        tax
        lda RVX,x
        lsr a
        sta ex
        lda RVY,x               ; lines in pairs: half the work
        and #$fe
        sta ey
        cmp ymin
        bcs +
        sta ymin
+       cmp ymax
        bcc +
        sta ymax
+       lda (s),y
        bmi _x
        iny
        sty cnt
        lda (s),y
        and #$7f
        tax
        lda RVX,x
        lsr a
        sta fx
        lda RVY,x
        and #$fe
        sta fy
        jsr edge
        ldy cnt
        bne _e
_x
edgex   rts
edge    lda fy
        cmp ey
        beq edgex
        ldx #<EDL
        ldy #>EDL
        bcs _down
        ldx ey                  ; upwards: the other side, ends exchanged
        sta ey
        stx fy
        lda fx
        ldx ex
        sta ex
        stx fx
        ldx #<EDR
        ldy #>EDR
_down   stx _st+1
        sty _st+2
        lda fy
        sec
        sbc ey
        lsr a
        sta edy
        lsr a
        sta err
        ldx #$e8                ; inx
        lda fx
        sec
        sbc ex
        bcs +
        eor #$ff
        adc #1
        ldx #$ca                ; dex
+       sta edx
        stx _in
        ldx ex
        ldy ey
_l      txa
_st     sta EDL,y
        iny
        iny
        cpy fy
        beq edgex
        lda err                 ; (carry is clear)
        adc edx
        cmp edy
        bcc _s
-       sbc edy
_in     inx
        cmp edy
        bcs -
_s      sta err
        txa
        bcc _st                 ; (always)

; both ends of a line in pattern \1.  Faces never overlap, so "ora" will do.
edges   .macro
        lda \1
        and t
        ora (q),y
        sta (q),y
        lda \1
        and t5
        ora (p),y
        sta (p),y
        lda \1
        .endm
; fill the lines with the face's shade
fill    ldx u1
        lda RVS,x
        clc
        adc #48
        bpl +
        lda #0
+       lsr a
        lsr a
        lsr a
        lsr a
        tax
        lda obs0,x              ; (one table is the other plus a difference)
        sta pat+1
        eor obs1,x
        sta pat
        lda buf                 ; which table of high bytes: page 7 or 6
        lsr a
        lsr a
        lsr a
        eor #7^2
        sta _h1+2
        sta _h2+2               ; ($073f and $063f)
        ldy ymin
        bpl _go                 ; (always)
_no     iny
_nl     iny
_go     cpy ymax
        bcc +
        rts
+       lda EDL,y
        cmp EDR,y
        bcs _no
        tax
        lda PL,x                ; left end
        sta p
_h1     lda PH,x
        sta p+1
        lda ML,x
        sta t5
        lda CE,x
        sta t4
        ldx EDR,y               ; right end, and one back
        lda PL-1,x
        sta q
_h2     lda PH-1,x
        sta q+1
        lda MRN-1,x
        sta t
        lda CE-1,x
        cmp t4
        beq _one
        adc #3                  ; whole characters between: from here
        sta _j+1
        sta _j2+1
        ldx t4                  ; to there
        lda #$60
        sta CH&$ff00,x
        #edges pat              ; two lines alike, but for the pattern
_j      jsr CH
        iny
        #edges pat+1
_j2     jsr CH
        lda #$99                ; (X is still the left end)
        sta CH&$ff00,x
        bne _nl
_one    lda t
        and t5
        sta t5
        and pat
        ora (p),y
        sta (p),y
        iny
        lda pat+1
        and t5
        ora (p),y
        sta (p),y
        jmp _nl
rmsk    .byte $c0,$f0,$fc,$ff
lmsk    .byte $ff,$3f,$0f,$03
obs0    .byte $11,$55,$55,$66,$aa,$bb,$ff,$ff
obs1    .byte $55,$00,$cc,$ff,$00,$55,$00,$00   ; difference of odd lines
obf     .byte <cuf,<gef
obfh    .byte >cuf,>gef
        .include "tables/shapes.inc"

; the mirror: lines of every character from the bottom to the top
k_obsi  pha
        txa
        pha
        tya
        pha
        lda frames
        and #31                 ; (the ripples repeat)
        sta _r+1
        adc #2
        sta _r2+1
        ldx #105
-       cpx $ff1d               ; a wait must end when its line has already
        bcs -                   ; gone by, or it takes a whole frame
        ldx u3
        lda obkr,x
        sta @w krow             ; (one cycle more)
        lda $ff1e               ; Up to seven cycles late: the TED's own
        lsr a                   ; counter says how many.  From here on every
        lsr a                   ; write hits the same cycle in every frame.
        and #7
        sta _b+1
_b      bpl *
        .byte $c9,$c9,$c9,$c9,$c9,$c5,$ea
        jsr obfade
        nop
        nop
        bit t
        ldx #0
_row    lda #7                  ; Two lines in eight leave 14 cycles, and
        sta $ff1f               ; exactly 14 cycles go by to the next store.
        .fill OBN5,$ea
_r2     lda RIP+2,x
        sta $ff07
        ldy #6
        sty $ff1f
        jsr obfade
        inx
        inx
        inx
        sec
        lda #OBW2
-       sbc #1
        bpl -
        .fill OBN2,$ea
        ldy #5
_n      sty $ff1f               ; the line after the TED's own step, and before
        beq _e                  ; it fetches: never while the line is seen
_r      lda RIP,x
        sta $ff07
        inx
        lda #OBW3
-       sbc #1
        bpl -
        bit t
        dey
        bpl _n                  ; (always)
_e      .fill OBN4,$ea
        cpx #48
        bne _row
        lda #$98
        sta $ff07
        jsr obfade              ; the object's own colours again
        jmp kend
obfade  dec krow                ; the next pair of colours
        ldy krow
        lda F16,y
        sta $ff16
        lda F17,y
        sta $ff17
        rts
obkr    .byte 8,16

; ---- 11. AFTERGLOW ---------------------------------------------------------
i_aftr  jsr blackout
        jsr clrwork
        lda #BLANK
        jsr fillscr
        lda #$5d
        jsr fillcol
        jsr mk3d
        ldx #39
-       lda #$20
        sta screen+15*40,x
        sta screen+16*40,x
        lda #$26
        sta colram+16*40,x
        txa
        lsr a
        tay
        lda spcol-2,y
        cpx #4
        bcs +
        lda #$32
+       sta colram+15*40,x
        dex
        bpl -
        lda #<(screen+40)
        sta q
        lda #>(screen+40)
        sta q+1
        ldx #12
        lda #$63
        jsr window
        lda #0
        sta txa_
        jsr trim
        jsr flip
        jsr flip
        lda #$88
        sta $ff07
        jsr show
        lda #<k_aftr
        ldx #>k_aftr
        ldy #120
        jmp setkern

f_aftr  lda frames
        sta ang2
        lsr a
        adc frames
        sta ang1
        lda bar                 ; gem, cube, gem
        lsr a
        lsr a
        and #1
        eor #1
        pha
        jsr setobj
        jsr xform
        pla
        tax
        lda wif,x
        sta s
        lda wifh,x
        sta s+1
        ldy #0
_l      lda (s),y
        bmi _x
        tax
        iny
        lda RVX,x
        sta ex
        lda RVY,x
        sta ey
        lda (s),y
        tax
        iny
        lda RVX,x
        sta fx
        lda RVY,x
        sta fy
        sty cnt
        jsr line
        ldy cnt
        bne _l
_x      jmp flip
wif     .byte <cue,<gee
wifh    .byte >cue,>gee

; a line from ex,ey to fx,fy
line    lda fx                  ; always to the right
        cmp ex
        bcs +
        ldx ex
        stx fx
        sta ex
        lda fy
        ldx ey
        stx fy
        sta ey
+       lda fx
        sec
        sbc ex
        sta edx
        ldx #$c8                ; iny
        lda fy
        sec
        sbc ey
        bcs +
        eor #$ff
        adc #1
        ldx #$88                ; dey
+       sta edy
        stx _a
        stx _b
        ldx ex
        ldy ey
        lda TLO,x
        sta p
        lda THI,x
        ora buf
        sta p+1
        txa
        and #7
        tax
        lda onebit,x
        sta t
        lda edx
        cmp edy
        bcc _steep
        sta t2                  ; flat: one dot per column
        inc t2
        lsr a
        sta err
        ldx t2
_fl     lda (p),y
        ora t
        sta (p),y
        dex
        beq _x
        lsr t
        bcs _nc
_f2     lda err
        sec
        sbc edy
        bcs +
        adc edx
_a      iny
+       sta err
        jmp _fl
_nc     ror t                   ; next character
        lda p
        clc
        adc #96
        sta p
        bcc _f2
        inc p+1
        bne _f2                 ; (always)
_steep  lda edy
        sta t2
        inc t2
        lsr a
        sta err
_st     lda (p),y
        ora t
        sta (p),y
        dec t2
        beq _x
_b      iny
        lda err
        sec
        sbc edx
        bcs +
        adc edy
        sta err
        jsr _right
        jmp _st
+       sta err
        jmp _st
_right  lsr t
        bcc _x
        ror t
        lda p
        clc
        adc #96
        sta p
        bcc _x
        inc p+1
_x      rts
onebit  .byte $80,$40,$20,$10,8,4,2,1

txa_    = time2                   ; place in the text
txf     = u5                    ; fine scroll
k_aftr  pha
        txa
        pha
        tya
        pha
        lda txf                 ; (the scroll counts from the next line)
        ora #$80
        sta $ff07
        #wline 123
        lda #$d0                ; letters from ROM
        sta $ff13
        lda $ff12
        ora #4
        sta $ff12
        ldy frames              ; ripples: one pixel at most
        ldx #7
-       lda RIP,y
        and #1
        ora txf
        ora #$80
        sta tb,x
        dey
        dey
        dex
        bpl -
        #wline 131
        ldy #0
        ldx #131
        lda #7
_l      cpx $ff1d
        bcs _l
        sta $ff1f
        lda tb,y
        sta $ff07
        iny
        inx
        lda YT+1,x
        cpx #139
        bne _l
        #wline 140
        lda #$88
        sta $ff1f               ; rows and lines back in step
        sta $ff07
        lda s13
        sta $ff13
        lda $ff12
        and #3
        sta $ff12
        lda frames              ; two pixels every other frame
        lsr a
        bcs _x
        dec txf
        dec txf
        bpl _x
        lda #6
        sta txf
        ldx #0
-       lda screen+15*40+1,x
        sta screen+15*40,x
        sta screen+16*40,x
        inx
        cpx #39
        bne -
        ldy txa_
        lda text2,y
        bne +
        sta txa_
        tay
        lda text2,y
+       sta screen+15*40+39
        sta screen+16*40+39
        inc txa_
_x      jmp kend

; ---- 6. EMBER WAVE ---------------------------------------------------------
; The letters are holes in a black screen, and the colour behind them changes
; on every line.  32 columns, each at its own height, redrawn for every
; picture.
; The letters wait in four pages of eight columns, 32 bytes each.
FT      = $1608                 ; colours, 248 lines
REM     = $06e0                 ; height of the columns, the odd lines
i_embe  jsr blackout
        jsr clrwork
        jsr mk3d
        lda #$ff
        jsr setblk
        lda #>CSA               ; everything solid
        jsr _solid
        lda #>CSB
        jsr _solid
        ldy #3
-       lda srcpg,y
        jsr _sol1
        dey
        bpl -
        lda #0
        jsr fillcol
        sta txa_
        sta u0
        sta u1
        lda #BLANK
        jsr fillscr
        ldx #0                  ; colours
-       txa
        and #1                  ; every other line is a step ahead: softer
        asl a
        asl a
        stx t
        adc t
        lsr a
        lsr a
        and #15
        tay
        lda pal1+8,y            ; (without its darkest colours)
        sta FT,x
        inx
        cpx #248
        bne -
        ldx #0                  ; the columns hang on a big wave
        stx t3
_c      txa                     ; column*6
        asl a
        stx cnt
        adc cnt
        asl a
        tay
        lda sine,y              ; 0..31 lines
        clc
        adc #64
        lsr a
        lsr a
        pha
        and #7
        sta REM,x
        pla
        lsr a
        lsr a
        and #$fe
        clc
        adc #16
        tax                     ; half row
        jsr hrow
        iny                     ; screen, not colours; 4 columns in
        iny
        iny
        iny
        sta p
        sty p+1
        lda cnt
        clc
        adc #4
        adc p
        sta p
        bcc +
        inc p+1
+       ldy #0
        ldx #6
-       lda t3
        inc t3
        sta (p),y
        jsr p40
        dex
        bne -
        ldx cnt
        inx
        cpx #32
        bne _c
        jsr show
        lda #<k_embe
        ldx #>k_embe
        ldy #KE-1
        jsr setkern
        lda #2
        sta klih
        rts
srcpg   .byte $02,$05,$07,$17
_sol1   ldx #1
        bne +
_solid  ldx #6
+       sta p+1
        tya
        pha
        ldy #0
        sty p
        lda #$ff
-       sta (p),y
        iny
        bne -
        inc p+1
        dex
        bne -
        pla
        tay
        rts

f_embe  lda u1                  ; half a character further
        eor #4
        sta u1
        beq _draw
        lda time                ; a new column comes in
        and #3
        bne _col
        ldy txa_
        lda text1,y
        bne +
        sta txa_
        tay
        lda text1,y
+       inc txa_
        jsr bigchr
        lda time
        and #3
_col    asl a                   ; *32
        asl a
        asl a
        asl a
        asl a
        tay
        inc time
        lda u0
        jsr _src
        sta q
        stx q+1
        sty t3
        ldy #0
_i      sty t
        ldy t3
        lda BC,y
        iny
        sty t3
        eor #$ff
        ldy t
        sta (q),y
        iny
        cpy #32
        bne _i
        lda u0
        adc #0                  ; (carry is set)
        and #31
        sta u0
_draw   lda buf                 ; where the picture will be shown from
        lsr a
        lsr a
        lsr a
        and #1
        tax
        lda u1
        ora #$80
        sta u2,x
        lda #<CSA
        sta p
        lda buf
        sta p+1
        lda #0
        sta cnt
_c      clc                     ; source
        adc u0
        and #31
        jsr _src
        sta _ld+1
        stx _ld+2
        lda cnt                 ; height
        asl a
        asl a
        asl a
        adc frames
        adc frames
        adc frames
        tay
        lda sine,y
        clc
        adc #64
        lsr a
        lsr a
        lsr a
        lsr a
        ldy cnt
        adc REM,y
        sta t
        clc
        adc p
        sta _s1+1
        lda p+1
        adc #0
        sta _s1+2
        ldy #31
_ld     lda $ffff,y
_s1     sta $ffff,y
        dey
        bpl _ld
        ldx #6                  ; wipe what is left above and below
        ldy t
-       dey
        bmi +
        lda #$ff
        sta (p),y
        dex
        bne -
+       lda t
        clc
        adc #32
        tay
        ldx #6
        lda #$ff
-       cpy #48
        bcs +
        sta (p),y
        iny
        dex
        bne -
+       lda p
        clc
        adc #48
        sta p
        bcc +
        inc p+1
+       inc cnt
        lda cnt
        cmp #32
        bne _c
        jmp swap
; source column A -> A/X
_src    pha
        lsr a
        lsr a
        lsr a
        tax
        lda srcpg,x
        tax
        pla
        asl a
        asl a
        asl a
        asl a
        asl a
        rts

KE      = 66                    ; only the lines with letters on them: the
;                                 waiting costs most of the time
k_embe  pha
        txa
        pha
        tya
        pha
        lda $ff13
        lsr a
        lsr a
        lsr a
        and #1
        tax
        lda u2,x
        sta $ff07
        lda frames
        asl a
        and #63
        tax
        ldy #KE-1
_l      lda FT,x
-       cpy $ff1d
        bcs -
        sta $ff15
        inx
        iny
        cpy #KE+73
        bne _l
        lda #0
        sta $ff15
        jmp kend
