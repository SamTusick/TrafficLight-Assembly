;
; TrafficLight_G6.asm
;
; Created: 11/28/2025 1:50:42 AM
; Authors : Kayla Kerr, Samuel Tusick, Roderick Lee
; Not able to add a hardware timer with an interrupt
;

;                   Vector Table
;---------------------------------------------------------------
.org 0x0000                   ; reset vector
          jmp       main

.org INT0addr                 ; External Interrupt Request 0.
          rjmp      walkRequested_EW

.org INT1addr                 ; External Interrupt Request 1
          rjmp      walkRequested_NS

.org INT_VECTORS_SIZE         ; end vector table    


;                   Global Variables 
;---------------------------------------------------------------
.equ DELAY_MS = 100000 * (128 / 256.0) - 1

.equ N_S_GREEN_PIN   = PB2
.equ N_S_YELLOW_PIN  = PB3
.equ N_S_RED_PIN     = PB4
      
.equ N_S_WW_PIN      = PB1
.equ N_S_DW_PIN      = PB0
      
.equ N_S_BTN_PIN     = PD3 
      
      
.equ E_W_GREEN_PIN   = PC3
.equ E_W_YELLOW_PIN  = PC2
.equ E_W_RED_PIN     = PC1
      
.equ E_W_WW_PIN      = PC4  
.equ E_W_DW_PIN      = PC5 
      
.equ E_W_BTN_PIN     = PD2

.def N_S_WALK = r21
.def E_W_WALK = r22

          rjmp      main


;                   GPIO Set-Up
;----------------------------------------------------------
gpio_start:
          ; set LEDs for output
          sbi       DDRB, N_S_GREEN_PIN
          sbi       DDRB, N_S_YELLOW_PIN
          sbi       DDRB, N_S_RED_PIN
          sbi       DDRB, N_S_WW_PIN
          sbi       DDRB, N_S_DW_PIN

          sbi       DDRC, E_W_GREEN_PIN
          sbi       DDRC, E_W_YELLOW_PIN
          sbi       DDRC, E_W_RED_PIN
          sbi       DDRC, E_W_WW_PIN
          sbi       DDRC, E_W_DW_PIN

          ; turn all LEDs on (Used for testing)
          ;sbi       PORTC, E_W_GREEN_PIN
          ;sbi       PORTC, E_W_YELLOW_PIN
          ;sbi       PORTC, E_W_RED_PIN
          ;sbi       PORTC, E_W_WW_PIN
          ;sbi       PORTC, E_W_DW_PIN
          
          ;sbi       PORTB, N_S_GREEN_PIN
          ;sbi       PORTB, N_S_YELLOW_PIN
          ;sbi       PORTB, N_S_RED_PIN
          ;sbi       PORTB, N_S_WW_PIN
          ;sbi       PORTB, N_S_DW_PIN

          ; set buttons for input (pull-up)
          cbi       DDRD, N_S_BTN_PIN                    ; PD3 input
          sbi       PORTD, N_S_BTN_PIN                   ; enable pull up

          cbi       DDRD, E_W_BTN_PIN                    ; PD2 input
          sbi       PORTD, E_W_BTN_PIN                   ; enable pull up


          ret

;----------------------------------------------------------
delay:
          ; Load TCNT1H:TCNT1L with initial count
          clr       r20
          sts       TCNT1H, r20
          sts       TCNT1L, r20

          ; Load OCR1AH:OCR1AL with stop count
          ldi       r20, high(DELAY_MS)
          sts       OCR1AH, r20
          ldi       r20, low(DELAY_MS) 
          sts       OCR1AL, r20
          
          ; Load TCCR1A & TCCR1B
          clr       r20
          sts       TCCR1A, r20                       ; CTC mode
          ldi       r20, (1 << WGM12) | (1 << CS12)
          sts       TCCR1B, r20                       ; Clock Prescaler – setting the clock starts the timer

          ; Monitor OCF1A flag in TIFR1
Monitor_OCF1A:
          sbis      TIFR1, OCF1A
          rjmp      Monitor_OCF1A

          ; Stop timer by clearing clock (clear TCCR1B)
          clr       r20
          sts       TCCR1B, r20

          ; Clear OCF1A flag – write a 1 to OCF1A bit in TIFR1
          ldi       r20, (1 << OCF1A)
          out       TIFR1, r20

          ; Repeat steps again for multiple timers
          ret                                         ; delay

;                     1. Traffic Light Timing      
;----------------------------------------------------------       

START_CYCLE:
          ; start N_S Light
          cbi       PORTB, N_S_GREEN_PIN
          cbi       PORTB, N_S_YELLOW_PIN
          sbi       PORTB, N_S_RED_PIN

          ; start E_W Light
          sbi       PORTC, E_W_RED_PIN
          cbi       PORTC, E_W_YELLOW_PIN
          cbi       PORTC, E_W_GREEN_PIN

          ; set all crosswalk LEDs
          sbi       PORTB, N_S_DW_PIN
          cbi       PORTB, N_S_WW_PIN  
          sbi       PORTC, E_W_DW_PIN
          cbi       PORTC, E_W_WW_PIN   
                 
N_S_CYCLE:
          ; cycle lights
          rcall     delay
          rcall     delay     
          rcall     delay
          cbi       PORTB, N_S_RED_PIN

          tst       N_S_WALK
          breq      N_S_NO_WALK

          ; set up crosswalk 
          cbi       PORTB, N_S_DW_PIN
          sbi       PORTB, N_S_WW_PIN  



; continue normal cycle
N_S_NO_WALK:
          sbi       PORTB, N_S_GREEN_PIN

          rcall     delay
          rcall     delay
          rcall     delay
          cbi       PORTB, N_S_GREEN_PIN
          sbi       PORTB, N_S_YELLOW_PIN

          tst     N_S_WALK
          breq    NS_NoBlink
          ldi       r19,3
NS_Blink:
          sbi       PORTB, N_S_WW_PIN
          rcall     delay
          cbi       PORTB, N_S_WW_PIN 
          rcall     delay
          dec       r19
          brne      NS_Blink

NS_NoBlink:
;         stop crosswalk LEDs
          sbi       PORTB, N_S_DW_PIN
          clr       N_S_WALK
          rcall     delay
          rcall     delay
          rcall     delay
          cbi       PORTB, N_S_YELLOW_PIN
          sbi       PORTB, N_S_RED_PIN


          
          rcall     delay
          rcall     delay
          rcall     delay
               
E_W_CYCLE:
          ; cycle lights
          cbi       PORTC, E_W_RED_PIN

          tst       E_W_WALK
          breq      E_W_NO_WALK
          cbi       PORTC, E_W_DW_PIN
          sbi       PORTC, E_W_WW_PIN

E_W_NO_WALK:  
          sbi       PORTC, E_W_GREEN_PIN

          rcall     delay
          rcall     delay
          rcall     delay
          cbi       PORTC, E_W_GREEN_PIN
          sbi       PORTC, E_W_YELLOW_PIN

          tst     E_W_WALK
          breq    EW_NoBlink
          ldi     r19,3
EW_Blink:
          sbi       PORTC, E_W_WW_PIN
          rcall     delay
          cbi       PORTC, E_W_WW_PIN 
          rcall     delay
          dec       r19
          brne      EW_Blink

EW_NoBlink:
;         stop crosswalk LEDs
          sbi     PORTC, E_W_DW_PIN
          clr     E_W_WALK
          rcall     delay
          rcall     delay
          rcall     delay
          cbi       PORTC, E_W_YELLOW_PIN
          sbi       PORTC, E_W_RED_PIN

main:
          rcall     gpio_start

          ; E_W interrupt
          sbi       EIMSK, INT0
          ldi       r16, (0b010 << ISC00)
          sts       EICRA, r16
          
          ; N_S interrupt
          sbi       EIMSK, INT1
          ldi       r16, (0b010 << ISC10)
          sts       EICRA, r16

          sei                                     ; enable global interrupts
          
          rjmp      main_loop

main_loop:
          rcall     START_CYCLE         
          rcall     N_S_CYCLE
          rcall     E_W_CYCLE
          rjmp      main_loop

; handle N_S walk request 
; ------------------------------------------------------------------     
walkRequested_NS:
          ldi       N_S_WALK, 1                   ; N_S_WALK = true
  

          reti                                    ; btn_dec_isr

; handle E_W walk request 
; ------------------------------------------------------------------     
walkRequested_EW:
          ldi       E_W_WALK, 1                   ; E_W_WALK = true  

          reti                                    ; btn_dec_isr

; EW Crosswalk is on when EW Green light is on
; NS Crosswalk is on when NS Green light is on

; Read request flag
; if high jump into function is cycle loop
         ; turn on white and turn off red
; at end of loop clear flag and turn off white and turn red on
