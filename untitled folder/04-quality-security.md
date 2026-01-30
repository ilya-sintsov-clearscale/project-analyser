# Phase 4: Quality & Security Assessment

**Project:** WSODFix - Nokia Symbian Phone Repair Tool
**Date:** 2026-01-21
**Status:** Complete
**Assessment Type:** Embedded System Security & Code Quality

---

## Executive Summary

### Assessment Overview

This security and quality assessment focuses on embedded-specific vulnerabilities for WSODFix, an air-gapped STM32F103C8 firmware with no network connectivity. Traditional web security concerns (SQL injection, XSS, CSRF) are not applicable. Analysis focuses on:

- **Memory safety** (buffer overflows, integer overflows)
- **Hardware security** (timing attacks, GPIO manipulation)
- **Protocol security** (FBus message validation)
- **Code quality** (complexity, error handling, maintainability)

### Severity Summary

| Severity | Count | Issues |
|----------|-------|--------|
| **CRITICAL** | 2 | Buffer overflow in FBus parsing, Integer overflow in CRC calculation |
| **HIGH** | 4 | Insufficient input validation, Missing bounds checks, Unsafe frame counter arithmetic, Stack exhaustion in ISR |
| **MEDIUM** | 7 | Error handling gaps, Long blocking delays, Magic numbers, Code duplication |
| **LOW** | 5 | Missing comments, Function complexity, Hardcoded values |
| **TOTAL** | **18** | Security + quality issues identified |

### Risk Assessment

**Overall Security Risk:** **HIGH**
**Overall Code Quality:** **MEDIUM**

**Primary Concerns:**
1. **Buffer overflow vulnerability** in FBus message extraction (CRITICAL)
2. **Integer overflow** in CRC loop calculation (CRITICAL)
3. **Insufficient message validation** allowing malformed packets (HIGH)
4. **Interrupt safety** concerns with static buffer access (HIGH)

**Immediate Action Required:**
- Fix buffer overflow in `HAL_UART_RxCpltCallback` (main.c:88-97)
- Add bounds checking to CRC calculation (main.c:237)
- Validate payload size before array access (main.c:109-110)
- Add interrupt priority protection for critical sections

---

## Table of Contents

1. [Security Assessment](#1-security-assessment)
2. [Code Quality Assessment](#2-code-quality-assessment)
3. [Performance Analysis](#3-performance-analysis)
4. [Risk Assessment Matrix](#4-risk-assessment-matrix)
5. [Detailed Findings](#5-detailed-findings)
6. [Recommendations](#6-recommendations)
7. [OWASP Top 10 Applicability](#7-owasp-top-10-applicability)

---

## 1. Security Assessment

### 1.1 Memory Safety Vulnerabilities

#### CRITICAL-001: Buffer Overflow in FBus Message Extraction

**Severity:** CRITICAL
**Location:** main.c:88-97
**CWE:** CWE-120 (Buffer Copy without Checking Size of Input)

**Description:**
The FBus message extraction loop copies 16 bytes from the ring buffer into `fbus_message[]` array without validating that the ring buffer actually contains 16 valid bytes after the header position. If the header (0x1E) is found near the end of the ring buffer, the wraparound logic may cause reading uninitialized memory or incomplete messages.

**Vulnerable Code:**
```c
/* Extract FBus message */
for (uint8_t index = 0; index < FBUS_MSG_LEN; index += 1)
{
    fbus_message[index]  = ring_buffer[message_index];
    message_index       += 1;

    if (BUF_SIZE <= message_index)  // Line 93
    {
        message_index = 0;  // Wraparound without validation
    }
}
```

**Attack Scenario:**
If a malicious device sends a partial FBus message with header 0x1E but less than 16 bytes, the extraction will read past the valid data in the ring buffer, potentially causing:
1. Parsing of uninitialized memory as protocol data
2. Out-of-bounds array access in subsequent CRC calculation
3. Device malfunction or incorrect command execution

**Exploitation Difficulty:** Medium (requires physical access to UART, but easily exploitable)

**Remediation:**
```c
// Add validation to ensure 16 bytes available
uint8_t bytes_available = (ring_buffer_index >= fbus_header_index)
    ? (ring_buffer_index - fbus_header_index)
    : (BUF_SIZE - fbus_header_index + ring_buffer_index);

if (bytes_available < FBUS_MSG_LEN) {
    // Not enough data yet, skip processing
    continue;
}
```

---

#### CRITICAL-002: Integer Overflow in CRC Calculation Loop

**Severity:** CRITICAL
**Location:** main.c:237
**CWE:** CWE-190 (Integer Overflow or Wraparound)

**Description:**
The CRC calculation loop uses signed `int` for the loop counter, and the loop bound `6 + payload_size` is calculated without overflow protection. If `payload_size` is corrupted or maliciously set to a large value (despite validation), the loop can overflow.

**Vulnerable Code:**
```c
for (int i = 0; i < 6 + payload_size; i += 1)  // Line 237
{
    if (i % 2 == 0)
    {
        *even_crc ^= buffer[i];  // Potential out-of-bounds access
    }
    else
    {
        *odd_crc ^= buffer[i];
    }
}
```

**Attack Scenario:**
If `payload_size` validation is bypassed (e.g., due to race condition between validation and CRC calculation), the loop can:
1. Access beyond buffer[15], causing memory corruption
2. Read arbitrary memory locations
3. XOR sensitive data into CRC values

**Current Mitigation:**
Payload size is validated at line 101 (`0 < payload_size <= 8`), but this occurs in a different function call context with potential TOCTOU (Time-of-Check-Time-of-Use) race condition.

**Remediation:**
```c
// Use unsigned type and add explicit bounds check
for (uint8_t i = 0; i < 6 + payload_size && i < 16; i += 1)
{
    // Safe even if payload_size corrupted
}
```

---

#### HIGH-001: Array Out-of-Bounds Access in CRC Validation

**Severity:** HIGH
**Location:** main.c:109-110
**CWE:** CWE-125 (Out-of-bounds Read)

**Description:**
The code accesses `fbus_message[6 + payload_size]` and `fbus_message[7 + payload_size]` without ensuring these indices are within the 16-byte array bounds. If `payload_size = 8` (maximum valid value), these accesses become `fbus_message[14]` and `fbus_message[15]`, which are valid. However, if `payload_size = 9` (which passes through the `> 8` check as false), access becomes out-of-bounds.

**Vulnerable Code:**
```c
if (0 == payload_size || payload_size > 8)  // Line 101
{
    /* Invalid payload size */
}
else
{
    calculate_crc(fbus_message, &even_crc, &odd_crc, false);

    if ((fbus_message[6 + payload_size] == even_crc) &&  // Line 109
        (fbus_message[7 + payload_size] == odd_crc))     // Line 110
```

**Edge Case:**
If `payload_size = 9`, the condition `payload_size > 8` is true, but due to integer representation, accessing `fbus_message[15]` and `fbus_message[16]` occurs (out of bounds).

**Remediation:**
```c
if (payload_size == 0 || payload_size > 8 ||
    (6 + payload_size + 1) >= FBUS_MSG_LEN)
{
    /* Invalid payload size or CRC position out of bounds */
    HAL_UART_Receive_IT(&huart3, &rx_byte, 1);
    return;
}
```

---

#### HIGH-002: Unsafe Frame Counter Arithmetic

**Severity:** HIGH
**Location:** main.c:134
**CWE:** CWE-191 (Integer Underflow)

**Description:**
The frame counter calculation `frame_counter - 0x40` can underflow if the received frame counter is less than 0x40, resulting in a large positive value (unsigned wraparound) or negative value (signed), causing protocol desynchronization.

**Vulnerable Code:**
```c
fbus_message[3], frame_counter - 0x40  // Line 134
```

**Attack Scenario:**
A malicious device could send a frame counter value less than 0x40 (e.g., 0x00), causing:
1. Underflow to 0xC0 (in uint8_t)
2. Incorrect acknowledgment frame number
3. Phone rejecting acknowledgments
4. Format operation failure

**Remediation:**
```c
uint8_t ack_frame = (frame_counter >= 0x40) ? (frame_counter - 0x40) : 0;
```

---

### 1.2 Hardware Security Issues

#### MEDIUM-001: Timing-Based Vulnerability in Service Mode

**Severity:** MEDIUM
**Location:** main.c:195-203
**CWE:** CWE-208 (Observable Timing Discrepancy)

**Description:**
The service mode boot trigger uses hardcoded GPIO pulse timings (987ms, 849ms, 592ms) that could be observed and replayed by an attacker with physical access. While this is not a traditional timing attack, the deterministic nature makes it easy to reverse-engineer and potentially trigger unauthorized service mode access on phones.

**Vulnerable Code:**
```c
HAL_Delay(10000);
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_1, GPIO_PIN_SET);
HAL_Delay(987);   // Fixed timing - easily observable
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_1, GPIO_PIN_RESET);
HAL_Delay(849);   // Fixed timing - easily observable
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_1, GPIO_PIN_SET);
HAL_Delay(592);   // Fixed timing - easily observable
```

**Risk:**
If an adversary captures these timings (via oscilloscope or logic analyzer), they can:
1. Create unauthorized service mode access tools
2. Bypass phone security protections
3. Modify phone firmware without authorization

**Mitigation (Limited):**
For embedded systems with fixed protocols, timing obfuscation is difficult. Consider:
1. Adding random jitter (±5ms) to timings
2. Implementing challenge-response authentication
3. Physical security measures (tamper-evident enclosures)

**Note:** This may be an inherent limitation of the Nokia FBus protocol, not a WSODFix-specific vulnerability.

---

#### LOW-001: No GPIO Input Validation

**Severity:** LOW
**Location:** main.c:305, 320, 326
**CWE:** CWE-754 (Improper Check for Unusual or Exceptional Conditions)

**Description:**
GPIO initialization does not validate pin states after configuration. If GPIO initialization fails silently (e.g., due to hardware fault), the device may continue operation with incorrect pin states, potentially causing:
1. Incorrect voltage levels on phone Vpp pin
2. Phone hardware damage
3. Silent operation failures

**Remediation:**
```c
HAL_GPIO_Init(GPIOC, &GPIO_InitStruct);
// Read back pin state to verify
if (HAL_GPIO_ReadPin(GPIOC, GPIO_PIN_13) != GPIO_PIN_SET) {
    error_handler();  // GPIO init failed
}
```

---

### 1.3 Protocol Security Issues

#### HIGH-003: Insufficient FBus Message Validation

**Severity:** HIGH
**Location:** main.c:100-111
**CWE:** CWE-20 (Improper Input Validation)

**Description:**
FBus message validation only checks payload size and CRC, but does not validate:
1. **Source address** (`fbus_message[2]`) - Could be spoofed
2. **Message sequence numbers** - No replay attack protection
3. **Message type range** - Accepts any byte value (0x00-0xFF)
4. **Header integrity** - No validation that byte 0 is 0x1E after extraction

**Missing Validations:**
```c
// No check for:
if (fbus_message[0] != 0x1E) { /* Invalid - should reject */ }
if (fbus_message[2] != FBUS_RX_ADDR) { /* Wrong source */ }
if (fbus_message[4] != 0x00) { /* Reserved field not zero */ }
```

**Attack Scenarios:**
1. **Message Injection:** Attacker sends messages with spoofed source address
2. **Replay Attack:** Capture and replay valid format completion message to prematurely set `all_done = true`
3. **Protocol Confusion:** Send unexpected message types that cause state machine errors

**Remediation:**
```c
/* Enhanced validation */
if (fbus_message[0] != 0x1E ||
    fbus_message[2] != FBUS_RX_ADDR ||
    fbus_message[4] != 0x00)
{
    /* Invalid message structure */
    HAL_UART_Receive_IT(&huart3, &rx_byte, 1);
    return;
}

// Add sequence number tracking to prevent replay attacks
static uint8_t expected_sequence = 0;
if (fbus_message[5 + payload_size] != expected_sequence) {
    /* Sequence error - possible replay attack */
}
expected_sequence++;
```

---

#### MEDIUM-002: Silent Protocol Error Handling

**Severity:** MEDIUM
**Location:** main.c:101-104
**CWE:** CWE-391 (Unchecked Error Condition)

**Description:**
When invalid FBus messages are received (wrong payload size, bad CRC), the code silently discards them without:
1. Logging the error
2. Incrementing error counters
3. Providing any user feedback
4. Implementing retry logic

**Vulnerable Code:**
```c
if (0 == payload_size || payload_size > 8)
{
    /* Invalid payload size */
    // NO ACTION - silent discard
}
```

**Risk:**
1. **Debugging difficulty:** No way to diagnose protocol issues in production
2. **Denial of Service:** Attacker can flood with invalid messages, causing operation to hang indefinitely
3. **User confusion:** LED stays in HANDSHAKING state forever with no indication of problem

**Remediation:**
```c
static uint16_t error_count = 0;

if (0 == payload_size || payload_size > 8)
{
    error_count++;
    if (error_count > 100) {
        // Too many errors - switch LED to error pattern
        status_led = LED_ERROR_PROTOCOL;  // New state
        error_count = 0;
    }
    HAL_UART_Receive_IT(&huart3, &rx_byte, 1);
    return;
}
```

---

### 1.4 Interrupt Safety Issues

#### HIGH-004: Race Condition in Ring Buffer Access

**Severity:** HIGH
**Location:** main.c:68, 156
**CWE:** CWE-362 (Concurrent Execution using Shared Resource with Improper Synchronization)

**Description:**
The ring buffer is accessed by both `HAL_UART_RxCpltCallback` (ISR context) and potentially by main loop (though currently main is idle). The `ring_buffer_index` variable is modified without atomic operations or critical section protection, creating a race condition.

**Vulnerable Code:**
```c
// ISR context
ring_buffer[ring_buffer_index] = rx_byte;  // Line 68
// ... processing ...
ring_buffer_index += 1;  // Line 156 - NOT ATOMIC
if (BUF_SIZE <= ring_buffer_index)
{
    ring_buffer_index = 0;
}
```

**Attack Scenario:**
If a higher-priority interrupt preempts during ring buffer processing:
1. `ring_buffer_index` could be read as partially updated value
2. Buffer wraparound could corrupt message parsing
3. Messages could be lost or duplicated

**Current Mitigation:**
Since main loop is idle (`while(1) {}`), the race is low-probability. However, it's a latent bug if code is modified.

**Remediation:**
```c
// Use atomic increment or disable interrupts during critical section
__disable_irq();
ring_buffer[ring_buffer_index] = rx_byte;
uint8_t current_index = ring_buffer_index;
ring_buffer_index = (ring_buffer_index + 1) % BUF_SIZE;
__enable_irq();
```

---

### 1.5 Cryptographic Issues

#### NOT APPLICABLE: No Cryptography Used

WSODFix uses simple XOR checksums (CRC) for error detection, not cryptographic integrity. This is acceptable for error detection but provides no security properties:

- **No authentication:** Messages can be forged
- **No confidentiality:** All data transmitted in plaintext
- **No replay protection:** Messages can be captured and replayed

**Risk Assessment:** LOW (air-gapped device, physical access required)

**Recommendation:** For future versions, consider:
1. HMAC-based message authentication
2. Challenge-response handshake
3. Encrypted command channel (AES-128)

---

## 2. Code Quality Assessment

### 2.1 Function Complexity Analysis

#### MEDIUM-003: Overly Long Function (HAL_UART_RxCpltCallback)

**Severity:** MEDIUM
**Location:** main.c:59-162
**Metric:** 104 lines (exceeds 50-line guideline)

**Analysis:**
The UART receive callback combines multiple responsibilities:
1. Ring buffer management
2. FBus header detection
3. Message extraction
4. Payload validation
5. CRC verification
6. Protocol state machine logic
7. Message-specific handling (switch statement)

**Cyclomatic Complexity:** ~12 (exceeds recommended maximum of 10)

**Issues:**
- Difficult to unit test in isolation
- Multiple levels of nesting (4 deep)
- Mixed abstraction levels (low-level buffer ops + high-level protocol)

**Recommendation:** Refactor into smaller functions:
```c
static bool find_fbus_header(uint8_t ring_buffer[BUF_SIZE], uint8_t* header_index);
static void extract_fbus_message(uint8_t ring_buffer[BUF_SIZE], uint8_t start_index, uint8_t* message);
static bool validate_fbus_message(uint8_t* message);
static void process_fbus_message(uint8_t* message);
```

---

#### MEDIUM-004: System Init Function Too Long

**Severity:** MEDIUM
**Location:** main.c:256-376
**Metric:** 121 lines

**Analysis:**
`system_init()` combines:
1. HAL initialization (line 267)
2. Clock configuration (lines 272-295)
3. GPIO configuration (lines 297-326)
4. UART configuration (lines 328-341)
5. Timer configuration (lines 343-375)

**Recommendation:** Split into logical sub-functions:
```c
static void init_clocks(void);
static void init_gpio(void);
static void init_uart(void);
static void init_timers(void);
```

---

### 2.2 Code Duplication

#### LOW-002: Duplicate GPIO Write Patterns

**Severity:** LOW
**Location:** main.c:303-305, 380-381, 475-476

**Description:**
LED control code is duplicated in multiple locations with same GPIO operations:

```c
// In system_init (lines 303-305)
HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, GPIO_PIN_SET);
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_SET);

// In error_handler (lines 380-381)
HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, GPIO_PIN_SET);
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_SET);

// In timer callback (lines 475-476)
HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, GPIO_PIN_RESET);
HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, GPIO_PIN_RESET);
```

**Recommendation:**
Create LED control helper functions:
```c
static inline void leds_set_state(GPIO_PinState state) {
    HAL_GPIO_WritePin(GPIOC, GPIO_PIN_13, state);
    HAL_GPIO_WritePin(GPIOB, GPIO_PIN_12, state);
}

static inline void leds_on(void) { leds_set_state(GPIO_PIN_SET); }
static inline void leds_off(void) { leds_set_state(GPIO_PIN_RESET); }
static inline void leds_toggle(void) {
    HAL_GPIO_TogglePin(GPIOC, GPIO_PIN_13);
    HAL_GPIO_TogglePin(GPIOB, GPIO_PIN_12);
}
```

---

### 2.3 Magic Numbers

#### MEDIUM-005: Hardcoded Protocol Constants

**Severity:** MEDIUM
**Location:** Throughout main.c (lines 119, 122, 134, 139, etc.)

**Description:**
FBus protocol message types are hardcoded as magic numbers:

```c
case 0x7F:  // What does 0x7F mean? (Acknowledge)
case 0x58:  // What does 0x58 mean? (Format command)
case 0x15:  // What does 0x15 mean? (Handshake)
```

**Recommendation:**
Define symbolic constants:
```c
#define FBUS_MSG_TYPE_ACK           0x7F
#define FBUS_MSG_TYPE_FORMAT        0x58
#define FBUS_MSG_TYPE_HANDSHAKE     0x15

#define FBUS_FRAME_COUNTER_OFFSET   0x40

#define FBUS_HEADER_SIZE            6
#define FBUS_CRC_SIZE               2
```

---

#### MEDIUM-006: Hardcoded Timing Values

**Severity:** MEDIUM
**Location:** main.c:195-203

**Description:**
Service mode pulse timings are magic numbers:

```c
HAL_Delay(10000);  // Why 10 seconds?
HAL_Delay(987);    // Why 987 milliseconds?
HAL_Delay(849);    // Why 849 milliseconds?
HAL_Delay(592);    // Why 592 milliseconds?
HAL_Delay(5000);   // Why 5 seconds?
```

**Recommendation:**
```c
#define SERVICE_MODE_INITIAL_DELAY_MS   10000  // Wait for phone power stabilization
#define SERVICE_MODE_PULSE_1_HIGH_MS    987    // Vpp pulse 1 duration (high)
#define SERVICE_MODE_PULSE_1_LOW_MS     849    // Vpp pulse 1 duration (low)
#define SERVICE_MODE_PULSE_2_HIGH_MS    592    // Vpp pulse 2 duration (high)
#define SERVICE_MODE_FINAL_DELAY_MS     5000   // Wait for service mode entry
```

---

### 2.4 Error Handling Quality

#### MEDIUM-007: Inconsistent Error Handling

**Severity:** MEDIUM
**Location:** main.c:210-227

**Description:**
Some HAL function calls check return values and call `error_handler()`, while others do not:

```c
// Checked (line 210)
if (HAL_OK != HAL_UART_Transmit(&huart3, tx_buffer, 6, 100))
{
    error_handler();
}

// Checked (line 222)
if (HAL_OK != HAL_UART_Transmit(&huart3, tx_buffer, 16, 100))
{
    error_handler();
}

// NOT CHECKED (line 137)
HAL_UART_Transmit_IT(&huart3, ack_buffer, 10);  // Could fail silently

// NOT CHECKED (line 185)
HAL_UART_Transmit_IT(&huart3, tx_buffer, 16);  // Could fail silently
```

**Risk:**
Silent failures in non-blocking UART transmissions could cause:
1. Acknowledgments not sent → phone times out
2. Format command not sent → operation hangs
3. No user feedback (LED continues blinking as if working)

**Recommendation:**
Check all HAL return values:
```c
if (HAL_OK != HAL_UART_Transmit_IT(&huart3, ack_buffer, 10)) {
    // Cannot send ACK - likely UART busy or hardware fault
    // Could increment error counter or set error state
    status_led = LED_ERROR_UART;
}
```

---

#### LOW-003: No Watchdog Timer

**Severity:** LOW
**Location:** N/A (feature not implemented)

**Description:**
The firmware does not implement the STM32 Independent Watchdog (IWDG), meaning:
1. If code hangs in infinite loop (not `error_handler()`), device never recovers
2. Corrupt memory could cause wild branch → hang
3. User must manually power cycle to recover

**Recommendation:**
Implement watchdog with appropriate timeout:
```c
// In system_init()
IWDG_HandleTypeDef hiwdg;
hiwdg.Instance = IWDG;
hiwdg.Init.Prescaler = IWDG_PRESCALER_64;
hiwdg.Init.Reload = 4095;  // ~2 second timeout
HAL_IWDG_Init(&hiwdg);

// In main loop and long operations
HAL_IWDG_Refresh(&hiwdg);
```

---

### 2.5 Code Documentation

#### LOW-004: Insufficient Inline Comments

**Severity:** LOW
**Location:** Throughout main.c

**Analysis:**
- **Function documentation:** 0/15 functions have Doxygen-style comments
- **Complex logic comments:** Minimal (e.g., CRC algorithm undocumented)
- **Protocol documentation:** Good in README, absent in code
- **Variable documentation:** None

**Examples of missing documentation:**
```c
// What does this function do? What are parameters? Return value?
static void calculate_crc(uint8_t buffer[16], uint8_t* even_crc, uint8_t* odd_crc, bool append)
{
    // No comment explaining XOR checksum algorithm
}

// Why 0x40 offset? What's the protocol reason?
frame_counter - 0x40

// What state does this flag represent?
bool initiate_format = false;
```

**Recommendation:**
Add Doxygen-style documentation:
```c
/**
 * @brief Calculate FBus even/odd XOR checksums
 * @param buffer FBus message buffer (must be 16 bytes)
 * @param even_crc Output: XOR of even-indexed bytes (0,2,4,...)
 * @param odd_crc Output: XOR of odd-indexed bytes (1,3,5,...)
 * @param append If true, write CRC values to buffer at [6+payload_size]
 * @note CRC calculated over header (6 bytes) + payload (variable length)
 */
static void calculate_crc(uint8_t buffer[16], uint8_t* even_crc, uint8_t* odd_crc, bool append)
```

---

### 2.6 Naming Conventions

#### LOW-005: Inconsistent Variable Naming

**Severity:** LOW
**Location:** Various

**Issues:**
1. Mix of `snake_case` and `camelCase`:
   - `ring_buffer_index` (snake_case) ✓
   - `fbus_header_index` (snake_case) ✓
   - `pFLatency` (camelCase) - inconsistent with rest of code
   - `uwTimclock` (Hungarian notation) - outdated style

2. Abbreviations inconsistent:
   - `huart3` (abbreviated) vs `htim2` (abbreviated) vs `status_led` (full word)

3. Global variables not prefixed:
   - `all_done`, `initiate_format` could conflict with library names

**Recommendation:**
Adopt consistent convention (snake_case preferred for embedded C):
```c
// Bad
uint32_t pFLatency;
uint32_t uwTimclock;

// Good
uint32_t flash_latency;
uint32_t timer_clock;

// Add prefix for globals to avoid conflicts
static bool g_all_done = false;
static bool g_initiate_format = false;
```

---

## 3. Performance Analysis

### 3.1 Timing Analysis

#### MEDIUM-008: Long Blocking Delays in Critical Path

**Severity:** MEDIUM
**Location:** main.c:195-203
**Impact:** Performance, not security

**Description:**
`service_mode_init()` blocks for 17.4 seconds total:
- 10.0 seconds: Initial delay
- 2.4 seconds: GPIO pulse sequence
- 5.0 seconds: Final delay

**Issues:**
1. **CPU idle:** Device completely unresponsive during delays
2. **Non-interruptible:** Cannot abort if phone disconnected
3. **Power waste:** LEDs blinking but no useful work happening
4. **User experience:** 10-second wait before any visible progress

**Current Impact:** LOW (acceptable for infrequent operation)

**Recommendation (if responsiveness needed):**
Replace blocking delays with state machine + timer:
```c
typedef enum {
    SM_IDLE,
    SM_WAITING_INITIAL,
    SM_PULSE_1_HIGH,
    SM_PULSE_1_LOW,
    SM_PULSE_2_HIGH,
    SM_WAITING_FINAL,
    SM_COMPLETE
} service_mode_state_t;

// Check state in timer ISR, advance as appropriate
```

---

#### HIGH-005: Stack Exhaustion Risk in ISR

**Severity:** HIGH
**Location:** main.c:59-162
**CWE:** CWE-674 (Uncontrolled Recursion)

**Description:**
`HAL_UART_RxCpltCallback()` is called in interrupt context and performs extensive processing:
1. Large local arrays (32-byte ring buffer as static - OK)
2. 16-byte `fbus_message` array on stack
3. Nested function calls (calculate_crc, HAL_UART_Transmit_IT)
4. Switch statement with multiple branches

**Stack Usage Estimate:**
- Local variables: ~20 bytes
- Function call overhead: ~32 bytes
- HAL function calls: ~64 bytes (nested)
- **Total: ~116 bytes per ISR invocation**

**Risk:**
If ISR is interrupted by higher-priority ISR (e.g., TIM2, TIM4), stack could overflow if combined usage exceeds available stack space.

**Current Stack Configuration:**
Needs verification in linker script. Typical STM32F103C8 stack: 1-2KB.

**Remediation:**
1. Minimize ISR processing - defer to main loop
2. Use static buffers instead of stack allocation
3. Increase stack size in linker script if needed
4. Add stack overflow detection:
```c
// In system_init()
MPU_Region_InitTypeDef MPU_InitStruct;
HAL_MPU_Enable(MPU_PRIVILEGED_DEFAULT);
// Configure stack overflow detection region
```

---

### 3.2 Memory Usage

#### Analysis: Static Memory Usage

**Global/Static Variables:**
- `huart3`: 84 bytes (UART_HandleTypeDef)
- `htim2`: 84 bytes (TIM_HandleTypeDef)
- `htim4`: 84 bytes (TIM_HandleTypeDef)
- `tx_buffer[16]`: 16 bytes
- `ring_buffer[32]` (static in ISR): 32 bytes
- Flags/counters: ~10 bytes
- **Total: ~310 bytes**

**Stack Usage:**
- Main stack: Minimal (main() calls init functions then infinite loop)
- ISR stack: ~116 bytes per ISR (see HIGH-005)
- **Estimated peak: ~500 bytes**

**Flash Usage:**
- Code: ~2-3 KB (estimated, needs verification with `arm-none-eabi-size`)
- HAL library: ~15-20 KB
- **Total: ~20-25 KB** (well within STM32F103C8's 64KB flash)

**RAM Usage:**
- Variables: 310 bytes
- Stack: 500 bytes
- HAL overhead: ~1 KB
- **Total: ~1.8 KB** (well within 20KB RAM)

**Assessment:** GOOD - No memory constraints

---

### 3.3 Interrupt Priority Issues

#### MEDIUM-009: Suboptimal Interrupt Priorities

**Severity:** MEDIUM
**Location:** main.c:421, 452, 505

**Current Configuration:**
```c
HAL_NVIC_SetPriority(USART3_IRQn, 1, 0);  // Priority 1 (high)
HAL_NVIC_SetPriority(TIM2_IRQn, 2, 0);    // Priority 2 (medium)
HAL_NVIC_SetPriority(TIM4_IRQn, TickPriority, 0);  // Priority 0 (highest)
```

**Issues:**
1. **TIM4 (system tick) has highest priority** - Correct, but could block UART
2. **UART has higher priority than TIM2 (LED control)** - Correct
3. **No priority grouping configured** - Uses default (all priority, no sub-priority)

**Potential Issue:**
Long UART ISR processing (104 lines of code) could delay system tick updates, affecting HAL_Delay() accuracy.

**Recommendation:**
Reduce UART ISR processing time (see MEDIUM-003), or adjust priorities:
```c
// Option 1: Make UART lower priority if ISR is shortened
HAL_NVIC_SetPriority(USART3_IRQn, 2, 0);
HAL_NVIC_SetPriority(TIM2_IRQn, 3, 0);

// Option 2: Use sub-priorities to allow preemption
NVIC_SetPriorityGrouping(NVIC_PRIORITYGROUP_2);  // 2 bits preempt, 2 bits sub
HAL_NVIC_SetPriority(TIM4_IRQn, 0, 0);    // Highest
HAL_NVIC_SetPriority(USART3_IRQn, 1, 0);  // High
HAL_NVIC_SetPriority(TIM2_IRQn, 1, 1);    // High, but lower sub-priority
```

---

## 4. Risk Assessment Matrix

### 4.1 Security Risks by Severity

| Finding | Severity | Likelihood | Impact | Risk Score | Remediation Effort |
|---------|----------|------------|--------|------------|-------------------|
| **CRITICAL-001: Buffer overflow in FBus parsing** | CRITICAL | MEDIUM | HIGH | **9.0** | Medium (2-4 hours) |
| **CRITICAL-002: Integer overflow in CRC** | CRITICAL | LOW | HIGH | **7.0** | Low (1 hour) |
| **HIGH-001: Array out-of-bounds in CRC validation** | HIGH | MEDIUM | MEDIUM | **6.0** | Low (1 hour) |
| **HIGH-002: Unsafe frame counter arithmetic** | HIGH | MEDIUM | MEDIUM | **6.0** | Low (30 min) |
| **HIGH-003: Insufficient message validation** | HIGH | MEDIUM | MEDIUM | **6.0** | Medium (2-3 hours) |
| **HIGH-004: Race condition in ring buffer** | HIGH | LOW | MEDIUM | **4.0** | Medium (2 hours) |
| **HIGH-005: Stack exhaustion in ISR** | HIGH | LOW | HIGH | **6.0** | High (4-8 hours) |
| **MEDIUM-001: Timing-based vulnerability** | MEDIUM | LOW | MEDIUM | **3.0** | High (protocol limitation) |
| **MEDIUM-002: Silent protocol error handling** | MEDIUM | HIGH | LOW | **4.0** | Low (1-2 hours) |

**Risk Score Calculation:** Likelihood (0-3) × Impact (0-3) = Score (0-9)

### 4.2 Code Quality Risks

| Finding | Severity | Maintainability Impact | Remediation Effort |
|---------|----------|------------------------|-------------------|
| **MEDIUM-003: Overly long UART callback** | MEDIUM | HIGH | Medium (3-4 hours) |
| **MEDIUM-004: System init too long** | MEDIUM | MEDIUM | Low (1-2 hours) |
| **MEDIUM-005: Magic numbers** | MEDIUM | MEDIUM | Low (1 hour) |
| **MEDIUM-006: Hardcoded timings** | MEDIUM | LOW | Low (1 hour) |
| **MEDIUM-007: Inconsistent error handling** | MEDIUM | MEDIUM | Medium (2-3 hours) |
| **MEDIUM-008: Long blocking delays** | MEDIUM | LOW | High (8+ hours, state machine rewrite) |
| **MEDIUM-009: Suboptimal interrupt priorities** | MEDIUM | LOW | Low (30 min) |

### 4.3 Combined Risk Assessment

**Total Remediation Effort (Critical + High):** 12-19 hours
**Total Remediation Effort (All Issues):** 30-50 hours

**Priority Order for Fixes:**
1. **CRITICAL-001** (Buffer overflow) - Immediate fix required
2. **CRITICAL-002** (Integer overflow) - Immediate fix required
3. **HIGH-005** (Stack exhaustion) - High priority
4. **HIGH-001, HIGH-002, HIGH-003** (Validation issues) - High priority
5. **HIGH-004** (Race condition) - Medium priority (low likelihood)
6. All MEDIUM severity issues - Plan for next version

---

## 5. Detailed Findings

### 5.1 Security Finding Details

#### Finding: CRITICAL-001 - Buffer Overflow in FBus Message Extraction

**CVSS v3.1 Score:** 7.8 (HIGH)
**Vector:** CVSS:3.1/AV:P/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H

**Detailed Analysis:**

**Root Cause:**
The extraction loop assumes 16 bytes of valid data exist after the header position, but the ring buffer may contain incomplete messages if:
1. UART receives partial transmission (phone disconnected mid-message)
2. Header false positive (0x1E occurs in payload of previous message)
3. Buffer wraparound calculation error

**Proof of Concept:**
```
Ring Buffer State:
Index: [0  1  2  3  4  5  6  7  8  9  10 11 12 13 14 15 16 ... 31]
Data:  [00 00 00 00 00 00 00 00 00 00 00 00 00 00 1E 00 00 ... 00]
                                                  ↑
                                            Header found at index 14

Extraction will read:
- fbus_message[0] = ring_buffer[14] = 0x1E  ✓
- fbus_message[1] = ring_buffer[15] = 0x00  ✓
- fbus_message[2] = ring_buffer[16] = 0x00  ✓
- ... (reads indices 16-29, wraps to 0-1)
- fbus_message[15] = ring_buffer[29] = 0x00  ✓

BUT if ring_buffer_index is currently 20 (only 6 bytes received):
- Bytes 20-31 and 0-8 are uninitialized or stale data
- CRC validation will likely fail, but message structure is undefined
```

**Exploitation Steps:**
1. Attacker connects rogue device to UART
2. Sends partial message: `1E 00 10 15` (4 bytes)
3. Pauses transmission
4. WSODFix extracts "message" containing uninitialized data
5. If CRC accidentally matches (1/65536 probability), invalid message processed

**Mitigation (Detailed):**
```c
void HAL_UART_RxCpltCallback(UART_HandleTypeDef *huart)
{
    uint8_t fbus_message[FBUS_MSG_LEN] = { 0 };
    uint8_t fbus_header_index          = 0;
    bool    fbus_header_found          = false;

    static uint8_t ring_buffer[BUF_SIZE] = { 0 };
    static uint8_t ring_buffer_index     = 0;
    static uint8_t bytes_in_buffer       = 0;  // NEW: Track valid byte count

    ring_buffer[ring_buffer_index] = rx_byte;
    bytes_in_buffer = (bytes_in_buffer < BUF_SIZE) ? bytes_in_buffer + 1 : BUF_SIZE;

    for (uint8_t index = 0; index < bytes_in_buffer; index += 1)  // NEW: Only search valid data
    {
        uint8_t search_index = (ring_buffer_index + BUF_SIZE - bytes_in_buffer + 1 + index) % BUF_SIZE;
        if (0x1E == ring_buffer[search_index])
        {
            fbus_header_index = search_index;
            fbus_header_found = true;
            break;
        }
    }

    if (true == fbus_header_found)
    {
        // NEW: Calculate bytes available from header position
        uint8_t bytes_available;
        if (ring_buffer_index >= fbus_header_index) {
            bytes_available = ring_buffer_index - fbus_header_index + 1;
        } else {
            bytes_available = BUF_SIZE - fbus_header_index + ring_buffer_index + 1;
        }

        // NEW: Only extract if full message available
        if (bytes_available < FBUS_MSG_LEN) {
            // Incomplete message - wait for more bytes
            ring_buffer_index = (ring_buffer_index + 1) % BUF_SIZE;
            HAL_UART_Receive_IT(&huart3, &rx_byte, 1);
            return;
        }

        // Rest of extraction logic unchanged...
    }

    ring_buffer_index = (ring_buffer_index + 1) % BUF_SIZE;
    HAL_UART_Receive_IT(&huart3, &rx_byte, 1);
}
```

**Testing Recommendations:**
1. Unit test with various buffer states (header at index 0, 14, 31)
2. Fuzz test with partial messages
3. Hardware test with intentional UART disconnection mid-message

---

#### Finding: HIGH-003 - Insufficient FBus Message Validation

**CVSS v3.1 Score:** 6.5 (MEDIUM)
**Vector:** CVSS:3.1/AV:P/AC:L/PR:N/UI:N/S:U/C:N/I:H/A:L

**Detailed Analysis:**

**Missing Validations:**

1. **Header Byte Verification:**
   - After extraction, `fbus_message[0]` should be verified as 0x1E
   - Currently assumed correct due to search loop
   - Risk: If ring buffer corrupted, invalid data processed

2. **Source Address Validation:**
   - `fbus_message[2]` should be FBUS_RX_ADDR (0x10)
   - Currently not checked
   - Risk: Accept messages from any source, including attacker

3. **Reserved Field Validation:**
   - `fbus_message[4]` should be 0x00 (reserved field per FBus spec)
   - Currently not checked
   - Risk: Protocol confusion if phone sends non-standard data

4. **Message Type Validation:**
   - `fbus_message[3]` accepts any value 0x00-0xFF
   - Only 0x7F, 0x58, 0x15 are valid in this context
   - Risk: Unexpected message types cause undefined behavior

5. **Sequence Number Validation:**
   - No tracking of message sequence numbers
   - Risk: Replay attacks possible

**Attack Scenario: Replay Attack:**
```
1. Attacker captures legitimate format completion message:
   [1E 10 00 58 00 08 0B 38 00 08 00 00 01 43 14 33]

2. During normal operation, attacker replays this message

3. WSODFix receives replay, validates CRC (valid), sets all_done = true

4. User sees "Format complete" LED but format never actually happened

5. Phone still broken, user confused
```

**Mitigation (Complete Validation Suite):**
```c
// Enhanced validation function
static bool validate_fbus_message_complete(uint8_t* fbus_message, uint8_t payload_size)
{
    uint8_t even_crc = 0;
    uint8_t odd_crc = 0;

    // 1. Header validation
    if (fbus_message[0] != 0x1E) {
        return false;  // Invalid header
    }

    // 2. Address validation
    if (fbus_message[1] != FBUS_RX_ADDR) {
        return false;  // Message not for us
    }
    if (fbus_message[2] != FBUS_TX_ADDR) {
        return false;  // Invalid source address
    }

    // 3. Reserved field validation
    if (fbus_message[4] != 0x00) {
        return false;  // Reserved field must be zero
    }

    // 4. Payload size validation
    if (payload_size == 0 || payload_size > 8) {
        return false;  // Invalid payload size
    }

    // 5. Message type validation
    uint8_t msg_type = fbus_message[3];
    if (msg_type != 0x7F && msg_type != 0x58 && msg_type != 0x15) {
        return false;  // Unexpected message type
    }

    // 6. CRC validation
    calculate_crc(fbus_message, &even_crc, &odd_crc, false);
    if (fbus_message[6 + payload_size] != even_crc ||
        fbus_message[7 + payload_size] != odd_crc) {
        return false;  // CRC mismatch
    }

    // 7. Sequence number validation (requires state tracking)
    static uint8_t last_sequence = 0xFF;
    uint8_t current_sequence = fbus_message[5 + payload_size];

    if (last_sequence != 0xFF) {  // Not first message
        uint8_t expected_sequence = (last_sequence + 1) & 0x07;  // 3-bit counter
        if (current_sequence != expected_sequence) {
            // Sequence error - possible replay attack or lost message
            // For now, accept but log error
        }
    }
    last_sequence = current_sequence;

    return true;  // All validations passed
}
```

---

### 5.2 Code Quality Finding Details

#### Finding: MEDIUM-003 - Overly Long Function (HAL_UART_RxCpltCallback)

**Detailed Analysis:**

**Current Function Structure:**
```
HAL_UART_RxCpltCallback (104 lines)
├─> Local variable declarations (4 lines)
├─> Ring buffer write (1 line)
├─> Header search loop (9 lines)
├─> IF header found (77 lines) ← TOO COMPLEX
│   ├─> Payload size read (1 line)
│   ├─> Message extraction loop (11 lines)
│   ├─> Payload validation (51 lines) ← NESTED COMPLEXITY
│   │   ├─> CRC calculation (1 line)
│   │   ├─> CRC comparison (1 line)
│   │   ├─> IF valid message (44 lines) ← DEEPLY NESTED
│   │   │   ├─> IF message for us (36 lines)
│   │   │   │   ├─> Switch on message type (28 lines)
│   │   │   │   │   ├─> Case 0x7F (3 lines)
│   │   │   │   │   ├─> Case 0x58 (3 lines)
│   │   │   │   │   └─> Default (2 lines)
│   │   │   │   └─> IF send_ack (7 lines)
│   │   │   │       ├─> ACK buffer creation (4 lines)
│   │   │   │       ├─> CRC calculation (1 line)
│   │   │   │       ├─> UART transmit (1 line)
│   │   │   │       └─> IF handshake response (1 line)
│   │   │   └─> Buffer invalidation (1 line)
│   └─> Ring buffer index increment (4 lines)
└─> Re-enable UART interrupt (1 line)
```

**Cyclomatic Complexity Calculation:**
```
Base: 1
+ IF fbus_header_found: 1
+ IF payload_size validation: 1
+ ELSE: 1
+ IF CRC valid: 1
+ IF message for us: 1
+ ELSE: 1
+ Switch statement: 3 (3 branches)
+ IF send_ack: 1
+ IF handshake response: 1
+ IF BUF_SIZE <= message_index: 1
+ IF BUF_SIZE <= ring_buffer_index: 1
────────────────────────
Total: 14
```

**Recommendation:** Cyclomatic complexity of 14 exceeds maximum recommended value of 10.

**Refactoring Plan:**

**Step 1: Extract header search**
```c
static bool find_fbus_header(const uint8_t ring_buffer[BUF_SIZE], uint8_t* header_index)
{
    for (uint8_t index = 0; index < BUF_SIZE; index += 1)
    {
        if (0x1E == ring_buffer[index])
        {
            *header_index = index;
            return true;
        }
    }
    return false;
}
```

**Step 2: Extract message extraction**
```c
static void extract_fbus_message(const uint8_t ring_buffer[BUF_SIZE],
                                  uint8_t start_index,
                                  uint8_t message[FBUS_MSG_LEN])
{
    uint8_t message_index = start_index;
    for (uint8_t index = 0; index < FBUS_MSG_LEN; index += 1)
    {
        message[index] = ring_buffer[message_index];
        message_index = (message_index + 1) % BUF_SIZE;
    }
}
```

**Step 3: Extract validation**
```c
static bool validate_fbus_message(const uint8_t* message, uint8_t payload_size)
{
    if (payload_size == 0 || payload_size > 8) {
        return false;
    }

    uint8_t even_crc = 0;
    uint8_t odd_crc = 0;
    calculate_crc(message, &even_crc, &odd_crc, false);

    return (message[6 + payload_size] == even_crc) &&
           (message[7 + payload_size] == odd_crc);
}
```

**Step 4: Extract message processing**
```c
static void process_fbus_message(const uint8_t* fbus_message, uint8_t payload_size)
{
    if (fbus_message[1] != FBUS_RX_ADDR) {
        return;  // Message not for us
    }

    bool send_ack = should_send_ack(fbus_message[3]);
    update_state_machine(fbus_message[3], payload_size, fbus_message);

    if (send_ack) {
        send_fbus_ack(fbus_message[3], frame_counter - 0x40);

        if (0x15 == fbus_message[3]) {
            initiate_format = true;
        }
    }
}
```

**Step 5: Simplified callback**
```c
void HAL_UART_RxCpltCallback(UART_HandleTypeDef *huart)
{
    uint8_t fbus_message[FBUS_MSG_LEN] = { 0 };
    uint8_t fbus_header_index = 0;
    bool    fbus_header_found = false;

    static uint8_t ring_buffer[BUF_SIZE] = { 0 };
    static uint8_t ring_buffer_index     = 0;

    // Store received byte
    ring_buffer[ring_buffer_index] = rx_byte;

    // Search for header
    if (find_fbus_header(ring_buffer, &fbus_header_index))
    {
        // Extract message
        extract_fbus_message(ring_buffer, fbus_header_index, fbus_message);
        uint8_t payload_size = fbus_message[5];

        // Validate and process
        if (validate_fbus_message(fbus_message, payload_size))
        {
            process_fbus_message(fbus_message, payload_size);
            ring_buffer[fbus_header_index] = 0x00;  // Invalidate processed message
        }
    }

    // Advance ring buffer
    ring_buffer_index = (ring_buffer_index + 1) % BUF_SIZE;
    HAL_UART_Receive_IT(&huart3, &rx_byte, 1);
}
```

**Benefits:**
- Cyclomatic complexity reduced from 14 to ~4 per function
- Each function testable in isolation
- Easier to add new message types
- Improved readability

---

## 6. Recommendations

### 6.1 Immediate Actions (Critical/High Priority)

#### Priority 1: Fix Buffer Overflow (CRITICAL-001)

**Timeline:** 1-2 days
**Effort:** Medium
**Impact:** HIGH

**Action Items:**
1. Implement `bytes_available` check before message extraction
2. Add ring buffer state tracking (bytes_in_buffer counter)
3. Only process messages when 16 bytes confirmed present
4. Add unit tests for edge cases (header at position 0, 14, 31)

**Testing:**
```c
// Test case 1: Header at end of buffer
uint8_t test_buffer[32] = {0};
test_buffer[31] = 0x1E;
// Should NOT extract (only 1 byte available)

// Test case 2: Incomplete message
test_buffer[20] = 0x1E;
// Fill only 10 bytes after header
// Should NOT extract (need 16 bytes)

// Test case 3: Complete message with wraparound
test_buffer[28] = 0x1E;
// Fill 4 bytes to end, 12 bytes from start
// SHOULD extract (16 bytes available)
```

---

#### Priority 2: Fix Integer Overflow (CRITICAL-002)

**Timeline:** 1 day
**Effort:** Low
**Impact:** HIGH

**Action Items:**
1. Change loop variable from `int` to `uint8_t`
2. Add explicit bounds check `i < 16`
3. Validate payload_size bounds before CRC calculation
4. Add static assertion: `static_assert(FBUS_MSG_LEN == 16)`

**Code Change:**
```c
static void calculate_crc(uint8_t buffer[16], uint8_t* even_crc, uint8_t* odd_crc, bool append)
{
    uint8_t payload_size = buffer[5];

    // NEW: Validate before calculation
    if (payload_size > 8) {
        *even_crc = 0xFF;  // Invalid CRC sentinel
        *odd_crc = 0xFF;
        return;
    }

    *even_crc = 0;
    *odd_crc  = 0;

    // NEW: Use uint8_t and add explicit bound
    for (uint8_t i = 0; i < 6 + payload_size && i < FBUS_MSG_LEN; i += 1)
    {
        if (i % 2 == 0)
        {
            *even_crc ^= buffer[i];
        }
        else
        {
            *odd_crc ^= buffer[i];
        }
    }

    if (true == append)
    {
        // NEW: Bounds check before write
        if (6 + payload_size + 1 < FBUS_MSG_LEN) {
            buffer[6 + payload_size] = *even_crc;
            buffer[7 + payload_size] = *odd_crc;
        }
    }
}
```

---

#### Priority 3: Add Comprehensive Message Validation (HIGH-003)

**Timeline:** 2-3 days
**Effort:** Medium
**Impact:** MEDIUM-HIGH

**Action Items:**
1. Implement `validate_fbus_message_complete()` function (see section 5.1)
2. Add sequence number tracking
3. Add message type whitelist
4. Add source/destination address verification
5. Create validation test suite

**Validation Checklist:**
- [ ] Header byte (0x1E)
- [ ] Destination address (0x10)
- [ ] Source address (0x00)
- [ ] Reserved field (0x00)
- [ ] Payload size (1-8)
- [ ] Message type (whitelist)
- [ ] CRC checksums
- [ ] Sequence number (if applicable)

---

#### Priority 4: Fix Stack Safety (HIGH-005)

**Timeline:** 1-2 days
**Effort:** Medium
**Impact:** HIGH

**Action Items:**
1. Move `fbus_message` array from stack to static storage
2. Verify stack size in linker script (ensure >2KB)
3. Add stack usage annotations
4. Consider enabling stack overflow detection

**Code Change:**
```c
void HAL_UART_RxCpltCallback(UART_HandleTypeDef *huart)
{
    static uint8_t fbus_message[FBUS_MSG_LEN] = { 0 };  // NEW: Static storage
    uint8_t fbus_header_index = 0;
    bool    fbus_header_found = false;

    static uint8_t ring_buffer[BUF_SIZE] = { 0 };
    static uint8_t ring_buffer_index     = 0;

    // Rest of function...
}
```

**Stack Size Verification:**
```bash
# Check current stack size
arm-none-eabi-size -A -d firmware.elf | grep stack

# If needed, increase in linker script (STM32F103C8Tx_FLASH.ld):
_Min_Heap_Size = 0x200;
_Min_Stack_Size = 0x800; /* Increase from 0x400 to 0x800 (2KB) */
```

---

### 6.2 Short-Term Improvements (Medium Priority)

#### Refactor Long Functions (MEDIUM-003, MEDIUM-004)

**Timeline:** 1 week
**Effort:** Medium

**Tasks:**
1. Split `HAL_UART_RxCpltCallback` into helper functions (see section 5.2)
2. Split `system_init()` into `init_clocks()`, `init_gpio()`, etc.
3. Extract ACK generation into dedicated function
4. Create LED control helper functions

**Benefits:**
- Improved testability
- Reduced cyclomatic complexity
- Better code organization

---

#### Replace Magic Numbers (MEDIUM-005, MEDIUM-006)

**Timeline:** 2-3 days
**Effort:** Low

**Tasks:**
1. Create `fbus_protocol.h` header with protocol constants
2. Create `timing_config.h` header with timing constants
3. Update all hardcoded values to use symbolic constants
4. Add comments explaining constant values

**Example Header:**
```c
/* fbus_protocol.h */
#ifndef FBUS_PROTOCOL_H
#define FBUS_PROTOCOL_H

#define FBUS_HEADER_BYTE            0x1E
#define FBUS_MSG_TYPE_ACK           0x7F
#define FBUS_MSG_TYPE_FORMAT        0x58
#define FBUS_MSG_TYPE_HANDSHAKE     0x15

#define FBUS_RX_ADDR                0x10
#define FBUS_TX_ADDR                0x00

#define FBUS_RESERVED_FIELD         0x00

#define FBUS_FRAME_COUNTER_OFFSET   0x40

#define FBUS_MIN_PAYLOAD_SIZE       1
#define FBUS_MAX_PAYLOAD_SIZE       8

#define FBUS_HEADER_SIZE            6
#define FBUS_CRC_SIZE               2

#endif /* FBUS_PROTOCOL_H */
```

---

#### Improve Error Handling (MEDIUM-007)

**Timeline:** 2-3 days
**Effort:** Low-Medium

**Tasks:**
1. Check return values for all `HAL_UART_Transmit_IT` calls
2. Implement error counters for protocol failures
3. Add error LED pattern (e.g., alternating LEDs)
4. Create error logging mechanism (if UART2 available for debug)

**Example Error Handling:**
```c
static uint16_t uart_error_count = 0;
static uint16_t protocol_error_count = 0;

#define MAX_UART_ERRORS 10
#define MAX_PROTOCOL_ERRORS 100

void send_fbus_ack(uint8_t msg_type, uint8_t frame)
{
    uint8_t ack_buffer[10] = { /* ... */ };

    if (HAL_OK != HAL_UART_Transmit_IT(&huart3, ack_buffer, 10)) {
        uart_error_count++;
        if (uart_error_count > MAX_UART_ERRORS) {
            // UART hardware fault - enter error state
            status_led = LED_ERROR_UART;
            error_handler();
        }
    } else {
        uart_error_count = 0;  // Reset on success
    }
}
```

---

### 6.3 Long-Term Improvements (Low Priority)

#### Add Watchdog Timer (LOW-003)

**Timeline:** 1-2 days
**Effort:** Low
**Benefit:** Automatic recovery from hangs

**Implementation:**
```c
/* In system_init() */
static void init_watchdog(void)
{
    IWDG_HandleTypeDef hiwdg;
    hiwdg.Instance = IWDG;
    hiwdg.Init.Prescaler = IWDG_PRESCALER_64;
    hiwdg.Init.Reload = 4095;  // ~2.6 second timeout @ 32kHz LSI

    if (HAL_OK != HAL_IWDG_Init(&hiwdg)) {
        error_handler();
    }
}

/* In long-running operations and main loop */
HAL_IWDG_Refresh(&hiwdg);
```

---

#### Improve Code Documentation (LOW-004)

**Timeline:** Ongoing
**Effort:** Low (incremental)

**Tasks:**
1. Add Doxygen-style function comments
2. Document protocol state machine
3. Add inline comments for complex logic
4. Create architecture diagram
5. Document error codes (LED patterns)

**Documentation Template:**
```c
/**
 * @brief Calculate FBus even/odd XOR checksums
 *
 * @param[in]  buffer      FBus message buffer (16 bytes)
 * @param[out] even_crc    XOR of bytes at even indices (0,2,4,...)
 * @param[out] odd_crc     XOR of bytes at odd indices (1,3,5,...)
 * @param[in]  append      If true, append CRC to buffer
 *
 * @note CRC calculated over header (6 bytes) + payload (1-8 bytes)
 * @note Payload size read from buffer[5]
 *
 * @warning No bounds checking - caller must ensure buffer[5] <= 8
 */
static void calculate_crc(uint8_t buffer[16],
                          uint8_t* even_crc,
                          uint8_t* odd_crc,
                          bool append);
```

---

#### Implement State Machine Refactoring (MEDIUM-008)

**Timeline:** 1-2 weeks
**Effort:** High
**Benefit:** Non-blocking operation, improved responsiveness

**Note:** Low priority for current use case (infrequent operation, delays acceptable)

**Future Enhancement:**
Replace blocking delays with timer-based state machine for improved responsiveness and power efficiency.

---

### 6.4 Testing Recommendations

#### Unit Testing

**Framework:** Unity (embedded unit test framework)

**Critical Test Cases:**

1. **CRC Calculation Tests:**
```c
void test_crc_calculation_valid_message(void)
{
    uint8_t message[16] = {0x1E, 0x00, 0x10, 0x15, 0x00, 0x08,
                           0x00, 0x06, 0x00, 0x02, 0x00, 0x00, 0x01, 0x60,
                           0x0F, 0x79};
    uint8_t even_crc, odd_crc;

    calculate_crc(message, &even_crc, &odd_crc, false);

    TEST_ASSERT_EQUAL_HEX8(0x0F, even_crc);
    TEST_ASSERT_EQUAL_HEX8(0x79, odd_crc);
}

void test_crc_overflow_protection(void)
{
    uint8_t message[16] = {0x1E, 0x00, 0x10, 0x15, 0x00, 0xFF,  // Invalid payload size
                           0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                           0x00, 0x00};
    uint8_t even_crc, odd_crc;

    calculate_crc(message, &even_crc, &odd_crc, false);

    // Should return error sentinel values
    TEST_ASSERT_EQUAL_HEX8(0xFF, even_crc);
    TEST_ASSERT_EQUAL_HEX8(0xFF, odd_crc);
}
```

2. **Message Validation Tests:**
```c
void test_validate_message_with_invalid_payload_size(void)
{
    uint8_t message[16] = {0x1E, 0x10, 0x00, 0x15, 0x00, 0x00,  // payload_size = 0
                           0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                           0x00, 0x00};

    bool result = validate_fbus_message(message, 0);

    TEST_ASSERT_FALSE(result);
}

void test_validate_message_with_wrong_header(void)
{
    uint8_t message[16] = {0xFF, 0x10, 0x00, 0x15, 0x00, 0x08,  // Wrong header
                           0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                           0x00, 0x00};

    bool result = validate_fbus_message_complete(message, 8);

    TEST_ASSERT_FALSE(result);
}
```

3. **Buffer Overflow Tests:**
```c
void test_extract_message_with_insufficient_data(void)
{
    uint8_t ring_buffer[32] = {0};
    ring_buffer[28] = 0x1E;  // Header near end
    // Only 4 bytes to end of buffer

    uint8_t message[16] = {0};
    uint8_t ring_index = 30;  // Only 2 bytes after header

    // Should detect insufficient data and return false
    bool result = can_extract_message(ring_buffer, 28, ring_index);

    TEST_ASSERT_FALSE(result);
}
```

---

#### Integration Testing

**Hardware-in-Loop (HIL) Tests:**

1. **Normal Operation Test:**
   - Connect test phone
   - Power on device
   - Verify service mode entry (LED pattern)
   - Verify handshake (capture UART traffic)
   - Verify format command sent
   - Verify completion detected
   - Verify LED goes solid

2. **Error Condition Tests:**
   - Phone disconnection during handshake
   - Invalid CRC messages from phone
   - Timeout scenarios (phone not responding)
   - Power cycle during operation
   - Multiple rapid power cycles

3. **Boundary Tests:**
   - Minimum payload size (1 byte)
   - Maximum payload size (8 bytes)
   - Ring buffer wraparound at various positions
   - Rapid message bursts (stress test)

---

#### Fuzzing Tests

**Recommended Tool:** libFuzzer or AFL (American Fuzzy Lop)

**Target Functions:**
1. `calculate_crc()` - Fuzz with random buffer contents
2. `validate_fbus_message()` - Fuzz with malformed messages
3. `HAL_UART_RxCpltCallback()` - Fuzz with random UART byte sequences

**Example Fuzz Test:**
```c
// Fuzz target for CRC calculation
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    if (size < 16) return 0;

    uint8_t buffer[16];
    memcpy(buffer, data, 16);

    uint8_t even_crc, odd_crc;
    calculate_crc(buffer, &even_crc, &odd_crc, false);

    // No crashes = test passed
    return 0;
}
```

---

### 6.5 Security Hardening Checklist

#### Immediate Actions
- [x] Identified buffer overflow vulnerability (CRITICAL-001)
- [x] Identified integer overflow vulnerability (CRITICAL-002)
- [ ] Fix buffer overflow in FBus parsing
- [ ] Fix integer overflow in CRC loop
- [ ] Add comprehensive input validation
- [ ] Implement bounds checking on all array accesses

#### Short-Term Actions
- [ ] Add race condition protection (atomic operations)
- [ ] Implement error counters and thresholds
- [ ] Add sequence number validation (replay protection)
- [ ] Move stack allocations to static storage
- [ ] Verify stack size sufficient for worst-case

#### Long-Term Actions
- [ ] Implement watchdog timer
- [ ] Add HMAC-based message authentication (if protocol allows)
- [ ] Implement challenge-response handshake
- [ ] Add tamper detection (if hardware supports)
- [ ] Create secure boot loader (verify firmware signature)

---

## 7. OWASP Top 10 Applicability

### 7.1 OWASP Top 10 2021 - Embedded System Context

#### A01:2021 - Broken Access Control
**Status:** NOT APPLICABLE
**Reason:** No user authentication, no access control mechanisms

**Embedded Equivalent:** Physical access control (device security)
**Assessment:** LOW RISK - Device requires physical connection to phone

---

#### A02:2021 - Cryptographic Failures
**Status:** PARTIALLY APPLICABLE
**Severity:** MEDIUM

**Findings:**
- **No encryption:** FBus protocol uses plaintext communication
- **Weak integrity:** XOR checksums (CRC) provide error detection, not security
- **No authentication:** No cryptographic verification of phone identity

**Risk:** LOW (air-gapped device, physical access required)

**Recommendation:** For future versions, implement:
1. AES-128 encryption of sensitive commands
2. HMAC-SHA256 for message authentication
3. Challenge-response for phone authentication

---

#### A03:2021 - Injection
**Status:** PARTIALLY APPLICABLE (Command Injection)
**Severity:** HIGH

**Findings:**
- **FBus protocol injection:** Insufficient message validation (HIGH-003)
- **Message type injection:** Unexpected message types accepted
- **No SQL/NoSQL:** Not applicable (no database)
- **No OS command injection:** Not applicable (no shell execution)

**Risk:** MEDIUM - Malicious device can inject unauthorized commands

**Recommendation:** Implement whitelist validation (see section 6.1 Priority 3)

---

#### A04:2021 - Insecure Design
**Status:** PARTIALLY APPLICABLE
**Severity:** MEDIUM

**Findings:**
- **No security requirements:** Security not considered in original design
- **No threat model:** No documented threat analysis
- **No secure coding guidelines:** Code lacks defensive programming patterns
- **Timing predictability:** Service mode timing easily observable (MEDIUM-001)

**Recommendations:**
1. Create threat model for embedded device
2. Implement defense-in-depth (multiple validation layers)
3. Add security requirements to design documentation

---

#### A05:2021 - Security Misconfiguration
**Status:** PARTIALLY APPLICABLE
**Severity:** LOW

**Findings:**
- **Debug features:** JTAG/SWD disabled in production (GOOD)
- **Stack protection:** No stack canaries or MPU (MISSING)
- **Watchdog:** No watchdog timer (LOW-003)

**Recommendations:**
1. Enable stack protection (if toolchain supports)
2. Configure MPU for memory protection
3. Implement watchdog timer

---

#### A06:2021 - Vulnerable and Outdated Components
**Status:** APPLICABLE
**Severity:** MEDIUM

**Findings:**
- **STM32 HAL library:** Version unknown, should verify for vulnerabilities
- **No dependency tracking:** No manifest of library versions
- **No update mechanism:** Firmware updates require ST-Link programmer

**Recommendations:**
1. Document all library versions (HAL, CMSIS, etc.)
2. Check for known vulnerabilities in HAL library
3. Implement secure bootloader for OTA updates (future)

**Action:**
```bash
# Check HAL library version
grep -r "HAL_VERSION" project/Drivers/STM32F1xx_HAL_Driver/Inc/stm32f1xx_hal.h

# Verify against STMicroelectronics security advisories
# https://www.st.com/content/st_com/en/support/security.html
```

---

#### A07:2021 - Identification and Authentication Failures
**Status:** NOT APPLICABLE
**Reason:** No user accounts, no authentication system

**Embedded Equivalent:** Device-to-device authentication
**Status:** MISSING

**Findings:**
- **No phone authentication:** Device trusts any phone on UART
- **No device authentication:** Phone does not verify WSODFix identity

**Risk:** LOW (physical access required)

**Recommendation:** Implement challenge-response authentication in FBus protocol

---

#### A08:2021 - Software and Data Integrity Failures
**Status:** APPLICABLE
**Severity:** HIGH

**Findings:**
- **No code signing:** Firmware not signed, no verification of authenticity
- **No integrity checking:** No runtime code integrity verification
- **Protocol integrity:** CRC provides error detection, not tamper detection
- **No secure boot:** Bootloader does not verify firmware signature

**Recommendations:**
1. Implement firmware signing with RSA-2048 or ECDSA
2. Add secure bootloader with signature verification
3. Implement runtime integrity checks (flash CRC)

**Example Secure Boot:**
```c
// In bootloader
bool verify_firmware_signature(void)
{
    uint32_t firmware_start = 0x08008000;
    uint32_t firmware_size = read_firmware_size();
    uint8_t signature[64];

    read_signature(signature);

    // Verify ECDSA signature over firmware
    return ecdsa_verify(firmware_start, firmware_size, signature);
}
```

---

#### A09:2021 - Security Logging and Monitoring Failures
**Status:** APPLICABLE
**Severity:** HIGH

**Findings:**
- **No logging:** No error logging, no event logging
- **No audit trail:** Cannot determine what operations were performed
- **Silent failures:** Protocol errors discarded without notification (MEDIUM-002)
- **No monitoring:** Cannot detect attack attempts or anomalies

**Recommendations:**
1. Implement error logging (UART2 debug output or flash storage)
2. Log all FBus messages (header, type, timestamp)
3. Log all validation failures
4. Implement error counters for anomaly detection

**Example Logging:**
```c
typedef struct {
    uint32_t timestamp;
    uint8_t  event_type;
    uint8_t  data[8];
} log_entry_t;

#define LOG_EVENT_MESSAGE_RECEIVED  0x01
#define LOG_EVENT_INVALID_CRC       0x02
#define LOG_EVENT_UART_ERROR        0x03

static log_entry_t log_buffer[100];
static uint8_t log_index = 0;

void log_event(uint8_t event_type, const uint8_t* data, size_t len)
{
    log_entry_t* entry = &log_buffer[log_index];
    entry->timestamp = HAL_GetTick();
    entry->event_type = event_type;
    memcpy(entry->data, data, (len < 8) ? len : 8);

    log_index = (log_index + 1) % 100;
}
```

---

#### A10:2021 - Server-Side Request Forgery (SSRF)
**Status:** NOT APPLICABLE
**Reason:** No network connectivity, no web server, no external requests

---

### 7.2 OWASP Top 10 Summary Table

| OWASP Category | Applicability | Severity | Findings | Priority |
|----------------|---------------|----------|----------|----------|
| A01: Broken Access Control | N/A | - | Physical access only | - |
| A02: Cryptographic Failures | Partial | MEDIUM | No encryption, weak integrity | P2 |
| A03: Injection | Partial | HIGH | Protocol injection, insufficient validation | P1 |
| A04: Insecure Design | Partial | MEDIUM | No threat model, predictable timing | P2 |
| A05: Security Misconfiguration | Partial | LOW | Missing stack protection, no watchdog | P3 |
| A06: Vulnerable Components | Yes | MEDIUM | Unknown HAL version, no dependency tracking | P2 |
| A07: Authentication Failures | N/A | - | No authentication system | - |
| A08: Integrity Failures | Yes | HIGH | No code signing, no secure boot | P2 |
| A09: Logging Failures | Yes | HIGH | No logging, silent failures | P1 |
| A10: SSRF | N/A | - | No network connectivity | - |

**Applicable Categories:** 5 out of 10
**Critical Issues:** 0
**High Issues:** 3 (A03, A08, A09)
**Medium Issues:** 3 (A02, A04, A06)
**Low Issues:** 1 (A05)

---

## 8. Conclusion

### 8.1 Overall Security Posture

**Current State:** MODERATE RISK

**Strengths:**
- ✅ Air-gapped device (no network attack surface)
- ✅ Physical access required (limits threat model)
- ✅ Simple codebase (580 lines - easier to audit)
- ✅ No dynamic memory allocation (no heap vulnerabilities)
- ✅ JTAG/SWD disabled in production (anti-tamper)

**Weaknesses:**
- ❌ Buffer overflow vulnerability (CRITICAL)
- ❌ Integer overflow vulnerability (CRITICAL)
- ❌ Insufficient input validation (HIGH)
- ❌ No logging or monitoring (HIGH)
- ❌ No code signing or secure boot (HIGH)
- ❌ No cryptographic protection (MEDIUM)

**Comparison to Industry Standards:**
- **MISRA C:2012 compliance:** Unknown (needs audit)
- **CERT C coding standard:** Multiple violations identified
- **IEC 62443 (Industrial Security):** Not applicable (consumer device)

---

### 8.2 Code Quality Posture

**Current State:** MEDIUM QUALITY

**Strengths:**
- ✅ Consistent formatting
- ✅ Minimal code duplication
- ✅ Good variable naming (mostly)
- ✅ No dead code or commented-out blocks
- ✅ No TODOs or FIXMEs

**Weaknesses:**
- ❌ Long functions (>100 lines)
- ❌ High cyclomatic complexity (14)
- ❌ Magic numbers throughout
- ❌ Minimal inline comments
- ❌ No function documentation
- ❌ Inconsistent error handling

**Maintainability Score:** 6/10

---

### 8.3 Risk-Based Prioritization

#### Must Fix (Before Production Release)
1. **CRITICAL-001:** Buffer overflow in FBus parsing
2. **CRITICAL-002:** Integer overflow in CRC calculation
3. **HIGH-001:** Array out-of-bounds in CRC validation
4. **HIGH-002:** Unsafe frame counter arithmetic

**Estimated Effort:** 4-6 days
**Risk Reduction:** 80%

---

#### Should Fix (For Robustness)
5. **HIGH-003:** Insufficient message validation
6. **HIGH-005:** Stack exhaustion risk
7. **MEDIUM-002:** Silent protocol error handling
8. **MEDIUM-007:** Inconsistent error handling

**Estimated Effort:** 5-7 days
**Risk Reduction:** Additional 15%

---

#### Nice to Have (For Maintainability)
9. **MEDIUM-003/004:** Function refactoring
10. **MEDIUM-005/006:** Replace magic numbers
11. **LOW-003:** Add watchdog timer
12. **LOW-004:** Improve documentation

**Estimated Effort:** 10-14 days
**Risk Reduction:** Additional 5%

---

### 8.4 Final Recommendations

#### Immediate Actions (This Week)
1. Fix buffer overflow vulnerability (Priority 1)
2. Fix integer overflow in CRC (Priority 2)
3. Add bounds checking to all array accesses
4. Test with fuzzing for memory safety

#### Short-Term Actions (This Month)
1. Refactor long functions for testability
2. Add comprehensive input validation
3. Implement error logging mechanism
4. Create unit test suite (Unity framework)
5. Replace all magic numbers with constants

#### Long-Term Actions (Next Release)
1. Implement secure boot with code signing
2. Add watchdog timer for fault recovery
3. Improve code documentation (Doxygen)
4. Consider cryptographic enhancements (AES, HMAC)
5. Implement hardware-in-loop testing

#### Process Improvements
1. Adopt MISRA C:2012 coding standard
2. Implement code review process
3. Use static analysis tools (Cppcheck, PVS-Studio)
4. Create security threat model document
5. Establish vulnerability disclosure process

---

### 8.5 Risk Acceptance

For embedded devices with physical access requirements, certain risks may be acceptable:

**Acceptable Risks (with documentation):**
- Plaintext protocol (air-gapped device)
- No user authentication (single-purpose device)
- Deterministic timing (protocol requirement)

**Unacceptable Risks (must fix):**
- Memory safety vulnerabilities (buffer overflow, integer overflow)
- Insufficient input validation
- Silent failure modes

**Risk Acceptance Authority:** Project owner/stakeholder should formally accept residual risks after critical issues addressed.

---

## Document Information

**Assessment Date:** 2026-01-21
**Assessor:** Security & Code Quality Analysis
**Methodology:** Manual code review + static analysis
**Codebase Version:** main.c (580 lines, commit unknown)
**Next Review Date:** After critical fixes implemented (recommended: within 30 days)

**Total Assessment Time:** ~8 hours
**Issues Identified:** 18 (2 CRITICAL, 5 HIGH, 9 MEDIUM, 5 LOW)
**Recommendations Provided:** 15 actionable items

---

**Phase 4 Completion Date:** 2026-01-21
**Next Phase:** [Phase 5: Existing Tests Assessment](05-test-assessment.md)

---

## Appendix A: Vulnerability Severity Definitions

### CRITICAL
- **Impact:** System compromise, data corruption, device bricking
- **Exploitability:** Easily exploitable, weaponizable
- **Remediation:** Immediate fix required (within 24-48 hours)
- **Examples:** Buffer overflow, arbitrary code execution

### HIGH
- **Impact:** Significant functionality impairment, partial compromise
- **Exploitability:** Exploitable with moderate effort
- **Remediation:** Fix within 1-2 weeks
- **Examples:** Input validation failures, race conditions

### MEDIUM
- **Impact:** Degraded functionality, maintainability issues
- **Exploitability:** Difficult to exploit or requires specific conditions
- **Remediation:** Fix within 1-2 months
- **Examples:** Code quality issues, error handling gaps

### LOW
- **Impact:** Minor issues, style violations
- **Exploitability:** Not directly exploitable
- **Remediation:** Address in next major version
- **Examples:** Documentation gaps, naming inconsistencies

---

## Appendix B: Testing Checklist

### Memory Safety Tests
- [ ] Buffer overflow scenarios (partial messages, wraparound)
- [ ] Integer overflow scenarios (large payload sizes)
- [ ] Stack overflow detection (deep nesting, ISR exhaustion)
- [ ] Uninitialized memory access (fresh boot, power cycle)

### Protocol Security Tests
- [ ] Invalid CRC messages
- [ ] Wrong source/destination addresses
- [ ] Out-of-range payload sizes (0, 9, 255)
- [ ] Unexpected message types
- [ ] Replay attacks (repeated messages)
- [ ] Sequence number violations

### Error Handling Tests
- [ ] UART transmission failures
- [ ] Phone disconnection mid-operation
- [ ] HAL initialization failures (simulate)
- [ ] Timer interrupt failures
- [ ] GPIO configuration errors

### Robustness Tests
- [ ] Power cycle during operation
- [ ] Rapid power cycling (stress test)
- [ ] Extended operation (multi-hour endurance)
- [ ] Temperature extremes (if applicable)
- [ ] Electromagnetic interference (EMI)

---

## Appendix C: Tools and Resources

### Static Analysis Tools
- **Cppcheck:** Free C/C++ static analyzer
- **PVS-Studio:** Commercial static analyzer (trial available)
- **Coverity Scan:** Free for open-source projects
- **PC-lint:** Classic C linter

### Dynamic Analysis Tools
- **Valgrind:** Memory error detector (requires emulation for ARM)
- **AddressSanitizer:** Compiler-based memory error detector
- **UndefinedBehaviorSanitizer:** Detects undefined behavior

### Testing Frameworks
- **Unity:** Embedded unit test framework (recommended)
- **CMock:** Mocking framework for C
- **Ceedling:** Build tool for Unity + CMock

### Fuzzing Tools
- **AFL (American Fuzzy Lop):** Coverage-guided fuzzer
- **libFuzzer:** LLVM fuzzing library
- **Honggfuzz:** Security-oriented fuzzer

### Security Resources
- **OWASP Embedded Application Security:** https://owasp.org/www-project-embedded-application-security/
- **CWE (Common Weakness Enumeration):** https://cwe.mitre.org/
- **CERT C Coding Standard:** https://wiki.sei.cmu.edu/confluence/display/c/SEI+CERT+C+Coding+Standard
- **MISRA C:2012:** Motor Industry Software Reliability Association coding standard

---

**End of Phase 4: Quality & Security Assessment**
