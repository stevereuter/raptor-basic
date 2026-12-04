; -------------------------- goto
goto:
    ; load the pointer from param 1 into current position
    lda RT_PARAM_1
    sta RT_CUR_POS
    lda RT_PARAM_1 + 1
    sta RT_CUR_POS + 1
    rts
