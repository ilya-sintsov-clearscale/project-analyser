# Phase 2: Architecture & Design Review

## Architecture Pattern

**Pattern:** Embedded State Machine with Interrupt-Driven I/O

**Justification:**
- Single-threaded bare-metal firmware
- State progression: Init → Service Mode → Handshake → Format → Complete
- Asynchronous communication via UART interrupts
- Timer-driven periodic tasks (LED updates)
- No OS layer, direct hardware access

## Major Components

### 1. Hardware Abstraction Layer (HAL)
- **Technology:** STM32Cube HAL
- **Purpose:** Abstract hardware peripherals (GPIO, UART, Timers, RCC)
- **Location:** Framework libraries, configured in `/project/src/stm32f1xx_hal_conf.h`

### 2. Main Control Loop
- **Technology:** C main() function
- **Purpose:** Initialize system, enter infinite loop
- **Location:** `/project/src/main.c:50-57`
- **Pattern:** Initialization sequence then wait for interrupts

### 3. FBus Protocol Handler
- **Technology:** Custom protocol implementation
- **Purpose:** Parse and generate FBus messages
- **Location:** `/project/src/main.c:59-162, 230-254`
- **Components:**
  - Ring buffer (32 bytes) for message assembly
  - CRC calculation (even/odd XOR)
  - Frame counter management
  - Message validation

### 4. Service Mode Controller
- **Technology:** GPIO pulse generation
- **Purpose:** Put phone into flashing mode
- **Location:** `/project/src/main.c:189-206`
- **Pattern:** Timed GPIO pulse sequence

### 5. Status Indicator System
- **Technology:** Timer-driven GPIO toggle
- **Purpose:** Visual feedback via LEDs
- **Location:** `/project/src/main.c:469-495`
- **Patterns:** Blink rate indicates operation state

### 6. Interrupt Service Routines
- **Technology:** HAL interrupt handlers
- **Purpose:** Handle asynchronous hardware events
- **Location:** `/project/src/main.c:566-579`
- **Handlers:**
  - `USART3_IRQHandler` - UART communication
  - `TIM2_IRQHandler` - LED status updates
  - `TIM4_IRQHandler` - System tick

## Component Relationships

```
┌─────────────────────────────────────────────┐
│          Main Control (main.c)              │
│  ┌────────────────────────────────────────┐ │
│  │  1. system_init()                      │ │
│  │  2. service_mode_init()                │ │
│  │  3. comm_init()                        │ │
│  │  4. while(1) {}  [Wait for interrupts] │ │
│  └────────────────────────────────────────┘ │
└─────────────────────────────────────────────┘
           │         │         │
           ▼         ▼         ▼
    ┌──────────┬──────────┬──────────┐
    │   HAL    │   HAL    │   HAL    │
    │  GPIO    │  UART3   │  TIM2/4  │
    └──────────┴──────────┴──────────┘
         │          │          │
         ▼          ▼          ▼
    ┌──────────┬──────────┬──────────┐
    │ PB1/     │  PB10/   │ Periodic │
    │ PC13/    │  PB11    │ Tasks    │
    │ PB12     │  (RX/TX) │          │
    └──────────┴──────────┴──────────┘
         │          │
         ▼          ▼
    [Phone]    [FBus Protocol]
    Service      Message
    Mode         Exchange
```

### Interrupt-Driven Architecture

```
Hardware Event → IRQ Handler → HAL Callback → Application Logic
```

**Example Flow (Message Reception):**
```
UART byte received → USART3_IRQHandler() → HAL_UART_IRQHandler()
  → HAL_UART_RxCpltCallback() → Ring buffer update → Message parsing
  → CRC validation → ACK transmission
```

## External Dependencies

**None** - This is a self-contained embedded system.

**Hardware Dependencies:**
- Nokia phone (N-Gage/N-Gage QD) connected via UFS cable
- STM32F103C8 microcontroller
- External 8 MHz crystal oscillator
- Power supply (5V USB → 3.3V regulation)

**No Network/Cloud/API Services**

## Authentication & Authorization

**Not Applicable** - No user authentication or authorization.

**Security Model:**
- Physical access control (requires hardware connection)
- No software-based authentication
- FBus protocol has frame counter for message ordering, not security

## Code Organization

### Module Structure

**Single-File Architecture:**
- `/project/src/main.c` - All application code (580 lines)
- No modularization or separation into multiple files

**Layers (within main.c):**
1. **Hardware Initialization (Lines 256-376)** - `system_init()`
2. **Protocol Logic (Lines 59-254)** - FBus handlers
3. **HAL Integration (Lines 386-556)** - MSP (MCU Support Package) functions
4. **Interrupt Handlers (Lines 558-580)**

**Concerns:**
- No separation of concerns
- All code in single file
- HAL configuration and application logic mixed
- Difficult to unit test

### Naming Conventions

**Consistent patterns:**
- `snake_case` for functions: `service_mode_init()`, `calculate_crc()`
- `UPPER_CASE` for constants: `BUF_SIZE`, `FBUS_MSG_LEN`
- `PascalCase` for HAL types: `UART_HandleTypeDef`, `GPIO_InitTypeDef`
- `huart`, `htim` prefix for HAL handles

### Code Duplication

**Minimal duplication:**
- HAL initialization code follows STM32 patterns (unavoidable boilerplate)
- GPIO operations repeated but short
- No significant logic duplication

### Utilities/Helpers

**Single utility function:**
- `calculate_crc()` - Even/odd XOR checksum

**No separate utility module**

## Design Patterns

### 1. Singleton (Implicit)
- **Location:** `/project/src/main.c:29-42`
- Static globals: `huart3`, `htim2`, `htim4`, flags, buffers
- Single instance by nature of bare-metal firmware

### 2. State Machine (Implicit)
- **States:** Idle → Service Mode → Handshake → Format → Complete
- **Transitions:** Driven by flags: `initiate_format`, `all_done`
- **Status:** `status_led` enum tracks current phase
- Not formally implemented as state machine pattern

### 3. Circular Buffer
- **Location:** `/project/src/main.c:65-161`
- Ring buffer for UART message assembly
- `ring_buffer_index` wraps at `BUF_SIZE`

### 4. Interrupt-Driven I/O
- **Pattern:** Hardware events trigger callbacks
- Non-blocking UART: `HAL_UART_Receive_IT()`, `HAL_UART_Transmit_IT()`
- Callback functions process data: `HAL_UART_RxCpltCallback()`

### 5. Error Handler (Fail-Fast)
- **Location:** `/project/src/main.c:378-384`
- Any HAL init failure calls `error_handler()`
- Disables interrupts, enters infinite loop, lights LEDs

**Missing Patterns:**
- No dependency injection (not typical in embedded)
- No factory pattern
- No observer pattern (callbacks serve similar purpose)
- No repository pattern (no data persistence)

## Database Architecture

**Not Applicable** - Embedded firmware with no database.

**Data Storage:**
- Volatile: RAM variables (state flags, buffers)
- Non-volatile: Compiled firmware in STM32 flash memory
- No runtime data persistence

## Data Models

**No formal data models.**

**Key Data Structures:**

```c
// FBus message structure (not defined as struct, accessed via array indices)
uint8_t fbus_message[16] = {
  [0]     - Frame ID (0x1E)
  [1]     - Destination address
  [2]     - Source address
  [3]     - Message type
  [4]     - Payload size MSB
  [5]     - Payload size LSB
  [6..13] - Payload (0-8 bytes)
  [14]    - Even CRC
  [15]    - Odd CRC
}

// State flags
bool all_done
bool initiate_format

// LED status enum
typedef enum { LED_IDLE, LED_ENTER_SERVICE_MODE, LED_FORMATTING, LED_ALL_DONE } led_t;
```

## Data Access Pattern

**Direct memory access** - No abstraction layer

**Access patterns:**
- Global static variables
- Direct array indexing
- No encapsulation or getters/setters

## Caching & Performance

**No caching** - Real-time embedded system

**Performance considerations:**
- Ring buffer reduces UART overflow risk
- Interrupt-driven I/O prevents blocking
- Timer prescalers tuned for precise delays
- `-O2` optimization flag in build config

**Timing-Critical Operations:**
- Service mode GPIO pulse sequence (microsecond precision)
- FBus timing (115200 baud UART)
- 40-50 second format wait

## Internal Communication

**Microcontroller ↔ Phone:**
- **Protocol:** FBus (Nokia proprietary)
- **Transport:** UART3, 115200 baud, 8N1
- **Format:** Binary message frames

**FBus Message Exchange:**
```
MCU → Phone: Synchronization (0x55 x6)
MCU → Phone: Handshake (0x15 command)
Phone → MCU: Acknowledge (0x7F)
Phone → MCU: Handshake response (0x15)
MCU → Phone: Acknowledge (0x7F)
MCU → Phone: Format command (0x58)
Phone → MCU: Acknowledge (0x7F)
[40-50 second delay]
Phone → MCU: Synchronization (0x55 x2)
Phone → MCU: Format complete (0x58)
MCU → Phone: Acknowledge (0x7F)
```

**Error Handling:**
- CRC validation for all received messages
- Invalid messages silently dropped
- No retry mechanism
- Relies on hardware reliability

**No REST/GraphQL/WebSocket** - Not applicable to embedded firmware

## Event-Driven Architecture

**Interrupt-Driven, Not Message Queue**

**Events (Hardware Interrupts):**
1. **UART RX Complete** → `HAL_UART_RxCpltCallback()`
   - Triggers on each byte received
   - Assembles messages in ring buffer
   - Parses and validates FBus frames

2. **UART TX Complete** → `HAL_UART_TxCpltCallback()`
   - Triggers after handshake ACK sent
   - Initiates format command

3. **TIM2 Period Elapsed** → `HAL_TIM_PeriodElapsedCallback()`
   - Periodic LED status updates
   - Blink rate based on `status_led` enum

4. **TIM4 Period Elapsed** → System tick (HAL internal)

**No Message Queues** (RabbitMQ/Kafka/SQS) - Not applicable

## Configuration Management

**Build-Time Configuration:**
- `/project/platformio.ini` - Build flags, board selection, upload protocol
- `/project/src/stm32f1xx_hal_conf.h` - HAL module selection

**Runtime Configuration:**
- None - All values hardcoded

**Environment Variables:**
- None - Embedded firmware

**No Config Files** - Values compiled into binary

## Critical Data Flows

### Flow 1: Complete Repair Sequence

```
1. Power On
   → system_init()
     → HAL_Init()
     → Clock config (HSE + PLL = 72 MHz)
     → GPIO init (PC13, PB12, PB1)
     → UART3 init (115200 baud)
     → TIM2/TIM4 init

2. Enter Service Mode
   → service_mode_init()
     → 10 second delay
     → PB1 pulse sequence: HIGH 987ms → LOW 849ms → HIGH 592ms
     → 5 second delay

3. FBus Handshake
   → comm_init()
     → Send sync bytes (0x55 x6)
     → 60ms delay
     → Send handshake message (0x15 command)
     → Start UART RX interrupt

4. Phone Response (Interrupt)
   → USART3_IRQHandler()
     → HAL_UART_RxCpltCallback()
       → Byte added to ring buffer
       → Search for frame ID (0x1E)
       → Extract 16-byte message
       → Validate payload size (1-8 bytes)
       → Calculate CRC
       → Validate CRC
       → Check destination address (0x10)
       → Extract frame counter
       → Send ACK (0x7F)
       → Set initiate_format = true

5. Initiate Format (TX Complete Interrupt)
   → HAL_UART_TxCpltCallback()
     → Check initiate_format flag
     → Build format command (0x58)
     → Send format command
     → Set status_led = LED_FORMATTING (30ms blink)

6. Wait for Completion (40-50 seconds)
   → Phone formats user area
   → Phone sends completion message (0x58)

7. Format Complete (Interrupt)
   → HAL_UART_RxCpltCallback()
     → Receive 0x58 message type
     → Set all_done = true
     → Send final ACK

8. Done
   → HAL_TIM_PeriodElapsedCallback()
     → Check all_done flag
     → Set LEDs solid (PC13, PB12 LOW)
```

### Flow 2: LED Status Updates

```
TIM2 interrupt (every 1ms)
  → HAL_TIM_PeriodElapsedCallback()
    → Increment ms_count
    → If ms_count >= status_led enum value:
      → Toggle PC13 and PB12
      → Reset ms_count

Blink rates:
  - LED_ENTER_SERVICE_MODE: 1000ms (1 Hz)
  - LED_FORMATTING: 30ms (33 Hz)
  - LED_ALL_DONE: 0ms (solid on)
```

## Architecture Diagrams

See `/output/02-architecture-diagrams.md` for complete visual documentation:
- System architecture diagram
- Interrupt flow diagram
- FBus state machine
- Complete repair sequence
- Message structure and timing

## Component Dependencies

**Dependency Graph:**
```
main.c
  ├─ Depends on: STM32 HAL
  │   ├─ stm32f1xx_hal.h
  │   ├─ stm32f1xx_hal_tim.h
  │   ├─ stm32f1xx_hal_uart.h
  │   ├─ stm32f1xx_hal_gpio.h
  │   └─ stm32f1xx_hal_rcc.h
  │
  ├─ Configures: stm32f1xx_hal_conf.h
  │
  └─ Runtime: system_stm32f1xx.c (system clock setup)
```

**No inter-component dependencies** - Single file with HAL library

## External Integration List

**No external integrations** - Standalone embedded device

**Physical Interfaces:**
- UART3 (PB10/PB11) → Nokia phone via UFS cable
- GPIO (PB1) → Phone service mode trigger
- GPIO (PC13, PB12) → Status LEDs
- ST-Link (SWD) → Programming/debug interface

## Key Architectural Findings

### Strengths
1. Simple, focused design for single-purpose device
2. Interrupt-driven I/O prevents blocking
3. Ring buffer handles variable message arrival timing
4. LED status provides user feedback without display

### Weaknesses
1. No modularity - single 580-line file
2. Hardcoded values throughout (magic numbers)
3. No error recovery or retry logic
4. Silent failure on invalid messages
5. No logging or debug output
6. Tight coupling to HAL (difficult to mock for testing)

### Risks
1. No timeout handling - infinite wait if phone doesn't respond
2. No validation that phone entered service mode successfully
3. Ring buffer could overflow under specific timing conditions
4. Frame counter edge cases not fully tested (wraparound)

## Definition of Done - Phase 2

✅ Architecture pattern identified (Interrupt-Driven State Machine)
✅ All components identified and documented
✅ Component relationships mapped
✅ Data flow documented for complete repair sequence
✅ External dependencies mapped (hardware only)
✅ No authentication/authorization (not applicable)
✅ Code organization reviewed
✅ Design patterns identified
✅ No database (not applicable)
✅ No caching (not applicable)
✅ Communication protocol documented (FBus)
✅ No event-driven architecture (interrupt-driven instead)
✅ Architecture diagram created

**Next:** Phase 3 - Feature Identification
