; ---------------------------------------------------------------------------
;  bigchr: ROM letter A, enlarged from 8x8 to 32x32 with rounded corners.
;  The pixel doubling rule of Scale2x, eight pixels at a time, done twice.
;  Result: four columns of 32 bytes at BC.
; ---------------------------------------------------------------------------
BC      = $0600                 ; result, and work space behind it
B0      = $0688                 ; 1+8+1, blank column either side is implied
B1      = $06a0                 ; two columns of 1+16+1
bigchr  sta p
        lda #0
        asl p
        rol a
        asl p
        rol a
        asl p
        rol a
        ora #$d0
        sta p+1
        ldx #$48-1
        lda #0
-       sta $0680,x
        dex
        bpl -
        php
        sei
        sta $ff3e               ; ROM on
        ldy #7
-       lda (p),y
        sta B0+1,y
        dey
        bpl -
        sta $ff3f
        plp
        ldx #7                  ; first doubling: 8 lines, one byte wide
_a      lda B0+1,x
        sta u4
        lsr a
        sta u5                  ; left neighbours
        lda u4
        asl a
        sta u6                  ; right
        lda B0,x
        sta u7                  ; above
        lda B0+2,x
        sta u8                  ; below
        jsr scale
        txa
        asl a
        tay
        lda tb
        sta B1+1,y
        lda tb+1
        sta B1+1+18,y
        lda tb+2
        sta B1+2,y
        lda tb+3
        sta B1+2+18,y
        dex
        bpl _a
        ldx #15                 ; second: 16 lines, two bytes
_b      lda B1+1,x
        sta u4
        lsr a
        sta u5
        lda B1+1+18,x
        asl a
        lda u4
        rol a
        sta u6
        lda B1,x
        sta u7
        lda B1+2,x
        sta u8
        jsr scale
        txa
        asl a
        tay
        lda tb
        sta BC,y
        lda tb+1
        sta BC+32,y
        lda tb+2
        sta BC+1,y
        lda tb+3
        sta BC+33,y
        lda B1+1,x
        lsr a
        lda B1+1+18,x
        sta u4
        ror a
        sta u5
        lda u4
        asl a
        sta u6
        lda B1+18,x
        sta u7
        lda B1+2+18,x
        sta u8
        jsr scale
        txa
        asl a
        tay
        lda tb
        sta BC+64,y
        lda tb+1
        sta BC+96,y
        lda tb+2
        sta BC+65,y
        lda tb+3
        sta BC+97,y
        dex
        bpl _b
        rts

; u4 pixels, u5 left, u6 right, u7 above, u8 below -> tb: top l r, bottom l r
scale   lda u5                  ; no corner where left=right or above=below
        eor u6
        sta t4
        lda u7
        eor u8
        and t4
        sta t4
        lda u5                  ; top left: left = above
        eor u7
        jsr corn
        sta t5
        lda u6                  ; top right: right = above
        eor u7
        jsr corn2
        ldy #0
        jsr weave
        lda u5
        eor u8
        jsr corn
        sta t5
        lda u6
        eor u8
        jsr corn2
        ldy #2
weave   sta t3                  ; t5 and t3, bit by bit, into two bytes
        jsr +
        iny
+       lda #4
        sta t2
-       asl t5
        rol a
        asl t3
        rol a
        dec t2
        bne -
        sta tb,y
        rts
corn    eor #$ff                ; where it is a corner take the left pixel,
        and t4                  ; else the middle one
        sta t2
        lda u5
        jmp +
corn2   eor #$ff
        and t4
        sta t2
        lda u6
+       eor u4
        and t2
        eor u4
        rts
