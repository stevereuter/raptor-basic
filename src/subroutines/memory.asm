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

; PINT (Poke INT)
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

; Copy subroutines ---------------------------------------
; TODO: need to set the COUNT in the entry processor as it should always be known AOT, so we should be able to simply copy the COUNT to TEMP. Use an anonymous int for that when basingit on array size.

; COPY
; COPY REF TO ARRAY
; ARRAY                         -> RT_RTN_REF (variable pointer)
; REF                           -> RT_PARAM_1   (source)
; for copying memory values into a byte array
copy_ram_to_array:
    ; TODO: maybe do this AOT for speed
    ; use the array length for the length
    lda (RT_RTN_REF),y      ; low byte
    sta RT_TEMP
    iny
    lda (RT_RTN_REF),y      ; high byte
    sta RT_TEMP + 1
    ldy #0

    lda #1                  ; set step to 1
    sta RT_PARAM_3
    lda #0
    sta RT_PARAM_3 + 1

    ; Advance RT_RTN_REF past the 2-byte length header
    clc
    lda RT_RTN_REF
    adc #2
    sta RT_RTN_REF
    bcc +
    inc RT_RTN_REF + 1      ; if overflow, increment the high byte
+

    jmp copy_loop

; COPY
; COPY REF_A COUNT C TO REF_B [STEP = 1]
; REF_A     -> RT_PARAM_1   (source)
; REF_B     -> RT_RTN_REF   (destination / return)
; COUNT C   -> RT_PARAM_2   (required int)
; [STEP]      -> RT_PARAM_3   (default 1 forwards [2 bytes; COUNT=1, DIRECTION=0])
; for copying values from one or more registers to another
copy_ram_to_ram:
    ; check step
    lda RT_PARAM_3
    ora RT_PARAM_3 + 1
    bne +

    lda #1              ; default step to 1 if zero
    sta RT_PARAM_3
    lda #0
    sta RT_PARAM_3 + 1
+
    jmp copy_count_set

; COPY
; COPY REF TO ARRAY
; REF                                   -> RT_PARAM_1   (source)
; ARRAY                                 -> RT_RTN_REF   (destination / return)
; COUNT C COUNT (based on array size)   -> RT_PARAM_2   (required int)
; [STEP]                                -> RT_PARAM_3   (default 1 forwards [2 bytes; COUNT=1, DIRECTION=0])
; writes the values from a byte array into memory, with the option to change the increment (such as writing a vertical line on screen using STEP 40)
; NOTE: this requires the COUNT to be passed in by AOT based on the array size.
copy_array_to_ram:
    clc                     ; Advance RT_PARAM_1 past the 2-byte length header
    lda RT_PARAM_1
    adc #2
    sta RT_PARAM_1
    bcc +

    inc RT_PARAM_1 + 1      ; if overflow, increment the high byte
+
    
    lda RT_PARAM_3          ; set step to default 1 if zero
    ora RT_PARAM_3 + 1
    bne +

    lda #1
    sta RT_PARAM_3
    lda #0
    sta RT_PARAM_3 + 1
+

copy_count_set:
    lda RT_PARAM_2          ; copy count to temp
    sta RT_TEMP
    lda RT_PARAM_2 + 1
    sta RT_TEMP + 1

; reusable loop for copying data
copy_loop:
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

    ; Advance destination pointer by STEP (RT_PARAM_3)
    clc
    lda RT_RTN_REF
    adc RT_PARAM_3      ; add step
    sta RT_RTN_REF
    bcc copy_loop           ; loop if no rollover
    inc RT_RTN_REF + 1  ; increment high byte
    jmp copy_loop

@return:
    rts


; COPY
; COPY ARRAY_A TO ARRAY_B
; ARRAY_A                           -> RT_PARAM_1   (source)
; ARRAY_B                           -> RT_RTN_REF   (destination / return)
; copies data from ARRAY_A to ARRAY_B
; NOTE: this requires the COUNT to be passed in by AOT based on the low array size.
copy_array_to_array:
    ; Advance RT_RTN_REF past the 2-byte length header
    clc
    lda RT_RTN_REF
    adc #2
    sta RT_RTN_REF
    bcc +
    inc RT_RTN_REF + 1      ; if overflow, increment the high byte
+

    ; Advance RT_PARAM_1 past the 2-byte length header
    clc
    lda RT_PARAM_1
    adc #2
    sta RT_PARAM_1
    bcc +
    inc RT_PARAM_1 + 1      ; if overflow, increment the high byte
+

    ; set step to default 1
    lda #1
    sta RT_PARAM_3
    lda #0
    sta RT_PARAM_3 + 1

    jmp copy_count_set

