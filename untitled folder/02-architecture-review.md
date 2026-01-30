# Phase 2: Architecture & Design Review

**Project:** WSODFix - Nokia Symbian Phone Repair Tool
**Date:** 2026-01-21
**Status:** Complete

---

## Executive Summary

WSODFix employs a **bare-metal embedded architecture** with a single-file monolithic design. The firmware implements a state-machine pattern driven by hardware interrupts (UART and Timer) to coordinate serial communication with Nokia phones using the proprietary FBus protocol. The architecture is intentionally minimal - no RTOS, no layered abstraction, direct hardware control through STM32 HAL.

**Architecture Pattern:** Monolithic bare-metal with interrupt-driven state machine
**Key Characteristic:** Single-threaded event-driven embedded system

---

## 1. High-Level Architecture

### 1.1 Architecture Pattern

**Pattern:** Monolithic Bare-Metal Embedded System with Event-Driven Architecture

**Why this pattern fits:**
- **Hardware constraints:** 64KB flash, 20KB RAM requires minimal overhead
- **Real-time requirements:** Precise timing for FBus protocol (115200 baud, specific delays)
- **Simple workflow:** Linear state progression (init → service mode → handshake → format → done)
- **No OS needed:** Single task with interrupt-driven I/O
- **Resource efficiency:** No context switching, no scheduler overhead

### 1.2 Major Components

The system consists of 5 core components operating within a single execution context:

| Component | Technology | Purpose | Location |
|-----------|-----------|---------|----------|
| **Hardware Abstraction Layer** | STM32Cube HAL | MCU peripheral drivers | Vendor library |
| **Main Control Logic** | Bare C | State coordination, initialization | main.c:50-57 |
| **FBus Protocol Handler** | Bare C | Serial protocol implementation | main.c:59-228 |
| **Service Mode Controller** | Bare C | Phone boot mode control | main.c:189-206 |
| **Status Indicator** | Bare C | LED visual feedback | main.c:469-495 |

### 1.3 Component Relationships

```
┌─────────────────────────────────────────────────────────────────┐
│                    STM32F103C8 Microcontroller                  │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌────────────────────────────────────────────────────────┐   │
│  │               Main Control Flow (main.c)               │   │
│  │  ┌──────────┐   ┌──────────┐   ┌──────────────────┐   │   │
│  │  │ system_  │──>│ service_ │──>│ comm_init()      │   │   │
│  │  │ init()   │   │ mode_    │   │ - Start FBus     │   │   │
│  │  └──────────┘   │ init()   │   └──────────────────┘   │   │
│  │                 └──────────┘                           │   │
│  │                      │                                 │   │
│  │                      v                                 │   │
│  │           ┌───────────────────────┐                    │   │
│  │           │   while(1) {}         │ ← Infinite loop   │   │
│  │           │   (interrupt-driven)  │                    │   │
│  │           └───────────────────────┘                    │   │
│  └────────────────────────────────────────────────────────┘   │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐  │
│  │           Hardware Interrupt Handlers                   │  │
│  │                                                          │  │
│  │  ┌──────────────────────────┐   ┌───────────────────┐  │  │
│  │  │  USART3_IRQHandler       │   │  TIM2_IRQHandler  │  │  │
│  │  │  (FBus communication)    │   │  (LED blink)      │  │  │
│  │  │         │                │   │         │         │  │  │
│  │  │         v                │   │         v         │  │  │
│  │  │  HAL_UART_RxCpltCallback │   │  HAL_TIM_Period-  │  │  │
│  │  │  - Parse FBus frames     │   │  ElapsedCallback  │  │  │
│  │  │  - Validate CRC          │   │  - Update LED     │  │  │
│  │  │  - State machine logic   │   │  - Status visual  │  │  │
│  │  │         │                │   └───────────────────┘  │  │
│  │  │         v                │                          │  │
│  │  │  HAL_UART_TxCpltCallback │   ┌───────────────────┐  │  │
│  │  │  - Send format command   │   │  TIM4_IRQHandler  │  │  │
│  │  └──────────────────────────┘   │  (System tick)    │  │  │
│  │                                  └───────────────────┘  │  │
│  └─────────────────────────────────────────────────────────┘  │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐  │
│  │              Hardware Peripheral Layer                  │  │
│  │                                                          │  │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌────────┐ │  │
│  │  │ USART3   │  │  GPIO    │  │  TIM2    │  │  TIM4  │ │  │
│  │  │ (FBus)   │  │ (LEDs,   │  │ (LED PWM)│  │ (Tick) │ │  │
│  │  │ 115200   │  │  Vpp)    │  │ 1ms int  │  │ 1ms    │ │  │
│  │  │ 8N1      │  │          │  │          │  │ int    │ │  │
│  │  └────┬─────┘  └────┬─────┘  └──────────┘  └────────┘ │  │
│  └───────┼─────────────┼───────────────────────────────────┘  │
│          │             │                                       │
└──────────┼─────────────┼───────────────────────────────────────┘
           │             │
           │             v
           │      ┌────────────────┐
           │      │  GPIO Outputs  │
           │      ├────────────────┤
           │      │ PC13: LED (MCU)│
           │      │ PB12: LED (Ext)│
           │      │ PB1:  Vpp      │
           │      └────────────────┘
           │
           v
    ┌─────────────────────────────────┐
    │     Nokia Phone (via FBus)      │
    ├─────────────────────────────────┤
    │  PB10 (TX) ───> Phone RX        │
    │  PB11 (RX) <─── Phone TX        │
    │  PB1  (Vpp) ──> Service Mode    │
    └─────────────────────────────────┘
```

**Data Flow:**
1. **Initialization:** MCU → HAL Init → GPIO/UART/Timer Setup
2. **Service Mode:** GPIO PB1 sends timed pulses → Phone enters service mode
3. **Communication:** USART3 interrupt → Parse FBus → Validate → Respond
4. **Status:** TIM2 interrupt → Toggle LEDs based on state

---

## 2. External Dependencies

### 2.1 External APIs and Services

**No external APIs or web services** - This is a standalone embedded device.

### 2.2 Third-Party Services

**None** - No cloud services, payment providers, or external integrations.

### 2.3 Hardware Dependencies

| Hardware | Purpose | Interface | Critical Path |
|----------|---------|-----------|---------------|
| **Nokia Phone** | Target device to repair | FBus serial (115200 baud) | Yes - entire system purpose |
| **USB Power Supply** | Power for MCU and phone | 5V USB → regulated 3.3V | Yes - no power = no operation |
| **ST-Link Debugger** | Firmware upload (dev only) | SWD protocol | No - only for development |

### 2.4 Webhooks and Event Listeners

**None** - No network connectivity, no webhook endpoints.

### 2.5 Scheduled Jobs and Background Workers

**No background workers** - Single execution thread with interrupt-driven I/O.

**Timer-based operations:**
- **TIM2 (1ms interrupt):** LED blinking state machine (main.c:469-495)
- **TIM4 (1ms interrupt):** System tick for HAL_Delay() (main.c:497-544)

Not scheduled jobs in traditional sense - these are hardware timer interrupts for real-time operation.

---

## 3. Authentication & Authorization

### 3.1 User Authentication

**Not applicable** - No user login, no accounts, no authentication layer.

This is embedded firmware with no user-facing authentication. The device operates when powered on.

### 3.2 Credential Storage

**Not applicable** - No credentials stored.

### 3.3 Authorization Checks

**Protocol-level validation only:**

**FBus Address Check** (main.c:114):
```c
if (FBUS_RX_ADDR == fbus_message[1])  // Only process messages for us (0x10)
{
    // Process message
}
```

This is not authorization in security sense - it's protocol filtering to ignore messages not addressed to the device.

### 3.4 Password Handling

**Not applicable** - No passwords.

### 3.5 Multi-Factor Authentication

**Not applicable** - No MFA.

### 3.6 API Key/Token Management

**Not applicable** - No API keys or tokens.

**Security Model:** Physical access control. Security assumes:
- User has physical access to hardware
- User intentionally connects phone to device
- No network attack surface (air-gapped embedded system)

---

## 4. Code Organization

### 4.1 Module Structure

**Architecture:** Single-file monolith (main.c - 580 lines)

**Module breakdown within main.c:**

| Section | Lines | Purpose | Complexity |
|---------|-------|---------|------------|
| **Includes & Defines** | 1-18 | Dependencies, constants | Low |
| **Type Definitions** | 20-27 | LED state enum | Low |
| **Global State** | 29-42 | Hardware handles, buffers, flags | Medium |
| **Function Prototypes** | 44-48 | Forward declarations | Low |
| **Main Entry** | 50-57 | Execution entry point | Low |
| **UART Callbacks** | 59-187 | FBus protocol handler | **High** |
| **Service Mode** | 189-206 | GPIO pulse sequencing | Medium |
| **Communication Init** | 208-228 | FBus handshake setup | Medium |
| **CRC Calculator** | 230-254 | Protocol checksum | Low |
| **System Init** | 256-376 | HAL/clock/peripheral config | Medium |
| **Error Handler** | 378-384 | Failure trap | Low |
| **HAL MSP Callbacks** | 386-467 | Peripheral low-level init | Low |
| **Timer Callbacks** | 469-556 | LED control, system tick | Medium |
| **IRQ Handlers** | 558-580 | Hardware interrupt entry | Low |

**No separation into modules** - all functionality in single file.

### 4.2 Layers

**No formal layering** - Direct hardware access throughout.

**Implicit layers (by function):**

```
┌────────────────────────────────────────┐
│     Application Logic Layer            │  ← State machine, protocol logic
│  - FBus state machine                  │     (main.c:59-228)
│  - Service mode sequencing             │
│  - LED status management               │
├────────────────────────────────────────┤
│     Hardware Abstraction Layer (HAL)   │  ← ST vendor library
│  - HAL_UART_*(), HAL_GPIO_*()          │     (stm32f1xx_hal.h)
│  - HAL_TIM_*(), HAL_Delay()            │
├────────────────────────────────────────┤
│     Hardware Register Layer            │  ← Direct register access
│  - USART3, GPIOB, GPIOC, TIM2, TIM4    │     (abstracted by HAL)
└────────────────────────────────────────┘
```

**No business logic layer** - firmware IS the business logic.

### 4.3 Separation of Concerns

**Minimal separation:**

✅ **Good separation:**
- CRC calculation isolated to `calculate_crc()` (main.c:230-254)
- Service mode initialization separated into `service_mode_init()` (main.c:189-206)
- Hardware initialization in `system_init()` (main.c:256-376)

❌ **Poor separation:**
- FBus protocol parsing mixed with state management (main.c:59-162)
- LED control logic embedded in timer callback (main.c:469-495)
- Global state variables (main.c:29-42) accessed throughout
- No abstraction for FBus message construction

**Justification:** For 580 lines of embedded code with single purpose, over-abstraction would add complexity without benefit.

### 4.4 Circular Dependencies

**None detected** - Single file prevents module-level circular dependencies.

**Function call graph is acyclic:**
```
main()
├─> system_init()
│   ├─> HAL_Init()
│   ├─> HAL_RCC_OscConfig()
│   ├─> HAL_GPIO_Init()
│   ├─> HAL_UART_Init()
│   └─> HAL_TIM_Base_Init()
├─> service_mode_init()
│   ├─> HAL_Delay()
│   └─> HAL_GPIO_WritePin()
└─> comm_init()
    ├─> HAL_UART_Transmit()
    ├─> calculate_crc()  (not used here, bug?)
    └─> HAL_UART_Receive_IT()

[Interrupt context]
HAL_UART_RxCpltCallback()
├─> calculate_crc()
└─> HAL_UART_Transmit_IT()

HAL_UART_TxCpltCallback()
└─> HAL_UART_Transmit_IT()
```

No circular calls, no recursion.

### 4.5 Import/Export Patterns

**C language linkage - no module system.**

**Includes:**
- `<stdbool.h>`, `<stdint.h>`, `<string.h>` - Standard C
- `"stm32f1xx_hal.h"` - Hardware abstraction
- `"stm32f1xx_hal_tim.h"` - Timer peripherals

**Exports:** None (no header file, all functions static except callbacks)

**External symbols (exported implicitly):**
- `main()` - Entry point (called by startup code)
- `USART3_IRQHandler()` - Interrupt vector (main.c:576-579)
- `TIM2_IRQHandler()` - Interrupt vector (main.c:566-569)
- `TIM4_IRQHandler()` - Interrupt vector (main.c:571-574)
- HAL callbacks - `HAL_UART_RxCpltCallback()`, etc.

---

## 5. Design Patterns

### 5.1 Singleton Pattern

**Yes - Implicit hardware singletons**

**Global hardware handles (main.c:29-31):**
```c
UART_HandleTypeDef huart3;   // Single UART instance
TIM_HandleTypeDef  htim2;    // Single Timer 2 instance
TIM_HandleTypeDef  htim4;    // Single Timer 4 instance
```

These are hardware singletons enforced by the microcontroller architecture (only one USART3 peripheral exists).

**Pattern justification:** Hardware peripherals are naturally singleton - you can't have multiple instances of the same physical UART.

### 5.2 Factory Pattern

**No** - No object creation abstraction needed. All structures initialized directly.

### 5.3 Observer/Event Pattern

**Yes - Hardware interrupt-driven event system**

**Observers:**
- `HAL_UART_RxCpltCallback()` - Observes UART receive completion (main.c:59)
- `HAL_UART_TxCpltCallback()` - Observes UART transmit completion (main.c:164)
- `HAL_TIM_PeriodElapsedCallback()` - Observes timer overflow (main.c:469)

**Event dispatch mechanism:**
- Hardware interrupt → `USART3_IRQHandler()` → `HAL_UART_IRQHandler()` → Callback
- Hardware interrupt → `TIM2_IRQHandler()` → `HAL_TIM_IRQHandler()` → Callback

**Pattern:** Observer pattern implemented via hardware interrupts and HAL callback system.

### 5.4 Repository Pattern

**No** - No data persistence layer. No database or file system.

Only in-memory state (ring buffer, flags, counters).

### 5.5 Dependency Injection

**No** - All dependencies hardcoded.

```c
huart3.Instance = USART3;  // Hardcoded to USART3 peripheral
```

**Justification:** Embedded firmware is tightly coupled to specific hardware. No need for abstraction.

### 5.6 Other Patterns

#### State Machine Pattern ✅

**Implemented via flags and message type switching:**

**States (implicit):**
1. **IDLE** - Waiting for FBus messages (LED blinks 500ms)
2. **ENTERING_SERVICE_MODE** - GPIO pulse sequence (LED blinks 1000ms)
3. **HANDSHAKING** - FBus negotiation (LED blinks 500ms)
4. **FORMATTING** - User area format in progress (LED blinks 30ms)
5. **DONE** - Format complete (LED solid on)

**State transitions (main.c:117-143):**
```c
switch (fbus_message[3])  // Message type determines state transition
{
    case 0x7F:  // Acknowledge - no ACK needed
        send_ack = false;
        break;
    case 0x58:  // Format complete
        all_done = true;  // → DONE state
        break;
    case 0x15:  // Handshake
        initiate_format = true;  // → FORMATTING state (next TX callback)
        break;
}
```

**State storage:** Global flags (`all_done`, `initiate_format`, `status_led`)

#### Ring Buffer Pattern ✅

**Circular buffer for UART reception (main.c:65-66):**
```c
static uint8_t ring_buffer[BUF_SIZE] = { 0 };  // 32-byte circular buffer
static uint8_t ring_buffer_index = 0;
```

**Purpose:** Buffer incoming FBus bytes to detect message headers (0x1E) regardless of when interrupt fires.

**Implementation (main.c:68-160):**
- Write byte at current index
- Search entire buffer for FBus header (0x1E)
- Extract 16-byte message
- Increment index with wraparound

**Pattern:** Classic circular buffer for streaming data.

---

## 6. Code Quality Assessment

### 6.1 Naming Conventions

**Consistency: Mixed**

**Conventions observed:**

| Element | Convention | Examples | Consistency |
|---------|------------|----------|-------------|
| Functions | snake_case | `system_init()`, `comm_init()` | ✅ Consistent |
| HAL Callbacks | HAL_Prefix_PascalCase_Suffix | `HAL_UART_RxCpltCallback()` | ✅ Consistent (vendor) |
| Global variables | snake_case | `all_done`, `frame_counter` | ✅ Consistent |
| Type definitions | snake_case + _t | `led_t` | ✅ Consistent |
| Constants | UPPER_SNAKE_CASE | `BUF_SIZE`, `FBUS_TX_ADDR` | ✅ Consistent |
| Hardware handles | h prefix + PascalCase | `huart3`, `htim2` | ✅ Consistent (HAL convention) |
| Struct members | snake_case | `GPIO_InitStruct.Pin` | ✅ Consistent (HAL convention) |

**Verdict:** Good naming consistency. Follows embedded C conventions.

**Concerns:**
- Generic names like `error_handler()` without context
- `rx_byte` global could be clearer as `fbus_rx_byte`

### 6.2 Code Duplication

**Moderate duplication detected:**

❌ **GPIO initialization repeated** (main.c:307-326):
```c
// PC13 init
GPIO_InitStruct.Pin   = GPIO_PIN_13;
GPIO_InitStruct.Mode  = GPIO_MODE_OUTPUT_PP;
GPIO_InitStruct.Pull  = GPIO_NOPULL;
GPIO_InitStruct.Speed = GPIO_SPEED_FREQ_LOW;
HAL_GPIO_Init(GPIOC, &GPIO_InitStruct);

// PB12 init (DUPLICATE STRUCTURE)
GPIO_InitStruct.Pin   = GPIO_PIN_12;
GPIO_InitStruct.Mode  = GPIO_MODE_OUTPUT_PP;
GPIO_InitStruct.Pull  = GPIO_NOPULL;
GPIO_InitStruct.Speed = GPIO_SPEED_FREQ_LOW;
HAL_GPIO_Init(GPIOB, &GPIO_InitStruct);
```

**Impact:** Minor - acceptable for embedded init code. Extracting to function adds call overhead.

❌ **LED control duplicated** (main.c:380-381, 475-476):
```c
// Error handler
HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, GPIO_PIN_SET);
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_SET);

// All done state
HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, GPIO_PIN_RESET);
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_RESET);
```

**Suggestion:** Extract to `set_both_leds(state)` helper.

✅ **No duplication in protocol logic** - FBus handling not repeated.

### 6.3 Utilities and Helpers Organization

**No separate utilities file** - helpers inline in main.c:

| Helper | Lines | Purpose | Complexity |
|--------|-------|---------|------------|
| `calculate_crc()` | 230-254 | FBus checksum | Low - simple XOR |
| `service_mode_init()` | 189-206 | GPIO pulse timing | Low - timed delays |
| `comm_init()` | 208-228 | FBus handshake | Low - send sequence |
| `error_handler()` | 378-384 | Trap on failure | Low - infinite loop |

**Verdict:** Appropriate for scope. No need for separate utilities file.

### 6.4 Business Logic vs Infrastructure

**No separation - all business logic IS infrastructure control.**

**This is correct for embedded firmware:**
- Business logic = "Format Nokia phone memory"
- Infrastructure = "Send FBus messages via UART"
- These cannot be separated in embedded context

**Clear business logic sections:**
- **Service mode entry** (main.c:189-206) - Business requirement: precise GPIO timing to boot phone
- **FBus state machine** (main.c:117-143) - Business requirement: protocol compliance
- **LED status feedback** (main.c:469-495) - Business requirement: user feedback

---

## 7. Database Architecture

### 7.1 Database Type

**None** - No database.

Embedded firmware with volatile state only:
- **RAM variables:** Current state, buffers, counters
- **Flash memory:** Firmware code (read-only at runtime)

### 7.2 SQL vs NoSQL

**Not applicable**

### 7.3 Number of Databases

**Zero**

### 7.4 Read Replicas

**Not applicable**

### 7.5 Database Sharding

**Not applicable**

---

## 8. Data Models

### 8.1 Main Entities

**No persistent entities** - Only runtime state structures.

**Runtime data structures:**

| Entity | Type | Size | Lifetime | Location |
|--------|------|------|----------|----------|
| **FBus Message** | `uint8_t[16]` | 16 bytes | Per-message | Stack (main.c:61) |
| **Ring Buffer** | `uint8_t[32]` | 32 bytes | Program lifetime | Static (main.c:65) |
| **TX Buffer** | `uint8_t[16]` | 16 bytes | Program lifetime | Global (main.c:38-42) |
| **UART Handle** | `UART_HandleTypeDef` | ~40 bytes | Program lifetime | Global (main.c:29) |
| **Timer Handles** | `TIM_HandleTypeDef[2]` | ~80 bytes | Program lifetime | Global (main.c:30-31) |

**Total RAM usage:** ~200 bytes for application state (rest is HAL stack).

### 8.2 Entity Relationships

**No relationships** - Independent data structures.

### 8.3 Foreign Keys and Constraints

**Not applicable** - No database.

### 8.4 Database Migrations

**Not applicable** - No database schema.

**Firmware updates:** Entire flash memory replaced (no migration).

### 8.5 Data Validation Rules

**Protocol-level validation only:**

**FBus Message Validation (main.c:98-111):**
```c
payload_size = fbus_message[5];

if (0 == payload_size || payload_size > 8)  // Validate size bounds
{
    /* Invalid payload size - reject */
}
else
{
    calculate_crc(fbus_message, &even_crc, &odd_crc, false);

    if ((fbus_message[6 + payload_size] == even_crc) &&  // Validate CRC
        (fbus_message[7 + payload_size] == odd_crc))
    {
        /* Valid message */
    }
}
```

**Validation rules:**
1. Payload size: 1-8 bytes (main.c:101)
2. CRC checksum: even/odd XOR must match (main.c:109-110)
3. Address filtering: Only process messages for 0x10 (main.c:114)

**No input sanitization** - binary protocol with fixed structure.

---

## 9. Data Access Patterns

### 9.1 Data Access Method

**Direct memory access** - No ORM, no query builder.

**Access patterns:**
- **UART data:** Interrupt-driven DMA to ring buffer (main.c:161)
- **State flags:** Direct global variable access (main.c:33-36)
- **Hardware registers:** Via HAL abstraction (e.g., `HAL_GPIO_WritePin()`)

### 9.2 Query Optimization

**Not applicable** - No queries. All data in RAM.

### 9.3 N+1 Query Problem

**Not applicable** - No database queries.

### 9.4 Connection Pooling

**Single UART connection** - No pooling needed.

UART initialized once, used throughout program lifetime (main.c:329-341).

### 9.5 Transaction Handling

**No transactions** - Single-threaded execution with atomic flag updates.

**Critical sections protected by interrupt disable:**
```c
__disable_irq();   // Disable interrupts for atomic operation
// Critical section
__enable_irq();    // Re-enable interrupts
```

Used in `error_handler()` (main.c:382) to prevent interrupt during error state.

---

## 10. Caching & Performance

### 10.1 Caching Implementation

**Hardware caching only:**
- **Ring buffer** (main.c:65) - Caches last 32 received UART bytes
- **TX buffer** (main.c:38-42) - Pre-constructed message template

**No application-level cache** (Redis, Memcached, etc.).

### 10.2 What is Cached

**Ring buffer:** Last 32 bytes from UART to detect FBus frame headers.

**Purpose:** Handle interrupt timing variations - FBus header (0x1E) can arrive at any position in 32-byte window.

### 10.3 Cache Invalidation

**Ring buffer invalidation (main.c:151):**
```c
ring_buffer[fbus_header_index] = 0x00;  // Mark processed message as invalid
```

**Strategy:** Overwrite processed header with 0x00 to prevent reprocessing.

**Concern:** ⚠️ This may not prevent reprocessing if 0x00 at wrong position - edge case exists.

### 10.4 Performance Optimizations

**Compiler optimizations:**
- `-O2` flag (platformio.ini:13) - Optimize for speed
- `-ffunction-sections -fdata-sections` (platformio.ini:15-16) - Enable dead code elimination

**Code optimizations:**
1. **Static buffers** - No dynamic allocation, zero heap usage
2. **Interrupt-driven I/O** - CPU sleeps in `while(1)` loop, wakes on interrupt
3. **Direct register access via HAL** - Minimal overhead
4. **Fixed-size messages** - No variable-length parsing

**Timing-critical sections:**
- Service mode GPIO pulses: 987ms / 849ms / 592ms (main.c:197-202)
- FBus synchronization: 60ms delay (main.c:214)

**Performance characteristics:**
- **Latency:** ~µs response to UART interrupt
- **Throughput:** 115200 baud = 11,520 bytes/sec max
- **CPU usage:** ~1% (mostly idle in while loop)

---

## 11. Internal Communication

### 11.1 Frontend-Backend Communication

**Not applicable** - No frontend/backend separation.

Single embedded firmware executing on microcontroller.

### 11.2 API Format

**Hardware API only:**

**FBus Serial Protocol (115200 baud, 8N1):**
- **Type:** Proprietary binary serial protocol
- **Transport:** UART (USART3 on STM32)
- **Message format:** Fixed-size frames (16 bytes max)

**Not REST/GraphQL/gRPC** - This is hardware-level serial communication.

### 11.3 Key API Endpoints

**No API endpoints** in software sense.

**FBus Message Types (protocol "endpoints"):**

| Message Type | Direction | Purpose | Handler Location |
|--------------|-----------|---------|------------------|
| `0x15` | RX/TX | Handshake/Auth | main.c:119, 139 |
| `0x7F` | RX/TX | Acknowledge | main.c:119, 132-137 |
| `0x58` | RX/TX | Format User Area | main.c:122, 169 |
| Sync bytes | TX | Protocol sync | main.c:210 (0x55 x6) |

### 11.4 Request/Response Formats

**FBus Message Structure (see README.md:115-141):**

```
[Header: 6 bytes] [Payload: 0-8 bytes] [CRC: 2 bytes]

Header:
  Byte 0: 0x1E (Frame ID)
  Byte 1: Destination address (0x00=Phone, 0x10=Device)
  Byte 2: Source address
  Byte 3: Message type (0x15, 0x7F, 0x58)
  Byte 4-5: Payload size (MSB, LSB)

Payload:
  Variable data (0-8 bytes)

CRC:
  Byte N: Even checksum (XOR of even-indexed bytes)
  Byte N+1: Odd checksum (XOR of odd-indexed bytes)
```

**Example - Handshake Request (main.c:216-225):**
```c
[1E 00 10 15 00 08] [00 06 00 02 00 00 01 60] [0F 79]
 └─ Header ─────┘   └─ Payload (8 bytes) ───┘ └ CRC ┘
```

**Example - ACK Response (main.c:132-137):**
```c
[1E 00 10 7F 00 02] [15 00] [XX XX]
 └─ Header ─────┘   └ Ack ┘ └ CRC ┘
```

### 11.5 Error Handling in API Calls

**UART error handling (main.c:210-225):**
```c
if (HAL_OK != HAL_UART_Transmit(&huart3, tx_buffer, 6, 100))
{
    error_handler();  // Trap on error
}
```

**Strategy:** Fail-fast with infinite loop and LED indication.

**No retry logic** - embedded systems typically reset on error.

**Protocol-level error handling:**
- Invalid CRC → Silent discard (main.c:101-153)
- Wrong address → Ignore (main.c:114)
- Invalid payload size → Ignore (main.c:101)

**No error responses sent** - invalid messages silently dropped.

---

## 12. Event-Driven Architecture

### 12.1 Message Queues

**No message queue middleware** (RabbitMQ, Kafka, SQS).

**Hardware queue:** UART hardware FIFO (typically 1-4 bytes deep in STM32).

**Software ring buffer** acts as circular queue for FBus parsing (main.c:65).

### 12.2 Published/Consumed Events

**Not applicable** - No event bus in software architecture sense.

**Hardware events:**
- UART RX interrupt → `HAL_UART_RxCpltCallback()`
- UART TX interrupt → `HAL_UART_TxCpltCallback()`
- Timer overflow → `HAL_TIM_PeriodElapsedCallback()`

### 12.3 Event Flow

**Interrupt-driven event flow:**

```
[Hardware Event] → [IRQ Handler] → [HAL Handler] → [Callback] → [State Change]

Example 1: FBus Message Received
  UART RX complete → USART3_IRQHandler() → HAL_UART_IRQHandler()
    → HAL_UART_RxCpltCallback() → Parse message → Set initiate_format flag

Example 2: Timer Tick
  TIM2 overflow → TIM2_IRQHandler() → HAL_TIM_IRQHandler()
    → HAL_TIM_PeriodElapsedCallback() → Toggle LED GPIO
```

### 12.4 Async Operation Error Handling

**No async operations** in traditional sense - all operations synchronous or interrupt-driven.

**Interrupt safety:**
- No shared data race conditions (single-threaded)
- Critical sections protected by interrupt disable (`__disable_irq()`)

**Error handling:**
- HAL errors → `error_handler()` → Infinite loop + LED indication
- Protocol errors → Silent discard

---

## 13. Architecture Diagram

### 13.1 High-Level System Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         WSODFix Architecture                        │
│                    Bare-Metal Embedded System                       │
└─────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│                      Execution Flow (Sequential)                    │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  1. POWER ON                                                        │
│     │                                                               │
│     ├──> Reset Vector (startup_stm32f103xb.s)                      │
│     │                                                               │
│     └──> main() ────────────────────────────────────────────┐      │
│                                                              │      │
│  2. SYSTEM INITIALIZATION                                    │      │
│     │                                                        │      │
│     ├──> system_init() [main.c:256-376]                     │      │
│     │    ├─> Configure PLL: 8MHz HSE → 72MHz CPU           │      │
│     │    ├─> Enable GPIO clocks (GPIOB, GPIOC)             │      │
│     │    ├─> Configure PC13, PB12 (LEDs) as outputs        │      │
│     │    ├─> Configure PB1 (Vpp) as output                 │      │
│     │    ├─> Initialize USART3: 115200 8N1                 │      │
│     │    │   └─> PB10 (TX), PB11 (RX)                      │      │
│     │    ├─> Initialize TIM2: 1ms interrupt (LED blink)    │      │
│     │    └─> Initialize TIM4: 1ms interrupt (system tick)  │      │
│     │                                                        │      │
│  3. SERVICE MODE ACTIVATION                                  │      │
│     │                                                        │      │
│     ├──> service_mode_init() [main.c:189-206]              │      │
│     │    ├─> Wait 10,000ms                                  │      │
│     │    ├─> PB1 HIGH for 987ms ──┐                         │      │
│     │    ├─> PB1 LOW for 849ms    │ Proprietary timing     │      │
│     │    ├─> PB1 HIGH for 592ms   │ to trigger Nokia      │      │
│     │    ├─> PB1 LOW               │ service mode boot     │      │
│     │    └─> Wait 5,000ms         ┘                         │      │
│     │                                                        │      │
│  4. FBUS COMMUNICATION SETUP                                 │      │
│     │                                                        │      │
│     ├──> comm_init() [main.c:208-228]                       │      │
│     │    ├─> Send sync bytes: 0x55 × 6                      │      │
│     │    ├─> Wait 60ms                                      │      │
│     │    ├─> Send handshake (0x15): [1E 00 10 15 ...]      │      │
│     │    └─> Start UART RX interrupt mode                   │      │
│     │                                                        │      │
│  5. INTERRUPT-DRIVEN MAIN LOOP                               │      │
│     │                                                        │      │
│     └──> while(1) {} [main.c:56]  ← CPU IDLE, WAIT FOR IRQ ─┘      │
│          │                                                          │
│          │ [All further processing in interrupt context]           │
│          │                                                          │
│          ├─> UART RX IRQ: Process FBus messages                    │
│          │   └─> Send ACKs, handle format command                  │
│          │                                                          │
│          ├─> UART TX IRQ: Send format command                      │
│          │   └─> Initiate user area format (0x58 message)          │
│          │                                                          │
│          ├─> TIM2 IRQ: Update LED status                           │
│          │   └─> Blink at rate based on current state              │
│          │                                                          │
│          └─> TIM4 IRQ: Increment system tick                       │
│              └─> Used by HAL_Delay()                               │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│                    Interrupt-Driven State Machine                   │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  STATE 1: IDLE                                                      │
│  ┌────────────────────────────────────┐                            │
│  │ LED: Blink 500ms                   │                            │
│  │ Waiting for handshake response     │                            │
│  └────────────────────────────────────┘                            │
│           │                                                         │
│           │ [UART RX IRQ: Message type 0x15 received]              │
│           v                                                         │
│  STATE 2: HANDSHAKING                                               │
│  ┌────────────────────────────────────┐                            │
│  │ Send ACK: [1E 00 10 7F ...]        │                            │
│  │ Set initiate_format = true         │                            │
│  └────────────────────────────────────┘                            │
│           │                                                         │
│           │ [UART TX IRQ: ACK sent]                                │
│           v                                                         │
│  STATE 3: FORMATTING                                                │
│  ┌────────────────────────────────────┐                            │
│  │ LED: Blink 30ms (fast)             │                            │
│  │ Send format cmd: [1E 00 10 58 ...] │                            │
│  │ Phone formats user area (~40-50s)  │                            │
│  └────────────────────────────────────┘                            │
│           │                                                         │
│           │ [UART RX IRQ: Message type 0x58 received]              │
│           v                                                         │
│  STATE 4: DONE                                                      │
│  ┌────────────────────────────────────┐                            │
│  │ LED: Solid ON (no blink)           │                            │
│  │ Set all_done = true                │                            │
│  │ Format complete - phone repaired   │                            │
│  └────────────────────────────────────┘                            │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

### 13.2 Component Interaction Diagram

```
┌──────────────────────────────────────────────────────────────────────┐
│                      Component Interactions                          │
│                 (Data Flow & Control Flow)                           │
└──────────────────────────────────────────────────────────────────────┘

External Device         STM32F103C8 Firmware              Hardware
────────────────        ─────────────────────            ──────────

┌──────────────┐        ┌─────────────────────┐         ┌──────────┐
│ Nokia Phone  │        │  Main Control       │         │ USB      │
│  (N-Gage)    │        │   main()            │         │ Power    │
└──────┬───────┘        └──────┬──────────────┘         └────┬─────┘
       │                       │                              │
       │                       │ 1. Initialize                │
       │                       ├─────────────────────────────>│
       │                       │    HAL_Init()                │
       │                       │    Clock config (72MHz)      │
       │                       │                              │
       │                       │ 2. Setup GPIO                │
       │                       v                              │
       │                ┌──────────────────┐                  │
       │                │ GPIO Controller  │                  │
       │                │  - PC13: LED1    │<─────────────────┘
       │                │  - PB12: LED2    │    (Power enables)
       │                │  - PB1:  Vpp     │
       │                └────┬─────────────┘
       │                     │
       │ 3. Service Mode     │
       │ <───────────────────┤ GPIO pulse sequence:
       │   Vpp signal        │   HIGH (987ms)
       │   triggers boot     │   LOW (849ms)
       │   into service      │   HIGH (592ms)
       │   mode              │
       │                     │
       │                     v
       │                ┌──────────────────┐
       │                │ USART3 (FBus)    │
       │                │  TX: PB10        │
       │                │  RX: PB11        │
       │                │  115200 baud 8N1 │
       │                └────┬─────────────┘
       │                     │
       │ 4. Sync             │
       │ <───────────────────┤ Send: 0x55 × 6
       │                     │ Wait: 60ms
       │                     │
       │ 5. Handshake        │
       │ <───────────────────┤ Send: [1E 00 10 15 ...]
│                     │       (Handshake request)
│ 6. ACK              │
│ ────────────────────>│ Receive via interrupt:
│ [1E 10 00 7F ...]   │
│                     │
│                     v
│              ┌──────────────────────┐
│              │ HAL_UART_RxCplt-     │
│              │ Callback()           │
│              │  [main.c:59-162]     │
│              └────┬─────────────────┘
│                   │
│                   │ • Store in ring buffer
│                   │ • Search for 0x1E header
│                   │ • Extract 16-byte message
│                   │ • Validate CRC
│                   │ • Check address (0x10)
│                   │ • Parse message type
│                   │
│                   v
│              ┌──────────────────────┐
│              │ State Machine        │
│              │  switch(msg_type)    │
│              └────┬─────────────────┘
│                   │
│ 7. Send ACK       │
│ <─────────────────┤ [1E 00 10 7F ...]
│                   │ Frame counter adjusted
│                   │ Set: initiate_format=true
│                   │
│                   v
│              ┌──────────────────────┐
│              │ HAL_UART_TxCplt-     │
│              │ Callback()           │
│              │  [main.c:164-187]    │
│              └────┬─────────────────┘
│                   │
│ 8. Format cmd     │
│ <─────────────────┤ [1E 00 10 58 ...]
│                   │ (Format user area)
│                   │ LED: fast blink (30ms)
│                   │
│ [Phone formats    │
│  internal memory  │
│  ~40-50 seconds]  │
│                   │
│ 9. Format done    │
│ ────────────────> │ [1E 10 00 58 ...]
│                   │
│                   v
│              ┌──────────────────────┐
│              │ Set: all_done=true   │
│              │ LED: solid ON        │
│              └──────────────────────┘
│
│                   │
│              Parallel: Timer Interrupt
│                   │
│                   v
│              ┌──────────────────────┐
│              │ TIM2_IRQHandler      │
│              │  (1ms interrupt)     │
│              └────┬─────────────────┘
│                   │
│                   v
│              ┌──────────────────────┐
│              │ HAL_TIM_Period-      │    ┌─────────┐
│              │ ElapsedCallback()    ├───>│ LED1    │
│              │  [main.c:469-495]    │    │ PC13    │
│              │                      │    └─────────┘
│              │ • Toggle LEDs based  │    ┌─────────┐
│              │   on status_led enum ├───>│ LED2    │
│              │ • Rate: 500ms, 1000ms│    │ PB12    │
│              │   30ms, or solid     │    └─────────┘
│              └──────────────────────┘
│
└───────────────────────────────────────────────────────┘
```

### 13.3 Memory Map

```
STM32F103C8 Memory Layout
─────────────────────────

Flash Memory (64KB)                  SRAM (20KB)
0x0800 0000 ┌──────────────┐        0x2000 0000 ┌──────────────┐
            │ Vector Table │                    │ Stack (8KB)  │
            │ - Reset      │                    │ (grows down) │
            │ - NMI        │                    ├──────────────┤
            │ - HardFault  │                    │              │
            │ - USART3_IRQ │                    │ Heap         │
            │ - TIM2_IRQ   │                    │ (unused)     │
            │ - TIM4_IRQ   │                    │              │
            ├──────────────┤                    ├──────────────┤
            │              │                    │ .bss         │
            │ Program Code │                    │ - ring_buffer│
            │ - main()     │                    │   [32 bytes] │
            │ - callbacks  │                    │ - huart3     │
            │ - HAL        │                    │ - htim2/4    │
            ├──────────────┤                    ├──────────────┤
            │ Const Data   │                    │ .data        │
            │ - tx_buffer  │                    │ - all_done   │
            │   initial    │                    │ - initiate_  │
            │   values     │                    │   format     │
            │              │                    │ - status_led │
            ├──────────────┤        0x2000 4FFF └──────────────┘
0x0800 FFFF └──────────────┘

Peripheral Registers
0x4000 0000 ┌──────────────┐
            │ APB1         │
            │ - USART3     │
            │ - TIM2       │
            │ - TIM4       │
            ├──────────────┤
            │ APB2         │
            │ - GPIOB      │
            │ - GPIOC      │
            │ - AFIO       │
0x5FFF FFFF └──────────────┘
```

---

## 14. Component Documentation

### 14.1 Component List with Details

| Component Name | Purpose | Technology | Dependencies | Key Files |
|----------------|---------|------------|--------------|-----------|
| **Main Controller** | Execution orchestration, initialization sequencing | Bare C | STM32 HAL | main.c:50-57 |
| **FBus Protocol Handler** | Parse/validate/respond to Nokia FBus messages | Bare C | UART HAL | main.c:59-228 |
| **Service Mode Controller** | Trigger phone boot into service mode via GPIO timing | Bare C | GPIO HAL, Timer HAL | main.c:189-206 |
| **CRC Calculator** | Compute even/odd XOR checksums for FBus protocol | Bare C | None | main.c:230-254 |
| **Status LED Manager** | Visual feedback via LED blink patterns | Bare C | Timer HAL, GPIO HAL | main.c:469-495 |
| **UART Driver** | Hardware serial communication at 115200 baud | STM32 HAL | USART3 peripheral | main.c:329-341, 396-442 |
| **Timer Drivers** | Periodic interrupts for LED and system tick | STM32 HAL | TIM2, TIM4 peripherals | main.c:343-376, 497-556 |
| **GPIO Driver** | Digital I/O control (LEDs, Vpp) | STM32 HAL | GPIOB, GPIOC peripherals | main.c:297-327 |
| **Clock Manager** | System clock configuration (72MHz) | STM32 HAL | RCC peripheral | main.c:258-295 |
| **Error Handler** | Trap execution on fatal errors | Bare C | GPIO HAL | main.c:378-384 |
| **Interrupt Controller** | Route hardware interrupts to handlers | ARM NVIC | Cortex-M3 NVIC | main.c:558-580 |

### 14.2 Component Dependencies

```
Component Dependency Graph:
───────────────────────────

Main Controller
├─> System Init (Clock Manager)
│   └─> STM32 HAL RCC
├─> Service Mode Controller
│   ├─> GPIO Driver
│   └─> Timer HAL (for delays)
└─> FBus Protocol Handler
    ├─> UART Driver
    ├─> CRC Calculator
    └─> Status LED Manager
        ├─> Timer Drivers
        └─> GPIO Driver

All components ──> STM32 HAL (lowest level dependency)
```

**Dependency direction:** Top-down, no circular dependencies.

### 14.3 Which Components Use This Component

**Reverse dependency map:**

| Component | Used By |
|-----------|---------|
| **STM32 HAL** | ALL components (foundation layer) |
| **GPIO Driver** | Service Mode Controller, Status LED Manager, Error Handler |
| **UART Driver** | FBus Protocol Handler |
| **Timer Drivers** | Status LED Manager, Service Mode Controller (HAL_Delay) |
| **CRC Calculator** | FBus Protocol Handler |
| **FBus Protocol Handler** | Main Controller (indirectly via interrupts) |
| **Service Mode Controller** | Main Controller |
| **Status LED Manager** | Timer interrupt callback |
| **Error Handler** | System Init, UART Driver, Timer Drivers |

---

## 15. Data Flow for Critical Operations

### 15.1 Critical Operation: Format Nokia Phone User Area

**End-to-end data flow:**

```
┌─────────────────────────────────────────────────────────────────────┐
│ OPERATION: Format Nokia Phone User Area                            │
│ Duration: ~60 seconds total (10s boot + 40-50s format)              │
└─────────────────────────────────────────────────────────────────────┘

STEP 1: Power On
────────────────
User Action:
  └─> Connect USB cable to WSODFix device

Hardware:
  └─> 5V USB power → STM32 3.3V regulator → MCU powers on

Firmware:
  └─> Reset vector → startup code → main() [main.c:50]


STEP 2: System Initialization [main.c:52]
──────────────────────────────
Frontend: None (embedded device)

Backend: system_init() [main.c:256-376]
  ├─> HAL_Init()
  │   └─> Configure SysTick, NVIC, Flash prefetch
  │
  ├─> HAL_RCC_OscConfig()
  │   └─> 8MHz HSE crystal → PLL × 9 → 72MHz system clock
  │
  ├─> Clock distribution:
  │   ├─> HCLK: 72MHz (CPU, AHB)
  │   ├─> PCLK1: 36MHz (APB1 peripherals - USART3, TIM2/4)
  │   └─> PCLK2: 72MHz (APB2 peripherals - GPIOB/C)
  │
  ├─> GPIO configuration:
  │   ├─> PC13: Output (LED1) → Initial: HIGH (OFF)
  │   ├─> PB12: Output (LED2) → Initial: HIGH (OFF)
  │   └─> PB1:  Output (Vpp)  → Initial: LOW
  │
  ├─> USART3 configuration:
  │   ├─> Baud: 115200
  │   ├─> Mode: 8N1
  │   ├─> Pins: PB10 (TX), PB11 (RX)
  │   └─> Enable RX/TX interrupts
  │
  └─> Timer configuration:
      ├─> TIM2: 1ms period, interrupt enabled (for LED)
      └─> TIM4: 1ms period, interrupt enabled (for HAL_Delay)

Result: All peripherals ready, LED blinking at 500ms (IDLE state)


STEP 3: Service Mode Activation [main.c:53]
────────────────────────────────
Frontend: None

Backend: service_mode_init() [main.c:189-206]
  ├─> Change LED pattern to 1000ms blink (ENTERING_SERVICE_MODE)
  │
  ├─> HAL_Delay(10000)  // Wait 10 seconds
  │   └─> Purpose: Allow phone to stabilize if just connected
  │
  ├─> GPIO PB1 sequence (Vpp signal):
  │   ├─> HIGH for 987ms   ┐
  │   ├─> LOW  for 849ms   │ Proprietary Nokia timing
  │   ├─> HIGH for 592ms   │ reverse-engineered from
  │   └─> LOW              ┘ professional flashing hardware
  │
  └─> HAL_Delay(5000)  // Wait 5 seconds for phone to enter mode

Phone Processing:
  └─> Detects Vpp pulse pattern → Boots into service mode (not normal boot)

Result: Phone in service mode, ready for FBus commands, LED back to 500ms


STEP 4: FBus Communication Initialization [main.c:54]
──────────────────────────────────────────
Frontend: None

Backend: comm_init() [main.c:208-228]
  ├─> Send synchronization bytes:
  │   └─> HAL_UART_Transmit(0x55, 0x55, 0x55, 0x55, 0x55, 0x55)
  │       └─> Purpose: Align phone's UART to our clock
  │
  ├─> HAL_Delay(60)  // Required 60ms pause per protocol
  │
  ├─> Send handshake message:
  │   └─> tx_buffer = [1E 00 10 15 00 08 | 00 06 00 02 00 00 01 60 | 0F 79]
  │       │            └─ Header ──────┘   └─ Payload (8 bytes) ──┘   └─CRC┘
  │       │
  │       └─> Message type 0x15: Handshake/authentication request
  │
  └─> HAL_UART_Receive_IT(&rx_byte)
      └─> Enable interrupt-driven RX (switch to async mode)

Phone Processing:
  └─> Receives handshake → Prepares ACK response

Result: UART interrupt enabled, waiting for phone response


STEP 5: Receive Handshake ACK [Interrupt Context]
───────────────────────────────
Hardware Interrupt:
  └─> UART receives byte → USART3_IRQHandler() [main.c:576]
      └─> HAL_UART_IRQHandler(&huart3)
          └─> HAL_UART_RxCpltCallback(&huart3) [main.c:59]

Callback Processing (main.c:59-162):
  ├─> Store byte in ring_buffer[ring_buffer_index]
  │
  ├─> Search ring buffer for FBus header (0x1E):
  │   └─> for (index = 0; index < 32; index++)
  │       └─> if (0x1E == ring_buffer[index]) → header found
  │
  ├─> Extract 16-byte message from ring buffer (with wraparound):
  │   └─> fbus_message[] = [1E 10 00 7F 00 02 | 15 00 | XX XX]
  │       │                 └─ Header ──────┘   └ACK┘   └CRC┘
  │       │
  │       └─> Message type 0x7F: Acknowledge
  │
  ├─> Validate payload size (0x02 = 2 bytes):
  │   └─> if (0 < size <= 8) → valid
  │
  ├─> Validate CRC:
  │   ├─> calculate_crc(fbus_message, &even_crc, &odd_crc, false)
  │   │   └─> Even CRC: XOR of bytes 0,2,4,6,...
  │   │   └─> Odd CRC:  XOR of bytes 1,3,5,7,...
  │   │
  │   └─> if (even_crc == msg[14] && odd_crc == msg[15]) → valid
  │
  ├─> Check destination address:
  │   └─> if (fbus_message[1] == 0x10) → message for us
  │
  ├─> Process message type (switch on fbus_message[3]):
  │   └─> case 0x7F: (Acknowledge)
  │       └─> send_ack = false;  // Don't ACK an ACK
  │
  ├─> Store frame counter:
  │   └─> frame_counter = fbus_message[5 + payload_size]
  │
  ├─> Mark processed message:
  │   └─> ring_buffer[fbus_header_index] = 0x00;
  │
  ├─> Increment ring buffer index (with wraparound):
  │   └─> ring_buffer_index = (ring_buffer_index + 1) % 32
  │
  └─> Re-enable UART RX interrupt:
      └─> HAL_UART_Receive_IT(&huart3, &rx_byte, 1)

Result: Handshake ACK received and validated, waiting for next message


STEP 6: Receive Handshake Response [Interrupt Context]
────────────────────────────────────
Phone sends second message after ACK:
  └─> [1E 10 00 15 00 08 | 06 27 00 65 05 05 01 42 | 1C 08]
      │                   └─ Payload with frame#  ┘
      └─> Message type 0x15: Handshake response

HAL_UART_RxCpltCallback() processes:
  ├─> Validate CRC → Pass
  │
  ├─> Check address (0x10) → For us
  │
  ├─> Process message type:
  │   └─> case 0x15: (Handshake)
  │       ├─> send_ack = true
  │       ├─> frame_counter = fbus_message[13] = 0x42
  │       └─> initiate_format = true;  ← KEY STATE CHANGE
  │
  └─> Send ACK:
      ├─> ack_buffer = [1E 00 10 7F 00 02 | 15 02 | XX XX]
      │   │             └─ Header ──────┘   │  └─ Adjusted frame
      │   │                                 └─ ACK for msg type 0x15
      │   │
      │   └─> frame = 0x42 - 0x40 = 0x02 (protocol requirement)
      │
      ├─> calculate_crc(ack_buffer, &even_crc, &odd_crc, true)
      │   └─> Append CRC to buffer
      │
      └─> HAL_UART_Transmit_IT(&huart3, ack_buffer, 10)
          └─> Triggers UART TX interrupt when complete

Result: ACK sent, initiate_format flag set to TRUE


STEP 7: Send Format Command [Interrupt Context]
────────────────────────────
Hardware Interrupt:
  └─> UART TX complete → USART3_IRQHandler()
      └─> HAL_UART_IRQHandler()
          └─> HAL_UART_TxCpltCallback() [main.c:164]

Callback Processing (main.c:164-187):
  ├─> Check initiate_format flag:
  │   └─> if (true == initiate_format)
  │
  ├─> Build format command in tx_buffer:
  │   ├─> tx_buffer[3]  = 0x58;  // Message type: Format user area
  │   ├─> tx_buffer[4]  = 0x00;  // Payload size MSB
  │   ├─> tx_buffer[5]  = 0x08;  // Payload size LSB (8 bytes)
  │   ├─> tx_buffer[6]  = 0x00;  ┐
  │   ├─> tx_buffer[7]  = 0x0B;  │
  │   ├─> tx_buffer[8]  = 0x00;  │ Format command payload
  │   ├─> tx_buffer[9]  = 0x07;  │ (specific to user area format)
  │   ├─> tx_buffer[10] = 0x06;  │
  │   ├─> tx_buffer[11] = 0x00;  │
  │   ├─> tx_buffer[12] = 0x01;  │
  │   ├─> tx_buffer[13] = 0x41;  ┘
  │   ├─> tx_buffer[14] = 0x09;  // Even CRC (pre-calculated)
  │   └─> tx_buffer[15] = 0x1D;  // Odd CRC (pre-calculated)
  │
  ├─> Update status LED:
  │   └─> status_led = LED_FORMATTING;  // 30ms blink (fast)
  │
  ├─> Clear flag:
  │   └─> initiate_format = false;
  │
  └─> Send format command:
      └─> HAL_UART_Transmit_IT(&huart3, tx_buffer, 16)

Phone Processing:
  └─> Receives format command (0x58)
      ├─> Sends ACK: [1E 10 00 7F 00 02 | 58 01 | XX XX]
      │
      └─> Begins formatting internal memory (40-50 seconds)

Result: Format command sent, LED blinking fast (30ms), phone formatting


STEP 8: Receive Format ACK & Wait [Interrupt Context]
──────────────────────────────────
HAL_UART_RxCpltCallback() receives phone ACK:
  └─> [1E 10 00 7F 00 02 | 58 01 | 46 6C]
      │                   └─ ACK for msg type 0x58
      │
      └─> Message type 0x7F (Acknowledge)
          └─> send_ack = false;  // Don't ACK an ACK

[40-50 second pause while phone formats memory]
  └─> LED continues blinking at 30ms (TIM2 interrupt independent)

Phone Processing:
  └─> Formats user area partition
      ├─> Erases flash sectors
      ├─> Resets file system structures
      └─> Sends completion message when done


STEP 9: Receive Format Complete [Interrupt Context]
──────────────────────────────────
Phone sends completion message:
  └─> [1E 10 00 58 00 08 | 0B 38 00 08 00 00 01 43 | 14 33]
      │                   └─ Completion payload ────┘
      └─> Message type 0x58: Format user area (response)

HAL_UART_RxCpltCallback() processes:
  ├─> Validate CRC → Pass
  │
  ├─> Check address (0x10) → For us
  │
  ├─> Process message type:
  │   └─> case 0x58: (Format complete)
  │       ├─> all_done = true;  ← KEY STATE CHANGE
  │       ├─> send_ack = true
  │       └─> frame_counter = 0x43
  │
  └─> Send final ACK:
      └─> ack_buffer = [1E 00 10 7F 00 02 | 58 03 | XX XX]
          │             └─ Header ──────┘   │  └─ Frame 0x43-0x40=0x03
          │                                 └─ ACK for msg type 0x58
          │
          └─> HAL_UART_Transmit_IT()

Result: all_done flag set to TRUE, final ACK sent


STEP 10: Visual Completion Indicator [Timer Context]
──────────────────────────────────────
TIM2 interrupt (every 1ms):
  └─> TIM2_IRQHandler() → HAL_TIM_IRQHandler()
      → HAL_TIM_PeriodElapsedCallback() [main.c:469]

Callback Processing (main.c:473-477):
  ├─> if (true == all_done)
  │   └─> Set both LEDs solid ON:
  │       ├─> HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, RESET)  // LED ON
  │       └─> HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, RESET)  // LED ON
  │
  └─> (Else continue blinking based on status_led value)

User Observation:
  └─> LED stops blinking → Solid ON → Format complete

Result: Repair complete, user can disconnect phone


FINAL STATE:
────────────
Firmware: Idle in while(1) loop, all_done=true, LED solid ON
Phone:    User area formatted, WSOD issue resolved, ready to boot normally
User:     Disconnect phone, remove cable, power on phone → Normal boot
```

---

## 16. External Integration List

**No external integrations** - Standalone embedded system.

For completeness:

| Integration | Purpose | Code Location | Credentials | Documentation |
|-------------|---------|---------------|-------------|---------------|
| None | N/A | N/A | N/A | N/A |

**Hardware "integrations" (not software services):**

| Hardware | Purpose | Interface | Pins | Schematic |
|----------|---------|-----------|------|-----------|
| Nokia Phone | Target device | FBus serial | PB10(TX), PB11(RX), PB1(Vpp) | docs/WSODFix.pdf |
| ST-Link | Firmware upload | SWD | SWDIO, SWCLK | Standard ST-Link |
| USB Power | 5V power supply | USB Type-A/B | VCC, GND | N/A |
| Status LEDs | Visual feedback | GPIO | PC13, PB12 | docs/WSODFix.pdf |

---

## 17. Architecture Review Summary

### 17.1 Strengths

✅ **Simplicity:** Single-file monolith appropriate for 580-line firmware - no over-engineering
✅ **Efficiency:** Bare-metal design minimizes overhead - ~99% CPU idle, only active on interrupts
✅ **Reliability:** Interrupt-driven architecture ensures precise timing for FBus protocol
✅ **Determinism:** No RTOS overhead, predictable execution for real-time requirements
✅ **Resource usage:** Minimal RAM (~200 bytes app state), fits in 20KB SRAM comfortably
✅ **Testability:** Clear state machine with observable LED feedback
✅ **Hardware abstraction:** Uses STM32 HAL for portability across STM32 family

### 17.2 Weaknesses

❌ **Monolithic structure:** All code in single file limits modularity (acceptable for scope)
❌ **Global state:** 10+ global variables make testing harder (main.c:29-42)
❌ **Limited error handling:** Most errors trap in infinite loop, no recovery (main.c:378-384)
❌ **CRC pre-calculation:** Format command CRC hardcoded (main.c:180-181) - brittle if payload changes
❌ **Magic numbers:** Timing values (987ms, 849ms, 592ms) hardcoded without explanation (main.c:197-202)
❌ **No debug logging:** No UART debug output or diagnostic mode
❌ **Ring buffer edge case:** Invalidation by overwriting with 0x00 may fail if 0x00 appears elsewhere (main.c:151)
❌ **Comment sparsity:** Complex protocol logic lacks inline comments

### 17.3 Architectural Decisions

| Decision | Rationale | Alternatives Considered |
|----------|-----------|------------------------|
| **Bare-metal (no RTOS)** | Simple state machine, no multitasking needed | FreeRTOS would add 10KB+ overhead |
| **Single-file monolith** | 580 lines manageable, faster compilation | Multi-file would add complexity |
| **Interrupt-driven I/O** | Required for precise UART timing | Polling would waste CPU and miss bytes |
| **Static buffers** | No heap fragmentation, predictable memory | Dynamic allocation risky in embedded |
| **Global hardware handles** | Hardware is singleton by nature | Passing pointers adds overhead |
| **STM32 HAL** | Vendor-supported, portable across STM32 family | Direct register access faster but less portable |
| **Pre-calculated CRC** | Avoids runtime calculation overhead | Runtime CRC more flexible but slower |

### 17.4 Security Considerations

**Attack Surface:** None - air-gapped embedded device

**Physical security assumptions:**
- User has physical access to hardware (required)
- No network connectivity (no remote attack vector)
- No untrusted input (binary protocol from known device)

**Potential vulnerabilities:**
1. **Buffer overflow in ring buffer** - Fixed 32-byte size, input validation exists (main.c:101)
2. **No authentication** - Any device can send FBus commands (acceptable for repair tool)
3. **Hardcoded timing** - Timing attack resistant (no sensitive data processed)

**Verdict:** Security model appropriate for physical repair tool.

---

## 18. Recommendations

### 18.1 Short-term Improvements

1. **Extract LED control to helper function:**
   ```c
   static void set_status_leds(GPIO_PinState state);
   ```
   Reduces duplication in main.c:380, 475.

2. **Add symbolic constants for magic timing values:**
   ```c
   #define SERVICE_MODE_PULSE1_HIGH_MS  987
   #define SERVICE_MODE_PULSE1_LOW_MS   849
   #define SERVICE_MODE_PULSE2_HIGH_MS  592
   ```

3. **Document FBus message structure with inline comments:**
   Add detailed comments explaining each byte in tx_buffer initialization.

4. **Add debug UART output (conditional compilation):**
   ```c
   #ifdef DEBUG
   #define DEBUG_PRINT(msg) HAL_UART_Transmit(&huart1, msg, strlen(msg), 100)
   #else
   #define DEBUG_PRINT(msg)
   #endif
   ```

### 18.2 Long-term Considerations

1. **Split into modules if expanding features:**
   - `fbus.c/h` - Protocol handling
   - `service_mode.c/h` - Service mode control
   - `status.c/h` - LED management

2. **Add automated testing framework:**
   - Unit tests for CRC calculation
   - Simulation-based tests for state machine
   - Hardware-in-the-loop tests for UART

3. **Implement watchdog timer:**
   Add IWDG (Independent Watchdog) to auto-reset on firmware hang.

4. **Add flash-based logging:**
   Store last operation status in flash for diagnostics.

---

## Appendix A: File Reference

| File | Lines | Purpose |
|------|-------|---------|
| `/project/src/main.c` | 580 | Complete firmware implementation |
| `/project/src/stm32f1xx_hal_conf.h` | ~500 | HAL library configuration |
| `/project/src/system_stm32f1xx.c` | ~200 | System clock initialization (auto-generated) |
| `/project/platformio.ini` | 39 | Build configuration |
| `/project/README.md` | 215 | Project documentation, FBus protocol spec |
| `/project/docs/WSODFix.pdf` | N/A | Hardware schematic |
| `/project/docs/Nokia_N-Gage_cable.pdf` | N/A | Cable pinout diagram |

---

## Appendix B: Interrupt Priority Configuration

| IRQ | Priority | Preempt | Purpose | Handler Location |
|-----|----------|---------|---------|------------------|
| USART3_IRQn | 1 | 0 | FBus communication (highest priority) | main.c:421 |
| TIM2_IRQn | 2 | 0 | LED status update (medium priority) | main.c:452 |
| TIM4_IRQn | Default | 0 | System tick (lowest priority) | main.c:505 |

**Priority reasoning:**
- USART3 highest: Missing FBus bytes causes protocol failure
- TIM2 medium: LED timing cosmetic, can tolerate jitter
- TIM4 default: System tick used only for blocking delays

---

**Phase 2 Completion Date:** 2026-01-21
**Next Phase:** [Phase 3: Feature Identification](03-feature-identification.md)
