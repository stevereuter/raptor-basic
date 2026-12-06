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
; we start at the first character, which is the highest, then loop through each
; shifting the previous as we go.
; - So the first number gets stored as a 1
; - if there is another number it becomes 10
; - if there is another number it becomes 100
string_to_byte:
    lda (RT_PARAM_1),y      ; string length
    beq @setMin
    tax                     ; X = remaining char count (loop counter)

    ; advance RT_PARAM_1 by +2 so index Y = 0..len-1 points directly to chars
    lda RT_PARAM_1
    clc
    adc #2
    sta RT_PARAM_1
    bcc +
    inc RT_PARAM_1 + 1
+
    lda #0
    sta RT_TEMP             ; running total
    ldy #0                  ; char index

@loop:
    lda (RT_PARAM_1),y      ; get the next character
    sec
    sbc #48                 ; convert from PETSCII to number
    bcc @nextChar           ; ignore if below range
    cmp #10
    bcs @nextChar           ; ignore if above range

    sta RT_TEMP + 1         ; store current number to temp 2

    ; multiply current total x10 because the number in temp 2 goes after it
    lda RT_TEMP
    asl                     ; shift bit x2
    bcs @setMax
    sta RT_TEMP             ; temp = val x2

    asl                     ; shift bit x4
    bcs @setMax
    asl                     ; shift bit x8
    bcs @setMax

    clc
    adc RT_TEMP             ; temp = x10 (val x8) + (val x2) = val x10
    bcs @setMax

    ; add multiple to the new value
    clc
    adc RT_TEMP + 1         ; update the total, add the multiple and the existing value
    bcs @setMax             ; set to max if overflow
    sta RT_TEMP

@nextChar:
    iny                     ; increment y, next register/character
    dex                     ; decrement x, character count
    bne @loop               ; process the next character, count is not zero          

    lda RT_TEMP             ; move the grand total back to a
    jmp @return

@setMax:
    lda #$FF

@return:
    ldy #0                  ; rest y
    sta (RT_RTN_REF),y      ; store the byte value
    rts

@setMin:
    lda #0
    jmp @return

; -------------------------- INT(string) convert string to 16-bit unsigned int
; we start at the first character, which is the highest, then loop through each
; shifting the previous as we go, just like the byte version.
; uses param 2 to hold the current digit while shifting/clamping
; uses param 3 (low/high) for holding the running total
string_to_int:
    ldy #0
    lda (RT_PARAM_1),y      ; string length
    beq @setMin
    tax                     ; X = remaining char count (loop counter)

    ; advance RT_PARAM_1 by +2 so index Y = 0..len-1 points directly to chars
    lda RT_PARAM_1
    clc
    adc #2
    sta RT_PARAM_1
    bcc +
    inc RT_PARAM_1 + 1
+
    lda #0
    sta RT_PARAM_3          ; running total low byte
    sta RT_PARAM_3 + 1      ; running total high byte
    ldy #0                  ; char index

@loop:
    lda (RT_PARAM_1),y      ; get the next character
    sec
    sbc #48                 ; convert from PETSCII to number
    bcc @nextChar           ; ignore below '0'
    cmp #10
    bcs @nextChar           ; ignore above '9'
    sta RT_PARAM_2          ; park current digit (0..9)

    ; 1) total * 2 (shift 16-bit RT_PARAM_3 left by 1)
    asl RT_PARAM_3
    rol RT_PARAM_3 + 1
    bcs @setMax

    ; save (total * 2) in RT_TEMP / RT_TEMP + 1
    lda RT_PARAM_3
    sta RT_TEMP
    lda RT_PARAM_3 + 1
    sta RT_TEMP + 1

    ; 2) total * 4
    asl RT_PARAM_3
    rol RT_PARAM_3 + 1
    bcs @setMax

    ; 3) total * 8
    asl RT_PARAM_3
    rol RT_PARAM_3 + 1
    bcs @setMax

    ; 4) total * 10 = (total * 8) + (total * 2)
    lda RT_PARAM_3
    clc
    adc RT_TEMP
    sta RT_PARAM_3
    lda RT_PARAM_3 + 1
    adc RT_TEMP + 1
    sta RT_PARAM_3 + 1
    bcs @setMax

    ; 5) add current digit from RT_PARAM_2 to 16-bit total
    lda RT_PARAM_3
    clc
    adc RT_PARAM_2
    sta RT_PARAM_3
    lda RT_PARAM_3 + 1
    adc #0
    sta RT_PARAM_3 + 1
    bcs @setMax

@nextChar:
    iny                     ; next character index
    dex                     ; decrement remaining char count
    bne @loop
    jmp @return

@setMax:
    lda #$FF
    sta RT_PARAM_3
    sta RT_PARAM_3 + 1

@return:
    ldy #0
    lda RT_PARAM_3
    sta (RT_RTN_REF),y      ; store low byte
    ldy #1
    lda RT_PARAM_3 + 1
    sta (RT_RTN_REF),y      ; store high byte
    ldy #0                  ; restore Y = 0 invariant
    rts

@setMin:
    lda #0
    sta RT_PARAM_3
    sta RT_PARAM_3 + 1
    jmp @return
