; -------------------------- number parsers
; -------------------------- STR(byte) convert byte to string
byte_to_string:
    ldx #0                  ; for counting each step
    ldy #1                  ; get the size
    lda (RT_RTN_REF),y
    ldy #2                  ; set y to the data
    sta RT_TEMP + 1         ; save the size
    lda RT_PARAM_1          ; load the value
-                           ; count 100s
    sec
    sbc #100              ; subtract 100
    bcc +                   ; jump out if negative

    inx                     ; increment 100 counter
    jmp -                   ; repeat
+
    adc #100              ; get back to positive
    sta RT_TEMP             ; hold the remainder

    lda RT_TEMP + 1         ; get the size
    cmp #3                  ; check if less than 3
    bcc +                   ; skip 100s

    txa                     ; load the 100s count
    beq +                   ; skip if zero
    clc
    adc #48                 ; convert to PETSCII
    sta (RT_RTN_REF),y      ; store the 100s
    iny                     ; increment pointer
+
    lda RT_TEMP             ; restore the remainder
    ldx #0                  ; reset counter
-                           ; count 10s
    sec
    sbc #10                 ; subtract 10
    bcc +                   ; jump if negative

    inx                     ; increment 10 count
    jmp -                   ; repeat
+
    adc #10                 ; get back to positive
    sta RT_TEMP             ; hold the remainder 1s

    lda RT_TEMP + 1         ; get the size
    cmp #2                  ; check if less than 2
    bcc +                   ; skip 10s

    txa                     ; transfer the 10s
    bne @write_10s          ; write 10s if not zero
    cpy #2                  ; check if there were no 100s
    beq +                   ; prevent leading zero
@write_10s:
    clc
    adc #48                 ; convert to PETSCII
    sta (RT_RTN_REF),y      ; store the 10s
    iny                     ; increment pointer
+
    ; store the 1s
    lda RT_TEMP             ; restore the remainder
    adc #48                 ; convert to PETSCII
    sta (RT_RTN_REF),y      ; store it
    tya                     ; get the pointer offset
    sec
    sbc #1                  ; convert it to length
    ldy #0
    sta (RT_RTN_REF),y      ; store the length
    rts

; -------------------------- STR(int) convert int to string

; -------------------------- string parsers
; -------------------------- BYTE(string) convert string to byte
; Input:  RT_PARAM_1 points to [len_lo, len_hi, char0, char1, ...]
; Output: Result stored at (RT_RTN_REF), clamped to 255 on overflow
string_to_byte:
    ldy #$00
    lda (RT_PARAM_1),y      ; string length (assumes 1..255 in low byte)
    beq @zero
    tax                     ; X = remaining char count (loop counter)

    ; advance RT_PARAM_1 by +2 so index Y = 0..len-1 points directly to chars
    lda RT_PARAM_1
    clc
    adc #$02
    sta RT_PARAM_1
    bcc +
    inc RT_PARAM_1 + 1
+
    lda #$00
    sta RT_TEMP             ; running total (clamped to 255)
    ldy #$00                ; char index

@loop:
    lda (RT_PARAM_1),y
    sec
    sbc #$30                ; ASCII/PETSCII '0' -> 0
    bcc @next               ; ignore non-digits if any
    cmp #$0A
    bcs @next               ; ignore > '9'

    sta RT_TEMP + 1         ; save digit (0..9)

    ; multiply current total in RT_TEMP by 10:
    ; total * 10 = (total * 8) + (total * 2)
    lda RT_TEMP
    asl                     ; * 2
    bcs @clamp
    sta RT_TEMP             ; temp = val * 2

    asl                     ; * 4
    bcs @clamp
    asl                     ; * 8
    bcs @clamp

    clc
    adc RT_TEMP             ; (val * 8) + (val * 2) = val * 10
    bcs @clamp

    ; add current digit
    clc
    adc RT_TEMP + 1
    bcs @clamp
    sta RT_TEMP

@next:
    iny
    dex
    bne @loop

    lda RT_TEMP
    jmp @store

@clamp:
    lda #$FF

@store:
    ldy #$00
    sta (RT_RTN_REF),y
    rts

@zero:
    lda #$00
    jmp @store

; -------------------------- INT(string) convert int to byte
