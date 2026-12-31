; subroutines that use direct memory operations

; POKE
; POKE REF, BYTE
; for setting a register to a single byte value
write_byte:
    lda RT_PARAM_1
    sta (RT_RTN_REF),y
    rts

; PEEK
; BYTE = PEEK(REF)
; reads the value from a register and returns it
read_byte:
    lda (RT_PARAM_1),y
    sta (RT_RTN_REF),y
    rts

; WRITE INT
; WRITE REF, INT
; writes an integer value to 2 consecutive byte registers (low and high values), such as the SID frequency
write_int:
    lda RT_PARAM_1
    sta (RT_RTN_REF),y
    iny
    lda RT_PARAM_1 + 1
    sta (RT_RTN_REF),y
    ldy #0
    rts

; READ
; BYTE_ARRAY = READ(REF)
; BYTE_ARRAY                        -> RT_RTN_REF (variable pointer)
; REF                               -> RT_PARAM_1   (source)
; STEP (not definable by user)      -> RT_PARAM_2   (default 1)
; for reading memory values into a byte array
read_array:
    ; use the array length for the length
    lda (RT_RTN_REF),y      ; low byte
    sta RT_TEMP
    iny
    lda (RT_RTN_REF),y      ; high byte
    sta RT_TEMP + 1
    ldy #0

    ; Advance RT_RTN_REF past the 2-byte length header
    clc
    lda RT_RTN_REF
    adc #2
    sta RT_RTN_REF
    bcc +
    inc RT_RTN_REF + 1      ; if overflow, increment the high byte
+
    jmp write_loop

; COPY
; COPY(FROM, TO [STEP = 1, COUNT = 1])
; FROM  -> RT_PARAM_1   (source)
; TO    -> RT_RTN_REF   (destination / return)
; STEP  -> RT_PARAM_2   (default 1 forwards [2 bytes; COUNT=1, DIRECTION=0])
; COUNT -> RT_PARAM_3   (default 1 int)
; for copying values from one or more registers to another
copy:
    ; copy the count to temp and use the write loop
    lda RT_PARAM_3
    sta RT_TEMP

    lda RT_PARAM_3 + 1
    sta RT_TEMP + 1
    
    jmp write_loop

; WRITE
; WRITE REF, BYTE_ARRAY [STEP BYTE = 1]
; writes the values from a byte array into memory, with the option to change the increment (such as writing a vertical line on screen using STEP 40)
write_array:
    ; Read 16-bit array length prefix into RT_TEMP
    lda (RT_PARAM_1),y      ; low byte
    sta RT_TEMP
    iny
    lda (RT_PARAM_1),y      ; high byte
    sta RT_TEMP + 1
    ldy #0

    ; Advance RT_PARAM_1 past the 2-byte length header
    clc
    lda RT_PARAM_1
    adc #2
    sta RT_PARAM_1
    bcc +
    inc RT_PARAM_1 + 1      ; if overflow, increment the high byte
+

write_loop:
    ; Stop when remaining length is 0
    lda RT_TEMP
    ora RT_TEMP + 1     ; bitwise check OR check
    beq @return         ; return if zero is returned

    ; Write current element to target register/address
    lda (RT_PARAM_1),y
    sta (RT_RTN_REF),y

    ; Decrement 16-bit remaining count
    lda RT_TEMP            
    bne +               ; skip high if not zero
    dec RT_TEMP + 1     ; high byte
+
    dec RT_TEMP         ; low byte

    ; Advance source array pointer by 1
    inc RT_PARAM_1      ; low byte
    bne +               ; skip high if not zero
    inc RT_PARAM_1 + 1  ; high byte
+

    ; Advance destination pointer by STEP (RT_PARAM_2)
    clc
    lda RT_RTN_REF
    adc RT_PARAM_2      ; add step
    sta RT_RTN_REF
    bcc write_loop           ; loop if no rollover
    inc RT_RTN_REF + 1  ; increment high byte
    jmp write_loop

@return:
    rts
