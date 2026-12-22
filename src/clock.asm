; Win64 leaf function. RCX = unsigned 64-bit count of played stereo frames.
; Wrap first, then convert the small remainder, so repeated loops never lose
; sub-frame precision. No stack frame, imported helpers or double constants.
.const
sampleRate REAL4 48000.0
.code
loopSeconds PROC
    mov     rax, rcx
    xor     edx, edx
    mov     ecx, 3936000        ; 82 s * 48000 Hz
    div     rcx
    cvtsi2ss xmm0, edx
    divss   xmm0, sampleRate
    ret
loopSeconds ENDP
END
