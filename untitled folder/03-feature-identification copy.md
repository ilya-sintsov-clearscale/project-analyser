# Phase 3: Feature Identification

## Overview

WSODFix is single-purpose embedded firmware with no traditional "user interface." Features are hardware operations executed automatically upon power-on.

## Feature Inventory

### Hardware Features (Automatically Executed)

#### F1: System Initialization
**Location:** `/project/src/main.c:256-376`
**Type:** System/Critical
**Complexity:** High
**Priority:** Critical
**Trigger:** Power-on/Reset

**Sub-features:**
- F1.1: Clock configuration (HSE + PLL → 72 MHz)
- F1.2: GPIO initialization (PC13, PB12, PB1)
- F1.3: UART3 initialization (115200 baud)
- F1.4: Timer initialization (TIM2 for LED, TIM4 for systick)

**Business Rules:**
- Must complete before any other operations
- Failure enters infinite error loop
- LEDs indicate error state (both on solid)

---

#### F2: Service Mode Entry
**Location:** `/project/src/main.c:189-206`
**Type:** Hardware Control/Critical
**Complexity:** Medium
**Priority:** Critical
**Trigger:** After system initialization

**Description:** Pulse GPIO pin (PB1) with precise timing to put Nokia phone into service/flashing mode.

**Pulse Sequence:**
1. 10 second initial delay
2. HIGH for 987ms
3. LOW for 849ms
4. HIGH for 592ms
5. LOW
6. 5 second final delay

**Business Rules:**
- Timing must be precise (microsecond accuracy)
- Sequence is phone-specific (N-Gage/N-Gage QD)
- LED blinks at 1 Hz during this phase

---

#### F3: FBus Communication Initialization
**Location:** `/project/src/main.c:208-228`
**Type:** Protocol/Critical
**Complexity:** Medium
**Priority:** Critical
**Trigger:** After service mode entry

**Sub-features:**
- F3.1: Send synchronization bytes (0x55 x6)
- F3.2: 60ms delay
- F3.3: Send handshake message (0x15 command)
- F3.4: Start interrupt-driven UART reception

**Business Rules:**
- Must follow service mode entry
- 60ms delay required between sync and handshake
- UART must be in interrupt mode for reception

---

#### F4: FBus Message Reception
**Location:** `/project/src/main.c:59-162`
**Type:** Protocol/Critical
**Complexity:** High
**Priority:** Critical
**Trigger:** UART interrupt (byte received)

**Sub-features:**
- F4.1: Ring buffer management (32-byte circular buffer)
- F4.2: Frame ID detection (search for 0x1E)
- F4.3: Message extraction (16-byte frame)
- F4.4: Payload size validation (1-8 bytes)
- F4.5: CRC validation (even/odd XOR)
- F4.6: Destination address check (must be 0x10 for MCU)
- F4.7: Frame counter extraction and tracking

**Business Rules:**
- Invalid payload size: silently ignore message
- CRC mismatch: silently ignore message
- Wrong destination: silently ignore message
- Frame counter cycles 0x40-0x47
- Valid message triggers ACK response

---

#### F5: FBus Message Acknowledgment
**Location:** `/project/src/main.c:130-143`
**Type:** Protocol/Critical
**Complexity:** Medium
**Priority:** Critical
**Trigger:** Valid FBus message received (except if message type is 0x7F)

**Sub-features:**
- F5.1: Build ACK frame (0x7F message type)
- F5.2: Include original message type in payload
- F5.3: Include frame counter minus 0x40
- F5.4: Calculate and append CRC
- F5.5: Transmit ACK via UART interrupt

**Business Rules:**
- Don't ACK an ACK (0x7F → no response)
- ACK must include frame counter adjusted by -0x40
- CRC must be correct

---

#### F6: Format Initiation
**Location:** `/project/src/main.c:167-187`
**Type:** Format Operation/Critical
**Complexity:** High
**Priority:** Critical
**Trigger:** Handshake ACK transmission complete

**Sub-features:**
- F6.1: Wait for handshake ACK TX complete interrupt
- F6.2: Check `initiate_format` flag
- F6.3: Build format command message (0x58)
- F6.4: Set LED to fast blink (30ms period)
- F6.5: Transmit format command
- F6.6: Clear `initiate_format` flag

**Message Structure:**
```
0x1E 0x00 0x10 0x58  - Header (format command)
0x00 0x08            - Payload size (8 bytes)
0x00 0x0B 0x00 0x07  - Payload data
0x06 0x00 0x01 0x41  - More payload
0x09 0x1D            - CRC
```

**Business Rules:**
- Only sent after successful handshake
- LED changes to fast blink (33 Hz) to indicate formatting
- Phone takes 40-50 seconds to complete format

---

#### F7: Format Completion Detection
**Location:** `/project/src/main.c:122-124`
**Type:** Protocol/Critical
**Complexity:** Low
**Priority:** Critical
**Trigger:** Receive FBus message type 0x58 from phone

**Description:** Detects when phone sends format completion message.

**Sub-features:**
- F7.1: Check message type for 0x58
- F7.2: Set `all_done` flag
- F7.3: Send final ACK

**Business Rules:**
- Message type 0x58 indicates completion
- `all_done` flag triggers LED solid state
- Final ACK sent automatically

---

#### F8: LED Status Indication
**Location:** `/project/src/main.c:469-495`
**Type:** User Feedback/High
**Complexity:** Low
**Priority:** High
**Trigger:** TIM2 interrupt (every 1ms)

**Sub-features:**
- F8.1: Idle state (500ms period - unused in practice)
- F8.2: Service mode state (1000ms period)
- F8.3: Formatting state (30ms period)
- F8.4: Complete state (solid on)

**LED Pins:**
- PC13: Onboard LED (Blue Pill)
- PB12: External status LED

**Business Rules:**
- Both LEDs synchronized (toggle together)
- Blink rate indicates operation state
- Solid means success
- Both solid on error

---

#### F9: CRC Calculation
**Location:** `/project/src/main.c:230-254`
**Type:** Utility/Critical
**Complexity:** Low
**Priority:** Critical
**Trigger:** Message transmission or reception validation

**Algorithm:**
- Even CRC: XOR of bytes at even indices (0, 2, 4, ...)
- Odd CRC: XOR of bytes at odd indices (1, 3, 5, ...)
- Calculated over header + payload (6 + payload_size bytes)

**Business Rules:**
- Both even and odd CRC must match for message validity
- CRC calculated before transmission
- CRC validated on reception

---

#### F10: Error Handling
**Location:** `/project/src/main.c:378-384`
**Type:** System/Critical
**Complexity:** Low
**Priority:** Critical
**Trigger:** HAL function returns error

**Error Conditions:**
- HAL_RCC_OscConfig failure
- HAL_RCC_ClockConfig failure
- HAL_UART_Init failure
- HAL_TIM_Base_Init failure

**Error Response:**
1. Set both LEDs on (PC13 and PB12 HIGH)
2. Disable interrupts (`__disable_irq()`)
3. Enter infinite loop

**Business Rules:**
- No recovery mechanism
- Requires power cycle to retry
- LEDs indicate error (different from success)

---

## Feature Count

**Total Features:** 10 main features
- System features: 1 (F1)
- Hardware control: 1 (F2)
- Protocol features: 5 (F3, F4, F5, F6, F7)
- User feedback: 1 (F8)
- Utility functions: 1 (F9)
- Error handling: 1 (F10)

**No API Endpoints** - Not applicable (embedded firmware)

**No Background Jobs** - Single-threaded interrupt-driven execution

**No User Interface** - Hardware LEDs only

---

## User Flows (Hardware Operations)

### Flow 1: Successful Repair Sequence

```
[Power On]
    ↓
F1: System Init (Clocks, GPIO, UART, Timers)
    ↓ [Success]
F2: Service Mode Entry
    LED: 1 Hz blink
    PB1: Pulse sequence
    Duration: ~17 seconds
    ↓
F3: FBus Init
    Send: Sync bytes
    Send: Handshake (0x15)
    ↓
F4: Message Reception (Phone → MCU)
    Receive: ACK (0x7F)
    Receive: Handshake response (0x15)
    ↓
F5: Send ACK (MCU → Phone)
    Transmit: ACK with frame counter
    ↓
F6: Format Initiation
    LED: 30ms blink (fast)
    Transmit: Format command (0x58)
    ↓
[Wait 40-50 seconds]
    Phone: Formats internal memory
    ↓
F4: Message Reception
    Receive: Format complete (0x58)
    ↓
F7: Completion Detection
    Set: all_done flag
    ↓
F5: Send Final ACK
    ↓
F8: LED Solid
    PC13: LOW (on)
    PB12: LOW (on)
    ↓
[Done - User can disconnect phone]
```

**Total Duration:** ~60-70 seconds

---

### Flow 2: Error/Failure Scenarios

#### Scenario A: Hardware Init Failure
```
[Power On]
    ↓
F1: System Init
    ↓ [HAL Error]
F10: Error Handler
    LEDs: Both solid
    System: Halted
    ↓
[Requires power cycle]
```

#### Scenario B: Phone Not Responding
```
[Power On]
    ↓
F1-F3: Init & Handshake
    ↓
F4: Waiting for phone response
    ↓ [Timeout - no message received]
[Device stuck waiting]
    LEDs: 1 Hz blink (still in service mode state)
    ↓
[No timeout mechanism - requires power cycle]
```

#### Scenario C: Format Failure
```
[Power On]
    ↓
F1-F6: Init through format command
    LEDs: 30ms fast blink
    ↓
[Phone never sends completion message]
    ↓
[Device stuck waiting]
    LEDs: Continue fast blinking forever
    ↓
[No timeout - requires power cycle]
```

#### Scenario D: Invalid Message CRC
```
F4: Message Reception
    ↓
CRC Validation
    ↓ [CRC Mismatch]
[Message silently dropped]
    Continue waiting
    ↓
[Phone may retry or timeout]
```

---

## CRUD Operations

**Not Applicable** - No database or persistent entities.

**Volatile State Only:**
- Read: Ring buffer, flags, counters
- Write: Flags, buffers, GPIO states
- No Update/Delete operations

---

## Business Rules Summary

### Communication Protocol Rules

1. **Frame Counter Management**
   - Initial value from phone: 0x40-0x47
   - MCU response: phone_counter - 0x40
   - Cycles: 0x47 → 0x40
   - Overflow: Wraps to 0x40

2. **Message Validation**
   - Frame ID must be 0x1E
   - Destination must be 0x10 (for MCU)
   - Payload size must be 1-8 bytes
   - Both CRCs must match

3. **ACK Behavior**
   - Send ACK for all valid messages except ACKs
   - Include original message type in ACK payload
   - Include adjusted frame counter

4. **Timing Requirements**
   - Service mode pulse: microsecond precision
   - Sync to handshake: 60ms delay
   - Format operation: 40-50 second phone processing

### LED Status Rules

| LED Pattern | Meaning | State |
|-------------|---------|-------|
| 1 Hz blink | Service mode entry | F2 executing |
| 30ms blink | Formatting | F6 sent, waiting for completion |
| Solid on | Success | Format complete, F7 done |
| Both solid (error state) | Hardware error | F10 error handler |

### Error Handling Rules

1. **Fatal Errors** (F10 triggered):
   - Clock configuration failure
   - UART initialization failure
   - Timer initialization failure
   - Response: Halt system, light LEDs

2. **Recoverable Errors** (silently ignored):
   - Invalid message payload size
   - CRC mismatch
   - Wrong destination address
   - Response: Drop message, continue waiting

3. **Timeout Errors** (unhandled):
   - Phone doesn't enter service mode
   - Phone doesn't respond to handshake
   - Phone doesn't complete format
   - Response: None (device hangs)

---

## State Machine Documentation

### States

1. **INIT** - System initialization
   - Entry: Power on / reset
   - Actions: Configure hardware
   - Exit: Initialization complete
   - Next: SERVICE_MODE

2. **SERVICE_MODE** - Entering phone service mode
   - Entry: From INIT
   - Actions: GPIO pulse sequence, LED 1 Hz blink
   - Exit: Pulse sequence complete
   - Next: HANDSHAKE

3. **HANDSHAKE** - FBus protocol negotiation
   - Entry: From SERVICE_MODE
   - Actions: Send sync, send handshake, wait for response
   - Exit: Handshake ACK sent
   - Next: WAIT_TX

4. **WAIT_TX** - Waiting for TX complete interrupt
   - Entry: From HANDSHAKE
   - Actions: None (waiting)
   - Exit: TX complete interrupt fires
   - Next: FORMATTING

5. **FORMATTING** - Format command sent, waiting for completion
   - Entry: From WAIT_TX
   - Actions: Send format command, LED 30ms blink
   - Exit: Format complete message received (0x58)
   - Next: COMPLETE

6. **COMPLETE** - Operation successful
   - Entry: From FORMATTING
   - Actions: LED solid, send final ACK
   - Exit: None (terminal state)
   - Next: None

7. **ERROR** - Unrecoverable error
   - Entry: From any state (HAL error)
   - Actions: Disable interrupts, LEDs both on, halt
   - Exit: None (terminal state)
   - Next: None

### State Transitions

```
INIT → SERVICE_MODE → HANDSHAKE → WAIT_TX → FORMATTING → COMPLETE
  ↓         ↓            ↓          ↓           ↓
  ↓→→→→→→→→ERROR←←←←←←←←←←←←←←←←←←←←←←
```

**Trigger Events:**
- Init complete: Hardware initialized successfully
- Service complete: 17-second pulse sequence done
- ACK sent: UART TX complete interrupt
- Format complete: Message type 0x58 received
- HAL error: Any HAL function returns error

---

## Feature Categorization

### By Complexity

**Simple (1-2 functions, straightforward logic):**
- F7: Format completion detection
- F8: LED status indication
- F9: CRC calculation
- F10: Error handling

**Medium (3-5 functions, some logic):**
- F2: Service mode entry
- F3: FBus init
- F5: Message acknowledgment
- F6: Format initiation

**Complex (6+ functions, intricate logic):**
- F1: System initialization (multi-peripheral setup)
- F4: FBus message reception (ring buffer, parsing, validation)

---

### By Priority

**Critical (device cannot function without):**
- F1: System initialization
- F2: Service mode entry
- F3: FBus communication init
- F4: Message reception
- F5: Message acknowledgment
- F6: Format initiation
- F7: Completion detection
- F9: CRC calculation
- F10: Error handling

**High (important for user experience):**
- F8: LED status indication

**Medium:** None

**Low:** None

---

### By User Type

**System/Automatic (no user interaction):**
- All features F1-F10 execute automatically

**Hardware User (physical interaction):**
- Connect device
- Observe LEDs
- Disconnect device when LEDs solid

**No Software Users** - No UI, API, or admin interface

---

## Feature Priority Matrix

| Feature | Complexity | Priority | User Type | Test Priority | Location |
|---------|------------|----------|-----------|---------------|----------|
| F1: System Init | Complex | Critical | System | Critical | main.c:256-376 |
| F2: Service Mode | Medium | Critical | System | Critical | main.c:189-206 |
| F3: FBus Init | Medium | Critical | System | Critical | main.c:208-228 |
| F4: Message RX | Complex | Critical | System | Critical | main.c:59-162 |
| F5: ACK TX | Medium | Critical | System | Critical | main.c:130-143 |
| F6: Format Init | Medium | Critical | System | Critical | main.c:167-187 |
| F7: Complete Detect | Simple | Critical | System | Critical | main.c:122-124 |
| F8: LED Status | Simple | High | Hardware | High | main.c:469-495 |
| F9: CRC Calc | Simple | Critical | System | Critical | main.c:230-254 |
| F10: Error Handler | Simple | Critical | System | Critical | main.c:378-384 |

**All features require testing** - Single-purpose device with no optional features.

---

## Feature Dependencies

```
F1 (Init) → Required by all other features
    ↓
F2 (Service Mode) → Required by F3
    ↓
F3 (FBus Init) → Required by F4
    ↓
F4 (Message RX) ← Uses F9 (CRC)
    ↓
F5 (ACK TX) ← Uses F9 (CRC)
    ↓
F6 (Format Init)
    ↓
F4 (Message RX) again
    ↓
F7 (Complete Detect)

F8 (LED) ← Used throughout all states
F10 (Error) ← Can be triggered from any state
```

---

## Deprecated/Incomplete Features

**None identified.**

**Notes:**
- LED_IDLE state (500ms) defined but never used
- initiate_format flag only used once (could be simplified)
- Frame counter functionality partially documented (reverse-engineered)

---

## Definition of Done - Phase 3

✅ Complete feature inventory created (10 features)
✅ All hardware operations documented
✅ User flow (hardware sequence) documented
✅ State machine transitions mapped
✅ Business rules documented
✅ Feature count recorded (10 total)
✅ Features categorized by complexity and priority
✅ Feature priority matrix created
✅ Feature dependencies mapped
⚠️  No API endpoints (not applicable)
⚠️  No background jobs (not applicable)
⚠️  No traditional CRUD operations (not applicable)

**Next:** Phase 4 - Quality & Security Assessment
