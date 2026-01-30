# Phase 3: Feature Identification

**Project:** WSODFix - Nokia Symbian Phone Repair Tool
**Date:** 2026-01-21
**Status:** Complete

---

## Executive Summary

WSODFix is a single-purpose embedded firmware with **1 primary feature**: Format Nokia phone user area to fix White Screen of Death (WSOD). Unlike traditional web/mobile applications, this embedded system has no user interface, no API endpoints, and no user accounts. Features are hardware operations executed in a fixed sequence upon power-on.

**Total Feature Count:** 5 functional features (1 primary + 4 supporting)
**User Interaction Model:** Zero - fully automated upon power connection
**Feature Complexity:** Medium (embedded hardware sequencing with protocol timing requirements)

---

## 1. User-Facing Features Inventory

### 1.1 Traditional "User" Definition Not Applicable

**Context:** This is embedded firmware, not a web/mobile application. There is no graphical user interface, no login, no user accounts.

**"User" in embedded context:**
- **Technician/Repairer:** Person who connects WSODFix hardware to broken Nokia phone
- **Interaction method:** Physical hardware connection + power on
- **Feedback mechanism:** LED blink patterns (visual status indicator)

### 1.2 Primary Feature

**FEATURE 1: Automated Nokia Phone User Area Formatting**

**Description:** Main and only purpose of the device - format Nokia phone internal memory to restore functionality after WSOD.

**User Journey:**
1. User connects UFS cable to broken Nokia phone
2. User connects WSODFix device to phone via RJ45
3. User plugs USB power cable into WSODFix
4. **[Automatic execution - no further user action]**
5. User observes LED status:
   - Slow blink (1s) → Service mode activation
   - Medium blink (500ms) → Handshaking with phone
   - Fast blink (30ms) → Formatting in progress
   - Solid ON → Format complete (success)
6. User disconnects phone

**Implementation:**
- Location: main.c (entire file)
- Complexity: Medium - Multi-step protocol with timing requirements
- Duration: ~60 seconds total
- Error handling: LED solid ON if hardware error

**Sub-operations:**
1. System initialization (main.c:256-376)
2. Service mode activation via GPIO pulses (main.c:189-206)
3. FBus protocol handshake (main.c:208-228)
4. Send format command (main.c:164-187)
5. Wait for completion acknowledgment (main.c:59-162)

### 1.3 Supporting Features

**FEATURE 2: Visual Status Feedback via LED**

**Description:** Real-time visual indication of current operation state.

**LED States:**
- 500ms blink: IDLE (waiting for phone response)
- 1000ms blink: ENTERING_SERVICE_MODE (GPIO pulsing)
- 30ms blink: FORMATTING (user area format in progress)
- Solid ON: ALL_DONE (format complete - success)
- Solid ON (both LEDs): ERROR (fatal error - failure)

**Implementation:**
- Location: main.c:469-495 (timer callback)
- Hardware: PC13 (onboard LED), PB12 (external LED - optional)
- Update rate: 1ms timer interrupt

**User value:** Only feedback mechanism - user knows device status without display/UART.

---

**FEATURE 3: Service Mode Boot Trigger**

**Description:** Force Nokia phone to boot into service mode instead of normal user mode.

**Mechanism:**
- GPIO PB1 sends proprietary voltage pulse sequence to phone's Vpp pin
- Timing: 987ms HIGH → 849ms LOW → 592ms HIGH
- Reverse-engineered from professional flashing equipment

**Implementation:**
- Location: main.c:189-206
- Hardware: GPIO PB1 (Vpp signal)
- Complexity: Low - timed GPIO toggling

**User value:** Essential pre-requisite - phone must be in service mode to accept FBus commands.

---

**FEATURE 4: FBus Protocol Communication**

**Description:** Bi-directional serial communication with Nokia phone using proprietary FBus protocol.

**Protocol Capabilities:**
- Send handshake/authentication (message type 0x15)
- Receive handshake response
- Send acknowledgments (message type 0x7F)
- Send format command (message type 0x58)
- Receive format completion
- CRC validation (even/odd XOR checksums)

**Implementation:**
- Location: main.c:59-228
- Hardware: USART3 (115200 baud, 8N1), PB10 (TX), PB11 (RX)
- Complexity: Medium - Binary protocol parsing with state machine

**Messages Supported:**

| Message Type | Direction | Purpose | Handler |
|--------------|-----------|---------|---------|
| `0x55` (sync) | TX only | Clock synchronization | main.c:210 |
| `0x15` | TX/RX | Handshake/auth | main.c:139, 219 |
| `0x7F` | TX/RX | Acknowledge | main.c:119, 132 |
| `0x58` | TX/RX | Format user area | main.c:122, 169 |

**User value:** Implements communication layer - without this, device cannot send commands to phone.

---

**FEATURE 5: Error Detection and Handling**

**Description:** Detect fatal errors and halt execution with visual indication.

**Error Conditions Detected:**
- HAL initialization failures (clock, GPIO, UART, timers)
- UART transmission failures
- Hardware peripheral configuration failures

**Error Response:**
- Turn both LEDs solid ON (PC13 and PB12)
- Disable all interrupts (`__disable_irq()`)
- Enter infinite loop (halt execution)

**Implementation:**
- Location: main.c:378-384 (`error_handler()`)
- Triggered by: System init failures (main.c:280, 292, 338, 351, etc.)

**What is NOT detected:**
- FBus protocol errors (invalid CRC → silent discard)
- Phone disconnection (no detection mechanism)
- Format operation failure (relies on phone acknowledgment)

**User value:** Prevents silent failures - LED pattern indicates fatal hardware issue requiring reset.

---

### 1.4 Admin/Management Features

**Not applicable** - No admin interface, no user roles, no privileged access.

### 1.5 Hidden or Feature-Flagged Functionality

**None** - No conditional compilation flags, no runtime feature toggles.

**Debug features (not present):**
- No UART debug output
- No diagnostic mode
- No test mode

All code paths active in production build.

---

## 2. API Endpoints Documentation

### 2.1 Traditional API Endpoints

**None** - This is embedded firmware with no HTTP/REST/GraphQL API.

### 2.2 Hardware "Endpoints" (FBus Protocol Messages)

Treating FBus message types as "endpoints" for embedded context:

**ENDPOINT 1: Synchronization**
- **Message:** `0x55` (repeated 6 times)
- **Direction:** TX only
- **Purpose:** Clock synchronization with phone's UART
- **Implementation:** main.c:210
- **Request format:** Raw bytes `55 55 55 55 55 55`
- **Response:** None expected
- **Status:** Active

---

**ENDPOINT 2: Handshake Request**
- **Message:** `0x15` (Handshake/Auth)
- **Direction:** TX
- **Purpose:** Initiate communication session with phone
- **Implementation:** main.c:219-225
- **Request format:**
  ```
  [1E 00 10 15 00 08] [00 06 00 02 00 00 01 60] [0F 79]
   └─ Header ──────┘   └─ Payload (8 bytes) ──┘   └CRC┘
  ```
- **Expected response:** Handshake ACK (0x7F) followed by handshake response (0x15)
- **Status:** Active

---

**ENDPOINT 3: Handshake Response (Receive)**
- **Message:** `0x15` (Handshake response from phone)
- **Direction:** RX
- **Purpose:** Receive phone's authentication data and frame counter
- **Implementation:** main.c:139-143
- **Response format:**
  ```
  [1E 10 00 15 00 08] [06 27 00 65 05 05 01 42] [1C 08]
   └─ Header ──────┘   └─ Payload with frame# ┘   └CRC┘
  ```
- **Action:** Send ACK, set `initiate_format = true`
- **Status:** Active

---

**ENDPOINT 4: Acknowledge**
- **Message:** `0x7F` (ACK)
- **Direction:** TX/RX
- **Purpose:** Confirm receipt of valid message
- **Implementation:** main.c:132-137 (TX), main.c:119 (RX)
- **Request format:**
  ```
  [1E 00 10 7F 00 02] [<msg_type> <frame>] [XX XX]
   └─ Header ──────┘   └─ ACK payload ────┘   └CRC┘
  ```
- **Response:** None (ACKs are not ACKed)
- **Status:** Active
- **Note:** Frame number calculated as `phone_frame - 0x40`

---

**ENDPOINT 5: Format User Area Command**
- **Message:** `0x58` (Format command)
- **Direction:** TX
- **Purpose:** Instruct phone to format internal user area memory
- **Implementation:** main.c:169-186
- **Request format:**
  ```
  [1E 00 10 58 00 08] [00 0B 00 07 06 00 01 41] [09 1D]
   └─ Header ──────┘   └─ Format parameters ──┘   └CRC┘
  ```
- **Expected response:** ACK (0x7F), then completion message (0x58) after 40-50 seconds
- **Status:** Active

---

**ENDPOINT 6: Format Completion (Receive)**
- **Message:** `0x58` (Format complete from phone)
- **Direction:** RX
- **Purpose:** Phone confirms user area format finished
- **Implementation:** main.c:122-124
- **Response format:**
  ```
  [1E 10 00 58 00 08] [0B 38 00 08 00 00 01 43] [14 33]
   └─ Header ──────┘   └─ Completion data ────┘   └CRC┘
  ```
- **Action:** Set `all_done = true`, send final ACK
- **Status:** Active

---

### 2.3 Endpoint Grouping by Resource

**Resource: Phone Service Mode**
- Synchronization (0x55)
- Handshake Request (0x15 TX)

**Resource: Session Management**
- Handshake Response (0x15 RX)
- Acknowledge (0x7F)

**Resource: User Area Operations**
- Format Command (0x58 TX)
- Format Completion (0x58 RX)

### 2.4 Deprecated Endpoints

**None** - Protocol is minimal and stable. All endpoints actively used.

---

## 3. Background Features

### 3.1 Scheduled Jobs

**None** - No cron jobs, no scheduled tasks.

Embedded firmware executes once upon power-on, then idles.

### 3.2 Background Workers

**None** - No job queues (Redis, RabbitMQ, etc.), no async task workers.

### 3.3 Automated Processes

**PROCESS 1: LED Status Update (Periodic)**

**Trigger:** TIM2 hardware timer interrupt (every 1ms)
**Handler:** main.c:469-495
**Action:**
- Increment millisecond counter
- Toggle LEDs when counter reaches `status_led` enum value
- If `all_done == true`, set LEDs solid ON

**Schedule:** Continuous (1ms interrupt)
**Purpose:** Visual feedback automation

---

**PROCESS 2: System Tick Increment (Periodic)**

**Trigger:** TIM4 hardware timer interrupt (every 1ms)
**Handler:** main.c:491-494
**Action:** Increment HAL system tick counter (`HAL_IncTick()`)
**Schedule:** Continuous (1ms interrupt)
**Purpose:** Enable `HAL_Delay()` blocking delays

---

**PROCESS 3: UART Byte Reception (Event-Driven)**

**Trigger:** UART RX complete interrupt (asynchronous - when byte received)
**Handler:** main.c:59-162
**Action:**
- Store byte in ring buffer
- Search for FBus header (0x1E)
- Parse and validate message
- Execute state machine logic
- Re-enable UART interrupt

**Schedule:** Asynchronous (driven by phone transmissions)
**Purpose:** FBus protocol parsing automation

---

**PROCESS 4: UART Transmission Complete (Event-Driven)**

**Trigger:** UART TX complete interrupt (asynchronous - when transmission done)
**Handler:** main.c:164-187
**Action:**
- Check `initiate_format` flag
- If true, send format command (0x58)
- Update LED to fast blink

**Schedule:** Asynchronous (driven by outgoing messages)
**Purpose:** State-driven command sequencing

---

### 3.4 External Integrations (Automated)

**None** - No external APIs polled, no webhook listeners, no cloud sync.

---

## 4. Feature Count Summary

### 4.1 Total Feature Count

| Category | Count | Details |
|----------|-------|---------|
| **User-Facing Features** | 5 | 1 primary + 4 supporting |
| **API Endpoints** | 6 | FBus message types |
| **Background Jobs** | 0 | No scheduled jobs |
| **Background Processes** | 4 | Timer interrupts + UART interrupts |
| **CRUD Operations** | 0 | No database entities |
| **Grand Total** | 15 | Functional units |

### 4.2 Breakdown by Type

**Primary Functionality:**
1. User Area Formatting (main feature)

**Supporting Functionality:**
2. Visual Status Feedback
3. Service Mode Boot Trigger
4. FBus Protocol Communication
5. Error Detection & Handling

**Protocol Messages (6):**
6. Sync (0x55)
7. Handshake TX (0x15)
8. Handshake RX (0x15)
9. ACK (0x7F)
10. Format TX (0x58)
11. Format RX (0x58)

**Automated Processes (4):**
12. LED Status Update (TIM2)
13. System Tick Increment (TIM4)
14. UART RX Handling (USART3 RX)
15. UART TX Complete Handling (USART3 TX)

---

## 5. User Workflows

### 5.1 User Registration Flow

**Not applicable** - No user accounts, no registration.

### 5.2 User Login Flow

**Not applicable** - No authentication system.

### 5.3 Password Reset Flow

**Not applicable** - No passwords.

### 5.4 Profile Management Flow

**Not applicable** - No user profiles.

---

## 6. Primary User Actions

### 6.1 Top User Workflows

For embedded device, "user workflow" is the operational procedure:

**WORKFLOW 1: Repair Nokia Phone with WSOD**

**Priority:** Critical (only workflow)
**Frequency:** Once per repair
**Duration:** ~60 seconds
**Complexity:** Low (user perspective), Medium (firmware perspective)

**User Steps:**
```
1. Gather equipment
   ├─> WSODFix device (STM32 Blue Pill with firmware)
   ├─> UFS flashing cable (or DIY cable per schematic)
   ├─> Broken Nokia phone (N-Gage or N-Gage QD)
   └─> USB cable for power

2. Connect hardware
   ├─> Attach UFS cable to phone battery contacts
   │   └─> Insertion: Press against contacts, then down
   ├─> Connect cable RJ45 to WSODFix device
   └─> Plug USB cable into WSODFix (power on)

3. Observe LED status
   ├─> 0-10s:  LED blinks slowly (1s) → Device booting, service mode init
   ├─> 10-20s: LED blinks at 500ms → Handshaking with phone
   ├─> 20-70s: LED blinks fast (30ms) → Formatting user area
   └─> 70s+:   LED solid ON → Format complete (SUCCESS)

4. Disconnect hardware
   ├─> Remove USB power
   ├─> Disconnect RJ45 cable
   └─> Remove UFS cable from phone (reverse insertion process)

5. Test phone
   ├─> Power on phone normally
   ├─> Verify boot to Symbian OS home screen (no WSOD)
   └─> If still WSOD: Repeat from step 2 (may need multiple attempts)
```

**Error Handling:**
- **LED never blinks:** No power - check USB connection
- **LED stays solid from start:** Hardware error - check connections, try reset
- **LED blinks but never goes solid:** Format failed - retry operation
- **Phone still has WSOD after repair:** Hardware fault beyond user area corruption

**Success Rate:** 100% functional (per README.md) - if phone failure is user area corruption

---

### 6.2 Alternative Workflows

**WORKFLOW 2: Firmware Update (Development Only)**

**Priority:** Low (maintenance activity)
**Frequency:** Per firmware version release
**User:** Developer/technician with ST-Link hardware

**Steps:**
```
1. Connect ST-Link to WSODFix
   └─> SWD pins: SWDIO, SWCLK, GND, 3.3V

2. Build firmware
   └─> platformio run

3. Upload firmware
   └─> platformio run --target upload

4. Disconnect ST-Link

5. Test with phone (see Workflow 1)
```

**Not a runtime feature** - development procedure only.

---

## 7. CRUD Operations Mapping

### 7.1 Create Operations

**No persistent data** - Embedded firmware has no CREATE operations in database sense.

**Memory writes (volatile):**
- Ring buffer: Circular write of UART RX bytes (main.c:68)
- TX buffer: Overwrite with format command (main.c:169-181)
- State flags: Set `initiate_format`, `all_done` (main.c:141, 123)

**All operations are in-memory, ephemeral (lost on power cycle).**

### 7.2 Read Operations

**No persistent storage to read from.**

**Hardware register reads (via HAL):**
- UART data register: Read incoming FBus byte (interrupt-driven)
- GPIO input: None (all GPIOs configured as outputs)
- Timer counter: Read by HAL for timing

**Memory reads:**
- Ring buffer: Search for FBus header (main.c:70-77)
- FBus message: Extract from ring buffer (main.c:88-97)
- State flags: Check `all_done`, `initiate_format` (main.c:167, 473)

### 7.3 Update Operations

**Memory updates:**
- Ring buffer index: Increment with wraparound (main.c:156-159)
- Frame counter: Update from received message (main.c:126)
- Status LED: Change blink rate (main.c:183)
- TX buffer: Modify message type and payload (main.c:169-181)

**No UPDATE operations on persistent entities.**

### 7.4 Delete Operations

**No DELETE operations** - No file system, no database records to delete.

**Memory invalidation (closest analog):**
- Ring buffer: Overwrite processed header with 0x00 (main.c:151)
  - Not true deletion - just marking as processed

---

## 8. Business Rules

### 8.1 Pricing Calculations

**Not applicable** - No payment system, no pricing.

### 8.2 Discount Logic

**Not applicable** - No commerce features.

### 8.3 Permission Rules

**No user permissions** - Device operates automatically.

**Protocol-level "permissions":**
- Only process messages addressed to 0x10 (main.c:114)
- Only send messages from address 0x00 (main.c:217)

These are protocol identifiers, not security permissions.

### 8.4 Workflow States

**State Machine States:**

```
State 1: IDLE
├─> Trigger: Power on
├─> LED: 500ms blink
├─> Waiting for: FBus handshake response
└─> Next state: ENTERING_SERVICE_MODE (automatic)

State 2: ENTERING_SERVICE_MODE
├─> Trigger: service_mode_init() called
├─> LED: 1000ms blink
├─> Action: Send GPIO pulses to phone Vpp pin
├─> Duration: 17.4 seconds (10s wait + 2.4s pulses + 5s wait)
└─> Next state: HANDSHAKING (automatic)

State 3: HANDSHAKING
├─> Trigger: comm_init() called
├─> LED: 500ms blink
├─> Action: Send FBus handshake (0x15)
├─> Waiting for: Phone handshake response
└─> Next state: FORMATTING (on message 0x15 RX)

State 4: FORMATTING
├─> Trigger: initiate_format flag set to true
├─> LED: 30ms blink (fast)
├─> Action: Send format command (0x58)
├─> Waiting for: Phone format completion message
├─> Duration: 40-50 seconds (phone internal operation)
└─> Next state: DONE (on message 0x58 RX)

State 5: DONE
├─> Trigger: all_done flag set to true
├─> LED: Solid ON (no blink)
├─> Action: None (terminal state)
└─> Next state: None (requires power cycle to restart)

State 6: ERROR
├─> Trigger: Any HAL error (init failures, UART errors)
├─> LED: Solid ON (both LEDs)
├─> Action: Disable interrupts, infinite loop
└─> Next state: None (requires hardware reset)
```

**State Transition Rules:**
1. IDLE → ENTERING_SERVICE_MODE: Immediate (automatic in main())
2. ENTERING_SERVICE_MODE → HANDSHAKING: After GPIO pulse sequence
3. HANDSHAKING → FORMATTING: On FBus message 0x15 received
4. FORMATTING → DONE: On FBus message 0x58 received
5. Any → ERROR: On HAL function returning HAL_ERROR

**No user control over state transitions** - fully automated sequence.

### 8.5 Validation Rules

**FBus Message Validation (main.c:98-111):**

**Rule 1: Payload Size Bounds**
- **Constraint:** `1 <= payload_size <= 8`
- **Enforcement:** main.c:101
- **Action on violation:** Silent discard (no processing)

**Rule 2: CRC Checksum**
- **Constraint:** Even CRC = XOR of bytes 0,2,4,6,... ; Odd CRC = XOR of bytes 1,3,5,7,...
- **Enforcement:** main.c:107-111
- **Calculation:** main.c:230-254
- **Action on violation:** Silent discard (no processing)

**Rule 3: Destination Address**
- **Constraint:** `fbus_message[1] == 0x10` (message for us)
- **Enforcement:** main.c:114
- **Action on violation:** Silent ignore (process but don't act)

**Rule 4: Frame Header**
- **Constraint:** Message must start with `0x1E`
- **Enforcement:** main.c:72-77 (ring buffer search)
- **Action on violation:** No message extraction

**No input sanitization** - binary protocol with fixed structure.

### 8.6 Data Transformation Rules

**CRC Calculation (main.c:230-254):**
```
Input: FBus message buffer (16 bytes max)
Output: even_crc, odd_crc (2 bytes)

Algorithm:
1. Initialize even_crc = 0, odd_crc = 0
2. For each byte in header + payload:
   - If index is even: even_crc ^= byte
   - If index is odd:  odd_crc ^= byte
3. Optionally append CRC to buffer
```

**Frame Counter Adjustment (main.c:134):**
```
Input: Phone's frame counter (0x40-0x47)
Output: Our frame counter (0x00-0x07)

Algorithm: our_frame = phone_frame - 0x40

Purpose: Protocol requirement - response frame = request frame - 0x40
```

**Ring Buffer Wraparound (main.c:93-96, 156-159):**
```
Input: Ring buffer index (0-31)
Output: Next index (0-31)

Algorithm:
  index += 1
  if (index >= 32):
    index = 0

Purpose: Circular buffer for continuous UART stream
```

---

## 9. State Machines Documentation

**Primary State Machine:** Repair Operation Sequence

Already documented in section 8.4 (Workflow States).

**Additional State Machines:**

### 9.1 LED Blink State Machine

**States:** Based on `status_led` enum (main.c:20-27)

```
LED_IDLE (500ms):
├─> Blink rate: Toggle every 500ms
├─> When: Default state, waiting for events
└─> Transitions: Any state can set this

LED_ENTER_SERVICE_MODE (1000ms):
├─> Blink rate: Toggle every 1000ms
├─> When: During GPIO pulse sequence
└─> Transitions: Set in service_mode_init() (main.c:193)

LED_FORMATTING (30ms):
├─> Blink rate: Toggle every 30ms (very fast)
├─> When: Format command sent, waiting for completion
└─> Transitions: Set in HAL_UART_TxCpltCallback() (main.c:183)

LED_ALL_DONE (0ms):
├─> Blink rate: 0 = no toggle (solid ON)
├─> When: Format complete, success
└─> Transitions: Set by all_done flag (main.c:473-477)
```

**Update mechanism:** TIM2 interrupt checks `status_led` value and toggles LEDs at corresponding rate (main.c:482-487).

### 9.2 UART RX State Machine (Implicit)

**States:** Based on ring buffer processing

```
State: SEARCHING_FOR_HEADER
├─> Action: Scan ring buffer for 0x1E byte
├─> Transition: If found → EXTRACTING_MESSAGE
└─> Loop: Continue receiving bytes

State: EXTRACTING_MESSAGE
├─> Action: Copy 16 bytes from ring buffer (starting at header)
├─> Transition: → VALIDATING_MESSAGE
└─> Handle wraparound at buffer end

State: VALIDATING_MESSAGE
├─> Action: Check payload size (1-8 bytes)
├─> If invalid → SEARCHING_FOR_HEADER (discard)
├─> If valid → CHECKING_CRC
└─> Transition: Based on validation result

State: CHECKING_CRC
├─> Action: Calculate even/odd XOR, compare with message CRC
├─> If mismatch → SEARCHING_FOR_HEADER (discard)
├─> If match → PROCESSING_MESSAGE
└─> Transition: Based on CRC result

State: PROCESSING_MESSAGE
├─> Action: Check destination address, parse message type, execute logic
├─> Transition: → SEARCHING_FOR_HEADER (continue listening)
└─> Side effects: May set flags, send responses
```

**Trigger:** Each UART RX interrupt advances through states for newly received byte.

---

## 10. Feature Categorization

### 10.1 By Complexity

**Simple Features (1-2 files, basic logic):**
- Visual Status Feedback (LED control)
- Error Detection & Handling
- Service Mode Boot Trigger

**Medium Features (3-5 files, business logic):**
- FBus Protocol Communication (complex but single file)
- Automated Nokia Phone User Area Formatting (main feature)

**Complex Features (6+ files, integrations):**
- None

**Complexity Distribution:**
- Simple: 3 features (60%)
- Medium: 2 features (40%)
- Complex: 0 features (0%)

**Overall Project Complexity:** Medium-Low

**Rationale for classification:**
- Single file implementation limits structural complexity
- Protocol has state machine logic (medium)
- No external integrations reduce complexity
- Timing requirements add embedded complexity

### 10.2 By Priority (Testing Priority)

**Critical (app can't function without):**
1. ✅ **Automated User Area Formatting** - Core purpose
2. ✅ **FBus Protocol Communication** - Required for phone interaction
3. ✅ **Service Mode Boot Trigger** - Phone must be in service mode

**High Priority (important for functionality):**
4. ✅ **Visual Status Feedback** - Only user feedback mechanism
5. ✅ **Error Detection & Handling** - Prevents silent failures

**Medium Priority:**
- None

**Low Priority (optional, rarely used):**
- None

**Priority Distribution:**
- Critical: 3 features (60%)
- High: 2 features (40%)
- Medium: 0 features (0%)
- Low: 0 features (0%)

**Test Priority Recommendation:** Test all 5 features thoroughly - no low-priority features to defer.

### 10.3 By User Type

**Public/Anonymous Features:**
- None (no network access, no public interface)

**Authenticated User Features:**
- None (no user authentication)

**Admin/Privileged User Features:**
- None (no user roles)

**System/Background Features:**
- All 5 features are system-level (automated execution)

**User Type Distribution:**
- System: 5 features (100%)

**Note:** Embedded firmware has no user accounts - categorization by user type not meaningful.

---

## 11. Feature Dependencies

### 11.1 Feature Dependency Graph

```
┌────────────────────────────────────────────────────┐
│ Feature 1: Automated User Area Formatting         │
│ (Primary Feature)                                  │
└────┬──────────────┬──────────────┬─────────────────┘
     │              │              │
     │              │              └────────────┐
     │              │                           │
     v              v                           v
┌─────────────┐  ┌──────────────────────┐  ┌─────────────────┐
│ Feature 3:  │  │ Feature 4:           │  │ Feature 2:      │
│ Service     │  │ FBus Protocol        │  │ Visual Status   │
│ Mode Boot   │  │ Communication        │  │ Feedback        │
│ Trigger     │  └──────────────────────┘  └─────────────────┘
└─────────────┘             │                       │
     │                      │                       │
     │                      v                       │
     │              ┌──────────────────────┐        │
     │              │ Supporting:          │        │
     │              │ - UART Driver        │        │
     │              │ - CRC Calculator     │        │
     │              │ - Ring Buffer        │        │
     │              └──────────────────────┘        │
     │                                              │
     └──────────────────┬───────────────────────────┘
                        │
                        v
                ┌──────────────────────┐
                │ Feature 5:           │
                │ Error Detection      │
                │ & Handling           │
                └──────────────────────┘
                        │
                        v
                ┌──────────────────────┐
                │ Hardware Abstraction │
                │ Layer (STM32 HAL)    │
                └──────────────────────┘
```

### 11.2 Dependency Details

| Feature | Depends On | Depended On By |
|---------|-----------|----------------|
| **1. User Area Formatting** | Features 2, 3, 4 | None (top-level) |
| **2. Visual Status Feedback** | GPIO HAL, TIM2 HAL | Feature 1 |
| **3. Service Mode Boot** | GPIO HAL, TIM HAL (delays) | Feature 1 |
| **4. FBus Protocol** | UART HAL, CRC Calculator | Feature 1 |
| **5. Error Detection** | GPIO HAL | All features (error path) |

**Critical Path:** Features 3 → 4 → 1 (must execute in sequence)

**Can fail independently:**
- Feature 2 (LED) failure → User has no status feedback, but formatting may still work
- Feature 5 (Error detection) failure → Silent failures possible

**Cannot fail independently:**
- Feature 3 failure → Phone never enters service mode → Format impossible
- Feature 4 failure → No communication → Format impossible

### 11.3 Deprecated or Incomplete Features

**None identified.**

All features in codebase are active and complete.

**Potential future features (not implemented):**
- Debug UART output (no implementation)
- Multiple phone model support (only N-Gage/QD supported)
- User-configurable timing (all hardcoded)
- Flash-based logging (no persistent storage)

---

## 12. Feature Inventory Document

### 12.1 Complete Feature List

```
═══════════════════════════════════════════════════════════════════════
                    WSODFIX FEATURE INVENTORY
                         Version 1.0
═══════════════════════════════════════════════════════════════════════

PROJECT: WSODFix - Nokia Symbian Phone Repair Tool
PURPOSE: Format Nokia phone user area to fix White Screen of Death
TYPE: Embedded firmware (STM32F103C8)
TOTAL FEATURES: 5

───────────────────────────────────────────────────────────────────────
SECTION 1: USER-FACING FEATURES (System-Level Operations)
───────────────────────────────────────────────────────────────────────

FEATURE 1: Automated Nokia Phone User Area Formatting
  • Description: Format Nokia phone internal memory to restore WSOD
  • Priority: CRITICAL
  • Complexity: MEDIUM
  • Location: main.c (entire execution flow)
  • Dependencies: Features 2, 3, 4
  • User Action: Connect hardware + power on (automatic execution)
  • Duration: ~60 seconds
  • Success Indicator: LED solid ON
  • Test Status: Manual hardware testing only (no automated tests)

FEATURE 2: Visual Status Feedback via LED
  • Description: Real-time LED blink patterns indicate operation state
  • Priority: HIGH
  • Complexity: SIMPLE
  • Location: main.c:469-495
  • Dependencies: TIM2, GPIO
  • LED States:
    - 500ms blink: IDLE/HANDSHAKING
    - 1000ms blink: ENTERING SERVICE MODE
    - 30ms blink: FORMATTING
    - Solid ON: DONE/ERROR
  • Test Status: Manual observation

FEATURE 3: Service Mode Boot Trigger
  • Description: Force Nokia phone into service mode via GPIO pulses
  • Priority: CRITICAL
  • Complexity: SIMPLE
  • Location: main.c:189-206
  • Dependencies: GPIO HAL, TIM HAL
  • Timing: 987ms HIGH, 849ms LOW, 592ms HIGH
  • Test Status: Manual hardware testing

FEATURE 4: FBus Protocol Communication
  • Description: Bi-directional serial protocol for phone commands
  • Priority: CRITICAL
  • Complexity: MEDIUM
  • Location: main.c:59-228
  • Dependencies: UART HAL, CRC Calculator
  • Protocol: 115200 baud, 8N1, proprietary Nokia FBus
  • Messages: Sync, Handshake, ACK, Format
  • Test Status: Manual hardware testing

FEATURE 5: Error Detection and Handling
  • Description: Detect fatal errors, halt with visual indication
  • Priority: HIGH
  • Complexity: SIMPLE
  • Location: main.c:378-384
  • Dependencies: GPIO HAL
  • Error Response: LEDs solid ON, infinite loop
  • Test Status: No automated tests

───────────────────────────────────────────────────────────────────────
SECTION 2: API ENDPOINTS (FBus Protocol Messages)
───────────────────────────────────────────────────────────────────────

ENDPOINT 1: Synchronization (0x55)
  • Direction: TX only
  • Purpose: Clock sync with phone UART
  • Location: main.c:210
  • Format: 55 55 55 55 55 55 (6 bytes)
  • Status: ACTIVE

ENDPOINT 2: Handshake Request (0x15 TX)
  • Direction: TX
  • Purpose: Initiate communication session
  • Location: main.c:219-225
  • Format: [Header] [8-byte payload] [CRC]
  • Status: ACTIVE

ENDPOINT 3: Handshake Response (0x15 RX)
  • Direction: RX
  • Purpose: Receive phone auth data
  • Location: main.c:139-143
  • Format: [Header] [8-byte payload with frame#] [CRC]
  • Status: ACTIVE

ENDPOINT 4: Acknowledge (0x7F)
  • Direction: TX/RX
  • Purpose: Confirm message receipt
  • Location: main.c:119, 132-137
  • Format: [Header] [2-byte payload] [CRC]
  • Status: ACTIVE

ENDPOINT 5: Format Command (0x58 TX)
  • Direction: TX
  • Purpose: Instruct phone to format user area
  • Location: main.c:169-186
  • Format: [Header] [8-byte parameters] [CRC]
  • Status: ACTIVE

ENDPOINT 6: Format Completion (0x58 RX)
  • Direction: RX
  • Purpose: Phone confirms format finished
  • Location: main.c:122-124
  • Format: [Header] [8-byte completion data] [CRC]
  • Status: ACTIVE

───────────────────────────────────────────────────────────────────────
SECTION 3: BACKGROUND PROCESSES (Interrupt-Driven)
───────────────────────────────────────────────────────────────────────

PROCESS 1: LED Status Update
  • Trigger: TIM2 interrupt (1ms)
  • Handler: main.c:469-495
  • Action: Toggle LEDs based on status_led enum
  • Status: ACTIVE

PROCESS 2: System Tick Increment
  • Trigger: TIM4 interrupt (1ms)
  • Handler: main.c:491-494
  • Action: Increment HAL tick for delays
  • Status: ACTIVE

PROCESS 3: UART Byte Reception
  • Trigger: USART3 RX interrupt (async)
  • Handler: main.c:59-162
  • Action: Parse FBus messages, state machine logic
  • Status: ACTIVE

PROCESS 4: UART Transmission Complete
  • Trigger: USART3 TX interrupt (async)
  • Handler: main.c:164-187
  • Action: Send format command if flag set
  • Status: ACTIVE

───────────────────────────────────────────────────────────────────────
SECTION 4: CRUD OPERATIONS
───────────────────────────────────────────────────────────────────────

CREATE: None (no persistent storage)
READ: Ring buffer, hardware registers
UPDATE: In-memory state flags, TX buffer
DELETE: None (no persistent storage)

───────────────────────────────────────────────────────────────────────
SECTION 5: FEATURE STATISTICS
───────────────────────────────────────────────────────────────────────

Total Features: 5
├─> Critical Priority: 3 (60%)
├─> High Priority: 2 (40%)
├─> Medium Priority: 0 (0%)
└─> Low Priority: 0 (0%)

Total API Endpoints: 6 (FBus messages)
Total Background Processes: 4 (interrupts)
Total CRUD Operations: 0 (no database)

Complexity Distribution:
├─> Simple: 3 features (60%)
├─> Medium: 2 features (40%)
└─> Complex: 0 features (0%)

Test Coverage: 0% (manual hardware testing only)
Code Coverage: Unknown (no automated tests)

───────────────────────────────────────────────────────────────────────
SECTION 6: SUPPORTED DEVICES
───────────────────────────────────────────────────────────────────────

Tested Phones:
  • Nokia N-Gage (NEM-4)
  • Nokia N-Gage QD (RH-29)

Potentially Compatible:
  • Early Symbian OS Nokia phones with FBus support
  • Requires UFS flashing cable or equivalent

───────────────────────────────────────────────────────────────────────
END OF INVENTORY
───────────────────────────────────────────────────────────────────────
```

---

## 13. User Flow Diagrams

### 13.1 Primary Flow: Phone Repair Operation

```
┌─────────────────────────────────────────────────────────────────────┐
│                    PHONE REPAIR USER FLOW                           │
│                    (60-second process)                              │
└─────────────────────────────────────────────────────────────────────┘

┌──────────────┐
│ USER ACTION  │
│ Connect cable│
│ to phone     │
└──────┬───────┘
       │
       v
┌──────────────┐
│ USER ACTION  │
│ Connect      │
│ WSODFix      │
│ to cable     │
└──────┬───────┘
       │
       v
┌──────────────────┐
│ USER ACTION      │
│ Plug USB power   │◄─────┐
│ into WSODFix     │      │
└──────┬───────────┘      │
       │                  │
       v                  │
┌──────────────────────────────────┐
│ SYSTEM AUTOMATIC EXECUTION       │
│ (No user action required)        │
├──────────────────────────────────┤
│                                  │
│  ┌─────────────────────────┐    │
│  │ 0-10s                   │    │
│  │ LED: Slow blink (1s)    │    │
│  │ System initializing     │    │
│  │ Entering service mode   │    │
│  └─────────────────────────┘    │
│           │                      │
│           v                      │
│  ┌─────────────────────────┐    │
│  │ 10-20s                  │    │
│  │ LED: Medium blink (500ms│    │
│  │ FBus handshaking        │    │
│  │ Authenticating          │    │
│  └─────────────────────────┘    │
│           │                      │
│           v                      │
│  ┌─────────────────────────┐    │
│  │ 20-70s                  │    │
│  │ LED: Fast blink (30ms)  │    │
│  │ Formatting user area    │    │
│  │ [Phone internal process]│    │
│  └─────────────────────────┘    │
│           │                      │
│           v                      │
│  ┌─────────────────────────┐    │
│  │ 70s+                    │    │
│  │ LED: SOLID ON           │◄───┼──── SUCCESS
│  │ Format complete         │    │
│  └─────────────────────────┘    │
│                                  │
└──────────────────────────────────┘
       │
       v
┌──────────────┐
│ USER ACTION  │
│ Observe LED  │
│ (Solid ON =  │
│  success)    │
└──────┬───────┘
       │
       v
┌──────────────┐
│ USER ACTION  │
│ Disconnect   │
│ USB power    │
└──────┬───────┘
       │
       v
┌──────────────┐
│ USER ACTION  │
│ Remove cable │
│ from phone   │
└──────┬───────┘
       │
       v
┌──────────────────┐
│ USER ACTION      │
│ Power on phone   │
│ normally         │
└──────┬───────────┘
       │
       v
┌──────────────────────────────┐
│ VERIFICATION                 │
│ Does phone boot to home      │
│ screen? (No WSOD?)           │
└────┬─────────────────────┬───┘
     │ YES                 │ NO
     v                     v
┌─────────────┐      ┌──────────────┐
│ SUCCESS     │      │ RETRY        │
│ Phone fixed │      │ Repeat       │──┘
│ WSOD cleared│      │ procedure    │
└─────────────┘      └──────────────┘


ERROR FLOW:
──────────

┌──────────────────────────┐
│ LED stays solid from     │
│ power-on                 │
│ (No blinking)            │
└──────┬───────────────────┘
       │
       v
┌──────────────────────────┐
│ HARDWARE ERROR           │
│ • Check connections      │
│ • Try different USB port │
│ • Reset device           │
└──────────────────────────┘
```

### 13.2 Error Handling Flow

```
┌────────────────────────────────────────────────────┐
│              ERROR DETECTION FLOW                  │
└────────────────────────────────────────────────────┘

During any operation:
├─> HAL_Init() fails
├─> Clock config fails
├─> GPIO init fails
├─> UART init fails
└─> Timer init fails
      │
      v
┌─────────────────────────┐
│ error_handler()         │
│ [main.c:378-384]        │
├─────────────────────────┤
│ 1. Set PC13 = SET       │
│ 2. Set PB12 = SET       │
│ 3. Disable interrupts   │
│ 4. while(1) {}          │
└─────────────────────────┘
      │
      v
┌─────────────────────────┐
│ USER OBSERVES:          │
│ Both LEDs solid ON      │
│ (from power-on)         │
│ No blinking pattern     │
└─────────────────────────┘
      │
      v
┌─────────────────────────┐
│ USER ACTION:            │
│ 1. Check connections    │
│ 2. Power cycle device   │
│ 3. Try different USB    │
│ 4. Check phone cable    │
└─────────────────────────┘
```

---

## 14. Feature Priority Matrix

| Feature | Complexity | Priority | User Type | Test Priority | Files Affected | Test Status | Risk Level |
|---------|-----------|----------|-----------|---------------|----------------|-------------|------------|
| **1. User Area Formatting** | Medium | CRITICAL | System | P0 | main.c | Manual only | HIGH |
| **2. Visual Status Feedback** | Simple | HIGH | System | P1 | main.c:469-495 | Manual only | MEDIUM |
| **3. Service Mode Boot** | Simple | CRITICAL | System | P0 | main.c:189-206 | Manual only | HIGH |
| **4. FBus Protocol** | Medium | CRITICAL | System | P0 | main.c:59-228 | Manual only | HIGH |
| **5. Error Detection** | Simple | HIGH | System | P1 | main.c:378-384 | Manual only | MEDIUM |

**Test Priority Levels:**
- **P0 (Blocker):** Critical features - app cannot function without them
- **P1 (High):** Important features - should be tested thoroughly
- **P2 (Medium):** Nice-to-have features - test if time permits
- **P3 (Low):** Optional features - can defer to later releases

**Risk Level Assessment:**
- **HIGH:** Failure causes complete device failure or incorrect phone repair
- **MEDIUM:** Failure causes poor user experience but device may still work
- **LOW:** Failure has minimal impact

**Recommended Test Order:**
1. Service Mode Boot (Feature 3) - Must execute first
2. FBus Protocol (Feature 4) - Required for communication
3. User Area Formatting (Feature 1) - Main functionality
4. Visual Status Feedback (Feature 2) - User feedback
5. Error Detection (Feature 5) - Error handling

---

## 15. Gaps and Observations

### 15.1 Missing Features (Identified Needs)

**Not implemented but potentially useful:**

1. **Debug Output via UART1/UART2**
   - Would allow diagnostic logging during development
   - Could output FBus message contents for debugging
   - Would help identify protocol issues without logic analyzer

2. **Flash-Based Operation Logging**
   - Persist last operation status to flash memory
   - Could help diagnose intermittent failures
   - Would survive power cycles

3. **Configurable Timing Parameters**
   - Service mode pulse timing hardcoded (main.c:197-202)
   - Different phone models might need different timing
   - Could use flash storage for configuration

4. **Phone Model Detection**
   - Currently blind to which phone model connected
   - Could adapt behavior based on model
   - Would improve compatibility

5. **Watchdog Timer**
   - No IWDG (Independent Watchdog) implemented
   - Device could hang indefinitely on unforeseen errors
   - Watchdog would auto-reset on hang

6. **Format Verification**
   - No verification that format actually succeeded
   - Relies solely on phone's acknowledgment message
   - Could read phone memory to verify

### 15.2 Incomplete Features

**None identified** - All implemented features are complete.

### 15.3 Deprecated Features

**None** - No deprecated code paths or legacy features.

### 15.4 Feature Flags or Conditional Features

**None** - No `#ifdef` feature toggles, no runtime feature flags.

All code active in every build.

### 15.5 Hidden Admin Features

**None** - No secret key combinations, no hidden diagnostic modes.

---

## 16. Feature Documentation Quality

### 16.1 Documentation Status

| Feature | Code Comments | External Docs | Completeness |
|---------|---------------|---------------|--------------|
| User Area Formatting | Sparse | README.md (good) | 70% |
| Visual Status Feedback | Minimal | README.md (basic) | 50% |
| Service Mode Boot | Minimal | README.md (timing) | 60% |
| FBus Protocol | Minimal | README.md (excellent) | 80% |
| Error Detection | None | None | 20% |

**Overall Documentation Quality:** 56% (Medium)

**Strengths:**
- README.md has excellent FBus protocol specification
- Operating instructions clear for end users
- Hardware schematic well-documented

**Weaknesses:**
- Minimal inline code comments
- No function-level documentation
- No architecture diagrams in repository
- CRC algorithm undocumented in code

### 16.2 Documentation Recommendations

1. Add Doxygen-style function comments
2. Document service mode timing rationale
3. Add state machine diagram to README
4. Document error codes (LED patterns)
5. Create troubleshooting guide

---

## 17. Summary

### 17.1 Feature Inventory Highlights

- **5 functional features** (all system-level, no user interface)
- **6 protocol endpoints** (FBus message types)
- **4 background processes** (hardware interrupt handlers)
- **0% test coverage** (manual hardware testing only)
- **100% feature completion** (no incomplete or deprecated features)

### 17.2 Key Findings

✅ **Strengths:**
- Clear single-purpose design
- All features essential (no bloat)
- Well-defined state machine
- Good protocol documentation

❌ **Weaknesses:**
- No automated testing
- Sparse code comments
- No debug/diagnostic features
- Limited error recovery

⚠️ **Risks:**
- Service mode timing may not work on all phone models
- Silent protocol failures (invalid messages discarded)
- No verification of format success
- No watchdog protection against hangs

### 17.3 Test Planning Implications

**All 5 features are P0/P1 priority** - comprehensive testing required:
1. Unit tests for CRC calculation
2. Integration tests for FBus protocol parsing
3. Hardware-in-the-loop tests for full repair sequence
4. Timing validation for service mode pulses
5. Error condition testing (disconnect scenarios)

**Next Phase:** Quality & Security Assessment will identify specific test cases for each feature's failure modes.

---

**Phase 3 Completion Date:** 2026-01-21
**Next Phase:** [Phase 4: Quality & Security Assessment](04-quality-security.md)
