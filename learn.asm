
.MODEL small
.STACK 1024

.DATA
  v1 db 'hola '
  v2 db 'juan '
  v3 db 'wasa$'
  msg db 'Soy el peperoni$'
  arr dw v1, v2, v3
  num1 db 25d
  num2 db 34d
.CODE

MAIN PROC
    mov dx, @data
    mov ds, dx
    xor dx, dx
   
    mov al, num1
    
    CMP al,num1
    JGE CASE1
    JL CASE2
    CASE1:
    mov ah, 09h
    mov dx, offset msg
    int 21h
    jmp CASE3
    CASE2:
    mov ah, 09h
    mov dx, arr
    int 21h

    CASE3:

    .exit
    MAIN ENDP

    END MAIN
