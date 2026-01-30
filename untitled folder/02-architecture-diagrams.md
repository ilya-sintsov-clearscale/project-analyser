# WSODFix System Architecture Diagrams

## System Architecture

![System Architecture](02-architecture-diagram.svg)

**Components:**
- Main Control Loop (main.c) - Initialization sequence and interrupt wait loop
- Hardware Abstraction Layer - STM32 HAL for GPIO, UART, Timers
- Hardware - Physical peripherals
- External Devices - Nokia phone, FBus protocol, LED indicators

## Interrupt Flow

![Interrupt Flow](02-interrupt-flow.svg)

**Interrupt types:**
- UART RX: Byte reception → ring buffer → message parsing → CRC validation → ACK
- UART TX: Transmission complete → check flags → send format command
- Timer: 1ms tick → increment counter → toggle LEDs based on state

## FBus Protocol State Machine

![FBus State Machine](02-fbus-state-machine.svg)

**States:**
1. INIT - Send sync and handshake
2. WAIT_ACK - Receive phone acknowledgment
3. WAIT_TX_COMPLETE - Wait for TX interrupt
4. FORMATTING - Send format command, wait 40-50s
5. COMPLETE - Operation finished

## Complete Repair Sequence

![Repair Sequence](02-repair-sequence.svg)

**Flow:**
1. Power on and system initialization
2. Enter service mode via GPIO pulse sequence
3. FBus handshake exchange
4. Send format command
5. Wait for phone to format (40-50 seconds)
6. Receive completion acknowledgment

## FBus Message Structure

```
┌────┬────┬────┬────┬────┬────┬─────────────┬────┬────┐
│ 1E │ DA │ SA │ MT │MSB │LSB │  Payload    │ECRC│OCRC│
└────┴────┴────┴────┴────┴────┴─────────────┴────┴────┘
Frame Dest Src  Msg  Size     0-8 bytes    Even Odd
 ID   Addr Addr Type                       CRC  CRC
```

**Fields:**
- Frame ID: 0x1E (constant)
- Dest Addr: 0x10 (MCU) or 0x00 (Phone)
- Src Addr: 0x00 (Phone) or 0x10 (MCU)
- Message Type: 0x15 (Handshake), 0x7F (ACK), 0x58 (Format)
- Payload Size: 0x0000 - 0x0008 (0-8 bytes)
- Even/Odd CRC: XOR checksum

## Timing-Critical Sequences

**Service Mode Entry:**
```
10000ms wait
→ PB1 HIGH (987ms)
→ PB1 LOW (849ms)
→ PB1 HIGH (592ms)
→ PB1 LOW
→ 5000ms wait
```

**LED Status Rates:**
- Service mode: 1000ms period (1 Hz blink)
- Formatting: 30ms period (33 Hz fast blink)
- Complete: 0ms (solid on)
