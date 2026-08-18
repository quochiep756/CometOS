[BITS 16]
[ORG 0x7C00]

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    ; 1. Reset ổ đĩa
    xor ax, ax
    xor dx, dx
    int 0x13

    ; 2. Đọc chuẩn 10 sectors vào RAM 0x8000 bằng lệnh AH=0x02
    mov ah, 0x02
    mov al, 10          ; Đọc 10 sectors (5,120 bytes)
    mov ch, 0           ; Cylinder 0
    mov cl, 2           ; Bắt đầu từ Sector 2
    mov dh, 0           ; Head 0
    mov dl, 0           ; Ổ Floppy 0
    mov bx, 0x8000      ; Địa chỉ nạp 0x8000
    int 0x13
    jc disk_error

    ; 3. Bật A20
    in al, 0x92
    or al, 2
    out 0x92, al

    ; 4. Thiết lập Paging 4 tầng (PML4)
    mov edi, 0x1000
    mov cr3, edi
    xor eax, eax
    mov ecx, 4096
    rep stosd

    mov dword [0x1000], 0x2003
    mov dword [0x2000], 0x3003
    mov dword [0x3000], 0x00000083

    ; 5. Bật Long Mode
    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8
    wrmsr

    lgdt [gdt64_ptr]

    mov eax, cr0
    or eax, (1 << 31) | (1 << 0)
    mov cr0, eax

    ; Nhảy vào Kernel 64-bit
    jmp 0x08:0x8000

disk_error:
    mov ah, 0x0E
    mov al, 'E'
    int 0x10
    hlt
    jmp disk_error

gdt64:
    dq 0x0000000000000000
.code: equ $ - gdt64
    dq 0x00209A0000000000
.data: equ $ - gdt64
    dq 0x0000920000000000
gdt64_ptr:
    dw $ - gdt64 - 1
    dq gdt64

times 510 - ($ - $$) db 0
dw 0xAA55