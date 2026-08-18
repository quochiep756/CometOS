@echo off
nasm -f bin bootloader.asm -o bootloader.bin
nasm -f bin kernel.asm -o kernel.bin
cmd /c "copy /b bootloader.bin+kernel.bin os.img > nul"
qemu-system-x86_64 -fda os.img
