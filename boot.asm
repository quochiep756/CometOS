[BITS 16]
[ORG 0x7C00]

start:
    cli                     ; Disable interrupts
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    ; 1. Enable A20 Line (Fast method)
    in al, 0x92
    or al, 2
    out 0x92, al

    ; 2. Set up 4-Level 64-bit Paging (Identity map the first 2MB)
    ; PML4 -> 0x1000, PDPT -> 0x2000, PD -> 0x3000
    mov edi, 0x1000
    mov cr3, edi            ; Point CR3 to PML4
    xor eax, eax
    mov ecx, 4096
    rep stosd               ; Clear memory from 0x1000 to 0x5000

    ; PML4[0] -> PDPT
    mov dword [0x1000], 0x2003
    ; PDPT[0] -> PD
    mov dword [0x2000], 0x3003
    ; PD[0] -> 2MB Huge Page (0x00000000 | Present | Writable | 2MB Page)
    mov dword [0x3000], 0x00000083

    ; 3. Enable PAE (Physical Address Extension) in CR4
    mov eax, cr4
    or eax, 1 << 5          ; Set PAE bit
    mov cr4, eax

    ; 4. Set Long Mode Bit in EFER MSR (0xC0000080)
    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8          ; Set LME bit (Long Mode Enable)
    wrmsr

    ; 5. Load 64-bit GDT
    lgdt [gdt64_pointer]

    ; 6. Enable Paging & Protected Mode in CR0
    mov eax, cr0
    or eax, (1 << 31) | (1 << 0)  ; Set PG and PE bits
    mov cr0, eax

    ; 7. Far jump into 64-bit Long Mode!
    jmp 0x08:long_mode_start

; ===================================================
; 64-BIT GLOBAL DESCRIPTOR TABLE (GDT)
; ===================================================
gdt64:
    dq 0x0000000000000000             ; Null Descriptor
.code: equ $ - gdt64
    dq 0x00209A0000000000             ; 64-bit Code Segment (L=1, D=0)
.data: equ $ - gdt64
    dq 0x0000920000000000             ; 64-bit Data Segment
gdt64_pointer:
    dw $ - gdt64 - 1
    dq gdt64

; ===================================================
; 🚀 PURE 64-BIT LONG MODE CODE SECTION
; ===================================================
[BITS 64]
long_mode_start:
    ; Reload segment registers with 64-bit data selector
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    ; Clear the VGA Screen (80x25 characters) with Blue/Cyan background
    mov rdi, 0xB8000                   ; 64-bit address of VGA text memory
    mov rax, 0x1F201F201F201F20        ; Fill with Blue bg, White text, Space char
    mov rcx, 500                       ; 80 * 25 / 4 = 500 qwords
    rep stosq

    ; Print CometOS 64 Strings
    mov rsi, msg_title
    mov rdi, 0xB8000 + (80 * 2 * 2)    ; Row 2
    call print_string_64

    mov rsi, msg_info
    mov rdi, 0xB8000 + (80 * 2 * 4)    ; Row 4
    call print_string_64

    mov rsi, msg_status
    mov rdi, 0xB8000 + (80 * 2 * 6)    ; Row 6
    call print_string_64

    ; Halt the CPU in 64-bit Mode
hang_64:
    hlt
    jmp hang_64

; 64-bit String Print Subroutine (Writes directly to VGA buffer)
print_string_64:
.next_char:
    lodsb                              ; Load byte at [RSI] into AL, RSI++
    test al, al
    jz .done
    mov ah, 0x1E                       ; Color: Yellow on Blue
    stosw                              ; Store AX into [RDI], RDI += 2
    jmp .next_char
.done:
    ret

; ===================================================
; 64-BIT STRINGS DATA
; ===================================================
msg_title   db "  * . : * = = = = = > CometOS 64-Bit Edition < = = = = = * : . *  ", 0
msg_info    db "  [ OK ] CPU switched to 64-Bit Long Mode (x86_64) successfully!   ", 0
msg_status  db "  [ OK ] 4-Level Paging (PML4) Enabled | 64-Bit Registers Active   ", 0

; ===================================================
; Boot signature
; ===================================================
times 510 - ($ - $$) db 0
dw 0xAA55