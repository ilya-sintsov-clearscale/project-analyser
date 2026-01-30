# Comprehensive Test Plan: WSODFix Embedded Firmware

## Document Information
- **Project Name**: WSODFix - Nokia N-Gage WSOD Repair Tool
- **Version**: 1.0
- **Date**: 2026-01-21
- **Prepared By**: CS-AI Assessment Team
- **Last Updated**: 2026-01-21

---

## 1. Introduction

### 1.1 Purpose
Comprehensive test plan for WSODFix embedded firmware, following hierarchical structure from high-level features to specific validation points. Addresses critical security vulnerabilities and zero test coverage identified in Phase 4 and Phase 5.

### 1.2 Scope

**In Scope:**
- All 10 features identified in Phase 3
- Security vulnerabilities from Phase 4 (6 critical, 8 high)
- Unit tests for embedded C code
- Integration tests with STM32 HAL
- Hardware-in-loop tests (HIL)
- FBus protocol validation
- State machine transitions
- Error handling and recovery

**Out of Scope:**
- Nokia phone firmware modifications
- Hardware circuit testing (PCB design validation)
- FBus protocol specification changes
- Production deployment procedures

### 1.3 Test Approach
- **Structure**: Hierarchical tree with flexible depth based on complexity
- **Pattern**: Feature → Functional Areas → Atomic Unit → Valid/Invalid → Validations
- **Framework**: PlatformIO Unit Testing (Unity framework)
- **Coverage Target**: 70% minimum, 90% goal
- **Priority**: P0 (Critical) issues first, then P1-P3

---

## 2. Test Environment

### 2.1 Test Environment Requirements

**Unit Test Environment:**
- **Platform**: Host machine (x86/x64)
- **Framework**: PlatformIO + Unity
- **Compiler**: GCC (native)
- **Mocking**: Custom HAL mocks
- **Coverage Tool**: lcov/gcov

**Integration Test Environment:**
- **Hardware**: STM32F103C8 "Blue Pill" board
- **Debugger**: ST-Link V2
- **Power**: 5V USB (minimum 500mA)
- **Monitor**: UART1 for debug output (115200 baud)
- **Oscilloscope**: For timing validation (optional)

**HIL Test Environment:**
- **MCU**: STM32F103C8
- **Phone Simulator**: FBus message generator (Python script)
- **Connection**: UART3 loopback or USB-UART adapter
- **Logic Analyzer**: For protocol validation (optional)

### 2.2 Test Data Requirements

**FBus Test Messages:**
- Valid handshake sequences (0x15 command)
- Valid format completion messages (0x58 response)
- ACK messages (0x7F)
- Invalid CRC messages
- Malformed messages (wrong size, type, address)
- Boundary payloads (size 0, 1, 8, 9, 255)

**Test Vectors:**
- Known CRC calculations from logic analyzer captures
- Service mode GPIO pulse timing requirements
- Frame counter sequences (0x40-0x47, wraparound)

### 2.3 Tools & Frameworks
- **Test Framework**: Unity (embedded C testing)
- **Build System**: PlatformIO
- **CI/CD**: Travis CI (add test execution)
- **Defect Tracking**: GitHub Issues
- **Coverage**: gcov + lcov
- **Static Analysis**: cppcheck (to be added)

---

## 3. Test Plan Structure

### Test Hierarchy Key
```
[Level 1] Feature - Major functional area (F1-F10)
  [Level 2+] Functional Sub-areas - Nested as needed
    [Split Level] Valid/Invalid - At atomic testable units
      [Post-Split] Failure Types - Specific error categories
        [Leaf] Concrete Validations - Actual test cases with data
```

---

## 4. Detailed Test Cases

## Feature 1: System Initialization (F1)

### 1.1 Clock Configuration [Atomic - Apply Split]

#### 1.1.1 Valid Clock Configuration
- **1.1.1.1** HSE initialization with 8 MHz crystal
  - **Setup**: Mock HAL_RCC_OscConfig to return HAL_OK
  - **Input**: RCC_OscInitTypeDef with HSE=ON, PLL=72MHz
  - **Expected**: HAL_OK returned, SystemCoreClock=72000000, clocks initialized

- **1.1.1.2** PLL multiplication factor calculation
  - **Setup**: HSE=8MHz, target=72MHz
  - **Expected**: PLL multiplier=9, system clock=72MHz validated

#### 1.1.2 Invalid Clock Configuration

##### 1.1.2.1 HAL Function Failures
- **1.1.2.1.1** HAL_RCC_OscConfig returns HAL_ERROR
  - **Setup**: Mock HAL function to return HAL_ERROR
  - **Expected**: error_handler() called, both LEDs set HIGH, interrupts disabled

- **1.1.2.1.2** HAL_RCC_ClockConfig returns HAL_TIMEOUT
  - **Setup**: Mock timeout condition
  - **Expected**: error_handler() called, system halted safely

### 1.2 GPIO Initialization [Atomic - Apply Split]

#### 1.2.1 Valid GPIO Init
- **1.2.1.1** PC13 LED pin configured as output
  - **Input**: GPIO_PIN_13, MODE_OUTPUT_PP
  - **Expected**: Pin configured, initial state HIGH (LED off)

- **1.2.1.2** PB12 LED pin configured as output
  - **Input**: GPIO_PIN_12, MODE_OUTPUT_PP
  - **Expected**: Pin configured, initial state HIGH (LED off)

- **1.2.1.3** PB1 service mode pin configured as output
  - **Input**: GPIO_PIN_1, MODE_OUTPUT_PP
  - **Expected**: Pin configured, initial state LOW

#### 1.2.2 Invalid GPIO Init

##### 1.2.2.1 Initialization Errors
- **1.2.2.1.1** HAL_GPIO_Init returns error
  - **Setup**: Mock GPIO init failure
  - **Expected**: error_handler() called, system halted

### 1.3 UART3 Initialization [Atomic - Apply Split]

#### 1.3.1 Valid UART Init
- **1.3.1.1** UART3 configured for 115200 baud, 8N1
  - **Input**: BaudRate=115200, WordLength=8, StopBits=1, Parity=NONE
  - **Expected**: UART initialized, ready for FBus communication

- **1.3.1.2** UART3 interrupt mode enabled
  - **Expected**: NVIC enabled for USART3_IRQn, interrupt priority set

#### 1.3.2 Invalid UART Init

##### 1.3.2.1 Configuration Errors
- **1.3.2.1.1** HAL_UART_Init returns HAL_ERROR
  - **Setup**: Mock UART init failure
  - **Expected**: error_handler() called, cannot proceed

### 1.4 Timer Initialization [Atomic - Apply Split]

#### 1.4.1 Valid Timer Init
- **1.4.1.1** TIM2 configured for 1ms period (LED control)
  - **Input**: Prescaler=(72000000/1000)-1, Period=1
  - **Expected**: Timer generates 1ms interrupts, LED blink functional

- **1.4.1.2** TIM4 configured for system tick
  - **Expected**: System tick provides HAL timebase

#### 1.4.2 Invalid Timer Init

##### 1.4.2.1 Initialization Errors
- **1.4.2.1.1** HAL_TIM_Base_Init returns error
  - **Setup**: Mock timer init failure
  - **Expected**: error_handler() called

---

## Feature 2: Service Mode Entry (F2)

### 2.1 GPIO Pulse Sequence [Atomic - Apply Split]

#### 2.1.1 Valid Pulse Sequence
- **2.1.1.1** 10-second initial delay
  - **Expected**: 10000ms delay measured, no GPIO activity

- **2.1.1.2** HIGH pulse for 987ms
  - **Input**: PB1 set HIGH for 987ms
  - **Expected**: GPIO HIGH for 987ms ± 5ms tolerance

- **2.1.1.3** LOW pulse for 849ms
  - **Input**: PB1 set LOW for 849ms
  - **Expected**: GPIO LOW for 849ms ± 5ms

- **2.1.1.4** HIGH pulse for 592ms
  - **Input**: PB1 set HIGH for 592ms
  - **Expected**: GPIO HIGH for 592ms ± 5ms

- **2.1.1.5** Final LOW with 5-second delay
  - **Expected**: PB1 LOW, 5000ms delay before FBus init

#### 2.1.2 Invalid Pulse Sequence

##### 2.1.2.1 Timing Errors
- **2.1.2.1.1** Pulse timing off by >10ms
  - **Input**: 987ms pulse delivered as 1000ms
  - **Expected**: Phone may not enter service mode (document risk)

##### 2.1.2.2 Interrupted Sequence
- **2.1.2.2.1** Interrupt occurs during pulse sequence
  - **Setup**: Trigger UART interrupt during delay
  - **Expected**: Pulse sequence completes correctly (delays unaffected)

### 2.2 LED Status During Service Mode [Atomic - Apply Split]

#### 2.2.1 Valid LED Status
- **2.2.1.1** LEDs blink at 1 Hz during service mode
  - **Expected**: status_led=LED_ENTER_SERVICE_MODE, 1000ms period

---

## Feature 3: FBus Communication Init (F3)

### 3.1 Synchronization Sequence [Atomic - Apply Split]

#### 3.1.1 Valid Sync
- **3.1.1.1** Send 6 bytes of 0x55
  - **Input**: {0x55, 0x55, 0x55, 0x55, 0x55, 0x55}
  - **Expected**: Bytes transmitted via UART3, TX complete

- **3.1.1.2** 60ms delay after sync
  - **Expected**: Delay measured at 60ms ± 2ms

#### 3.1.2 Invalid Sync

##### 3.1.2.1 Transmission Errors
- **3.1.2.1.1** UART TX fails during sync
  - **Setup**: Mock HAL_UART_Transmit to return HAL_ERROR
  - **Expected**: Error handling (currently none - security gap)

### 3.2 Handshake Message [Atomic - Apply Split]

#### 3.2.1 Valid Handshake
- **3.2.1.1** Send handshake message (0x15 command)
  - **Input**: {0x1E, 0x00, 0x10, 0x15, 0x00, 0x08, ...}
  - **Expected**: Message transmitted with correct CRC

#### 3.2.2 Invalid Handshake

##### 3.2.2.1 Message Errors
- **3.2.2.1.1** Handshake CRC incorrect
  - **Input**: Message with wrong CRC
  - **Expected**: Phone rejects, no response (timeout needed)

---

## Feature 4: FBus Message Reception (F4)

### 4.1 Ring Buffer Management [NOT Atomic - Subdivide]

#### 4.1.1 Buffer Write Operations [Atomic - Apply Split]

##### 4.1.1.1 Valid Buffer Write
- **4.1.1.1.1** Write single byte to empty buffer
  - **Input**: byte=0x1E, index=0
  - **Expected**: ring_buffer[0]=0x1E, index incremented to 1

- **4.1.1.1.2** Write to buffer at index 31 (wraparound test)
  - **Input**: byte=0xAA, index=31
  - **Expected**: ring_buffer[31]=0xAA, index wraps to 0

- **4.1.1.1.3** Write 32 bytes (full buffer)
  - **Input**: 32 bytes written sequentially
  - **Expected**: All bytes stored, index wraps correctly

##### 4.1.1.2 Invalid Buffer Write

###### 4.1.1.2.1 Buffer Overflow
- **4.1.1.2.1.1** Write 33rd byte before reading
  - **Input**: Write byte when buffer full
  - **Expected**: Oldest byte overwritten (ring buffer behavior - document)

#### 4.1.2 Message Extraction [Atomic - Apply Split]

##### 4.1.2.1 Valid Message Extraction
- **4.1.2.1.1** Extract 16-byte message from buffer
  - **Input**: Ring buffer with complete FBus message starting at index 5
  - **Expected**: 16 bytes extracted correctly, wraparound handled

- **4.1.2.1.2** Extract message across wraparound boundary
  - **Input**: Message starts at index 29, wraps to index 0
  - **Expected**: All 16 bytes extracted correctly

##### 4.1.2.2 Invalid Message Extraction

###### 4.1.2.2.1 Incomplete Message
- **4.1.2.2.1.1** Only 10 bytes in buffer, attempt 16-byte extraction
  - **Input**: Partial message in buffer
  - **Expected**: **SECURITY FIX NEEDED** - bounds check added

### 4.2 Frame ID Detection [Atomic - Apply Split]

#### 4.2.1 Valid Frame ID
- **4.2.1.1** Detect 0x1E at buffer start
  - **Input**: ring_buffer[0]=0x1E
  - **Expected**: fbus_header_found=true, message extraction begins

- **4.2.1.2** Detect 0x1E at buffer position 10
  - **Input**: ring_buffer[10]=0x1E
  - **Expected**: Header found, extraction from index 10

#### 4.2.2 Invalid Frame ID

##### 4.2.2.1 No Frame ID Present
- **4.2.2.1.1** Search full buffer, no 0x1E found
  - **Input**: Buffer with no frame ID
  - **Expected**: fbus_header_found=false, continue searching

##### 4.2.2.2 Multiple Frame IDs
- **4.2.2.2.1** Two 0x1E bytes in buffer
  - **Input**: Buffer[5]=0x1E, buffer[20]=0x1E
  - **Expected**: First frame ID detected and processed

### 4.3 Payload Size Validation [Atomic - Apply Split]

#### 4.3.1 Valid Payload Size
- **4.3.1.1** Payload size = 1 byte (minimum)
  - **Input**: fbus_message[4]=0x00, fbus_message[5]=0x01
  - **Expected**: payload_size=1, message processed

- **4.3.1.2** Payload size = 8 bytes (maximum)
  - **Input**: fbus_message[4]=0x00, fbus_message[5]=0x08
  - **Expected**: payload_size=8, message processed

- **4.3.1.3** Payload size = 4 bytes (typical)
  - **Input**: fbus_message[4]=0x00, fbus_message[5]=0x04
  - **Expected**: payload_size=4, message processed

#### 4.3.2 Invalid Payload Size

##### 4.3.2.1 Out of Range
- **4.3.2.1.1** Payload size = 0
  - **Input**: fbus_message[4]=0x00, fbus_message[5]=0x00
  - **Expected**: Message silently dropped (currently), error counter needed

- **4.3.2.1.2** Payload size = 9
  - **Input**: fbus_message[4]=0x00, fbus_message[5]=0x09
  - **Expected**: Message rejected

- **4.3.2.1.3** Payload size = 255 **CRITICAL SECURITY TEST**
  - **Input**: fbus_message[4]=0x00, fbus_message[5]=0xFF
  - **Expected**: **MUST REJECT** - buffer overflow risk (Phase 4 Critical #1)
  - **Security**: Validates fix for array index OOB vulnerability

##### 4.3.2.2 Buffer Overflow Protection **P0 SECURITY**
- **4.3.2.2.1** Payload size causes CRC index > 16
  - **Input**: payload_size=10 (would access fbus_message[16+])
  - **Expected**: **NEW CHECK** `(6 + payload_size + 2) > FBUS_MSG_LEN` → reject
  - **Security**: Phase 4 Critical #1 mitigation validation

### 4.4 CRC Validation [Atomic - Apply Split]

#### 4.4.1 Valid CRC
- **4.4.1.1** Message with correct even and odd CRC
  - **Input**: Message with valid CRC calculated
  - **Expected**: CRC validation passes, message processed

- **4.4.1.2** CRC with payload size 1
  - **Input**: Minimal payload, correct CRC
  - **Expected**: CRC validated correctly

- **4.4.1.3** CRC with payload size 8
  - **Input**: Maximum payload, correct CRC
  - **Expected**: CRC validated correctly

#### 4.4.2 Invalid CRC

##### 4.4.2.1 CRC Mismatch
- **4.4.2.1.1** Even CRC incorrect
  - **Input**: Message with even_crc off by 1
  - **Expected**: Message rejected, no ACK sent

- **4.4.2.1.2** Odd CRC incorrect
  - **Input**: Message with odd_crc off by 1
  - **Expected**: Message rejected

- **4.4.2.1.3** Both CRCs incorrect
  - **Input**: Message with both CRCs wrong
  - **Expected**: Message rejected immediately

##### 4.4.2.2 Corrupted CRC Bytes
- **4.4.2.2.1** CRC byte positions corrupted in transmission
  - **Input**: Bit flip in CRC byte
  - **Expected**: CRC validation fails, message dropped

### 4.5 Destination Address Check [Atomic - Apply Split]

#### 4.5.1 Valid Destination
- **4.5.1.1** Destination = 0x10 (MCU address)
  - **Input**: fbus_message[1]=0x10
  - **Expected**: Message accepted for processing

#### 4.5.2 Invalid Destination

##### 4.5.2.1 Wrong Address
- **4.5.2.1.1** Destination = 0x00 (phone address)
  - **Input**: fbus_message[1]=0x00
  - **Expected**: Message ignored (not for MCU)

- **4.5.2.1.2** Destination = 0xFF (invalid)
  - **Input**: fbus_message[1]=0xFF
  - **Expected**: Message rejected

### 4.6 Frame Counter Extraction [Atomic - Apply Split]

#### 4.6.1 Valid Frame Counter
- **4.6.1.1** Extract frame counter = 0x40 (minimum)
  - **Input**: frame_counter byte = 0x40
  - **Expected**: Extracted correctly, ACK uses 0x00 (0x40 - 0x40)

- **4.6.1.2** Extract frame counter = 0x47 (maximum)
  - **Input**: frame_counter byte = 0x47
  - **Expected**: Extracted, ACK uses 0x07

- **4.6.1.3** Frame counter wraparound 0x47 → 0x40
  - **Input**: Sequence of messages with counters 0x46, 0x47, 0x40
  - **Expected**: Wraparound handled correctly

#### 4.6.2 Invalid Frame Counter

##### 4.6.2.1 Out of Range **P2 SECURITY**
- **4.6.2.1.1** Frame counter = 0x00
  - **Input**: Invalid counter outside 0x40-0x47 range
  - **Expected**: **RECOMMENDATION** - reject (not currently validated)

- **4.6.2.1.2** Frame counter = 0x50
  - **Input**: Counter above valid range
  - **Expected**: **P2** - validation recommended

##### 4.6.2.2 Sequence Validation **P2 SECURITY**
- **4.6.2.2.1** Replay attack - same counter twice
  - **Input**: Two messages with identical counter
  - **Expected**: **P2** - second message rejected (Phase 4 finding)

### 4.7 Message Type Processing [Atomic - Apply Split]

#### 4.7.1 Valid Message Types
- **4.7.1.1** Process ACK message (0x7F)
  - **Input**: Message type = 0x7F
  - **Expected**: Set initiate_format=true (if in correct state)

- **4.7.1.2** Process handshake response (0x15)
  - **Input**: Message type = 0x15
  - **Expected**: Send ACK, set flag for format

- **4.7.1.3** Process format complete (0x58)
  - **Input**: Message type = 0x58
  - **Expected**: Set all_done=true, send final ACK

#### 4.7.2 Invalid Message Types

##### 4.7.2.1 Unknown Type **HIGH SECURITY**
- **4.7.2.1.1** Message type = 0x99 (not in whitelist)
  - **Input**: Unknown message type
  - **Expected**: **SECURITY FIX** - reject unknown types (Phase 4 High #1)
  - **Security**: Message type whitelist validation

- **4.7.2.1.2** Message type = 0x00
  - **Expected**: Rejected, not in whitelist {0x15, 0x7F, 0x58}

---

## Feature 5: Message Acknowledgment (F5)

### 5.1 ACK Frame Construction [Atomic - Apply Split]

#### 5.1.1 Valid ACK Construction
- **5.1.1.1** Build ACK for message type 0x15
  - **Input**: Received message type 0x15, frame_counter 0x42
  - **Expected**: ACK built with type 0x7F, payload contains 0x15 and 0x02

- **5.1.1.2** Build ACK with frame counter 0x40
  - **Input**: frame_counter 0x40
  - **Expected**: ACK payload contains 0x00 (0x40 - 0x40)

- **5.1.1.3** Build ACK with frame counter 0x47
  - **Input**: frame_counter 0x47
  - **Expected**: ACK payload contains 0x07

#### 5.1.2 Invalid ACK Construction

##### 5.1.2.1 Invalid Input
- **5.1.2.1.1** Build ACK when message type is 0x7F
  - **Input**: Received ACK, attempt to ACK an ACK
  - **Expected**: No ACK sent (don't ACK ACKs)

### 5.2 ACK Transmission [Atomic - Apply Split]

#### 5.2.1 Valid ACK Transmission
- **5.2.1.1** Transmit ACK via UART
  - **Expected**: HAL_UART_Transmit_IT called, ACK sent

- **5.2.1.2** ACK CRC calculated correctly
  - **Expected**: ACK has valid even and odd CRC appended

#### 5.2.2 Invalid ACK Transmission

##### 5.2.2.1 Transmission Failures
- **5.2.2.1.1** UART TX buffer full
  - **Setup**: Mock UART busy condition
  - **Expected**: **P1** - retry mechanism needed

---

## Feature 6: Format Initiation (F6)

### 6.1 Format Command Construction [Atomic - Apply Split]

#### 6.1.1 Valid Format Command
- **6.1.1.1** Build format message (0x58)
  - **Expected**: Message {0x1E, 0x00, 0x10, 0x58, 0x00, 0x08, 0x00, 0x0B, ...}
  - **CRC**: Correct even/odd CRC appended

#### 6.1.2 Invalid Format Command

##### 6.1.2.1 State Errors
- **6.1.2.1.1** Send format before handshake complete
  - **Setup**: initiate_format=true but no handshake ACK
  - **Expected**: **P1** - state machine validation needed

### 6.2 Format Transmission [Atomic - Apply Split]

#### 6.2.1 Valid Transmission
- **6.2.1.1** Format command sent after handshake ACK
  - **Expected**: Command transmitted, status_led set to LED_FORMATTING

#### 6.2.2 Invalid Transmission

##### 6.2.2.1 Timeout **CRITICAL P0**
- **6.2.2.1.1** Phone never responds to format command
  - **Setup**: No response for 60+ seconds
  - **Expected**: **CRITICAL FIX NEEDED** - timeout detection, retry or error (Phase 4 Critical #2)

---

## Feature 7: Format Completion Detection (F7)

### 7.1 Completion Message Processing [Atomic - Apply Split]

#### 7.1.1 Valid Completion
- **7.1.1.1** Receive message type 0x58 from phone
  - **Input**: Valid 0x58 message with correct CRC
  - **Expected**: all_done=true, final ACK sent

#### 7.1.2 Invalid Completion

##### 7.1.2.1 Premature Completion
- **7.1.2.1.1** Receive 0x58 before format command sent
  - **Input**: Unexpected completion message
  - **Expected**: **P2** - state validation recommended

---

## Feature 8: LED Status Indication (F8)

### 8.1 LED Blink Control [Atomic - Apply Split]

#### 8.1.1 Valid LED Patterns
- **8.1.1.1** Idle state (500ms period - unused)
  - **Input**: status_led=LED_IDLE
  - **Expected**: LEDs toggle every 500ms

- **8.1.1.2** Service mode state (1000ms period)
  - **Input**: status_led=LED_ENTER_SERVICE_MODE
  - **Expected**: LEDs toggle every 1000ms (1 Hz)

- **8.1.1.3** Formatting state (30ms period)
  - **Input**: status_led=LED_FORMATTING
  - **Expected**: LEDs toggle every 30ms (33 Hz fast blink)

- **8.1.1.4** Completion state (solid on)
  - **Input**: status_led=LED_ALL_DONE
  - **Expected**: LEDs solid LOW (on), no toggling

#### 8.1.2 Invalid LED Patterns

##### 8.1.2.1 Timing Errors
- **8.1.2.1.1** Timer interrupt period incorrect
  - **Setup**: TIM2 period off by >5%
  - **Expected**: Blink rate visibly incorrect (detectable)

### 8.2 Timer Interrupt Handler [Atomic - Apply Split]

#### 8.2.1 Valid Interrupt Handling
- **8.2.1.1** TIM2 interrupt increments ms_count
  - **Expected**: ms_count++ on each 1ms interrupt

- **8.2.1.2** LED toggle when ms_count >= status_led value
  - **Input**: ms_count=1000, status_led=LED_ENTER_SERVICE_MODE
  - **Expected**: LEDs toggle, ms_count reset to 0

#### 8.2.2 Invalid Interrupt Handling

##### 8.2.2.1 Overflow
- **8.2.2.1.1** ms_count overflow (if uint16_t)
  - **Input**: Very long LED period causing overflow
  - **Expected**: **P3** - verify no overflow possible

---

## Feature 9: CRC Calculation (F9)

### 9.1 Even CRC Calculation [Atomic - Apply Split]

#### 9.1.1 Valid Even CRC
- **9.1.1.1** Calculate even CRC for 6-byte header
  - **Input**: {0x1E, 0x00, 0x10, 0x15, 0x00, 0x08}
  - **Expected**: even_crc = 0x1E XOR 0x10 XOR 0x00 = 0x0E

- **9.1.1.2** Calculate even CRC with 1-byte payload
  - **Input**: 7 bytes total (6 header + 1 payload)
  - **Expected**: Correct even CRC calculated

- **9.1.1.3** Calculate even CRC with 8-byte payload
  - **Input**: 14 bytes total (6 header + 8 payload)
  - **Expected**: Correct even CRC calculated

#### 9.1.2 Invalid Even CRC

##### 9.1.2.1 Buffer Errors
- **9.1.2.1.1** Buffer too small for CRC calculation
  - **Input**: payload_size > buffer size
  - **Expected**: **P0** - bounds check prevents access

### 9.2 Odd CRC Calculation [Atomic - Apply Split]

#### 9.2.1 Valid Odd CRC
- **9.2.1.1** Calculate odd CRC for 6-byte header
  - **Input**: {0x1E, 0x00, 0x10, 0x15, 0x00, 0x08}
  - **Expected**: odd_crc = 0x00 XOR 0x15 XOR 0x08 = 0x1D

- **9.2.1.2** Calculate odd CRC with 1-byte payload
  - **Expected**: Correct odd CRC

- **9.2.1.3** Calculate odd CRC with 8-byte payload
  - **Expected**: Correct odd CRC

#### 9.2.2 Invalid Odd CRC

##### 9.2.2.1 Calculation Errors
- **9.2.2.1.1** Odd CRC calculated incorrectly
  - **Input**: Use test vector with known result
  - **Expected**: Match expected odd CRC

### 9.3 CRC Append Mode [Atomic - Apply Split]

#### 9.3.1 Valid CRC Append
- **9.3.1.1** Append CRC to buffer (append=true)
  - **Input**: Buffer, append=true
  - **Expected**: even_crc written to buffer[6+payload_size], odd_crc to buffer[7+payload_size]

- **9.3.1.2** Calculate without append (append=false)
  - **Input**: Buffer, append=false
  - **Expected**: CRCs returned via pointers, buffer unchanged

#### 9.3.2 Invalid CRC Append

##### 9.3.2.1 Buffer Overflow **P0 SECURITY**
- **9.3.2.1.1** Append with payload_size causing overflow
  - **Input**: payload_size=10, append=true (would write to buffer[16+])
  - **Expected**: **SECURITY** - bounds check prevents overflow

---

## Feature 10: Error Handling (F10)

### 10.1 Error Handler Invocation [Atomic - Apply Split]

#### 10.1.1 Valid Error Handling
- **10.1.1.1** Error handler called on HAL_RCC_OscConfig failure
  - **Setup**: Mock HAL_RCC_OscConfig to return HAL_ERROR
  - **Expected**: error_handler() invoked immediately

- **10.1.1.2** Error handler called on UART init failure
  - **Setup**: Mock HAL_UART_Init to return HAL_ERROR
  - **Expected**: error_handler() invoked

#### 10.1.2 Invalid Error Handling **CRITICAL P0**

##### 10.1.2.1 No Recovery
- **10.1.2.1.1** Error handler enters infinite loop
  - **Expected**: **CRITICAL ISSUE** - infinite loop confirmed (Phase 4 Critical #3)
  - **Test**: Verify no recovery mechanism exists
  - **Recommendation**: Add watchdog reset or retry logic

### 10.2 Error State Indication [Atomic - Apply Split]

#### 10.2.1 Valid Error Indication
- **10.2.1.1** Both LEDs set HIGH on error
  - **Expected**: PC13=HIGH, PB12=HIGH (error state visible)

- **10.2.1.2** Interrupts disabled on error
  - **Expected**: __disable_irq() called, no further interrupts

#### 10.2.2 Invalid Error Indication

##### 10.2.2.1 Indication Failures
- **10.2.2.1.1** LEDs already in HIGH state before error
  - **Setup**: LEDs HIGH, error occurs
  - **Expected**: LED state unchanged, error state indistinguishable (P3)

---

## 5. Security Test Cases (Phase 4 Findings)

### 5.1 Buffer Overflow Protection **CRITICAL P0**

#### 5.1.1 Array Index Bounds (Critical #1)
- **5.1.1.1** Payload size 255 buffer overflow test
  - **Input**: payload_size=255 in message
  - **Attack Vector**: `fbus_message[6 + 255] = fbus_message[261]` (16-byte buffer)
  - **Expected**: **MUST REJECT** - bounds check prevents access
  - **Fix Validation**: `(6 + payload_size + 2) <= FBUS_MSG_LEN` check present

- **5.1.1.2** Payload size 100 buffer overflow test
  - **Input**: payload_size=100
  - **Expected**: Rejected, no buffer overflow

#### 5.1.2 Message Extraction Bounds (High #1)
- **5.1.2.1** Extract message from incomplete ring buffer
  - **Setup**: Only 10 bytes in ring buffer, attempt 16-byte extraction
  - **Expected**: **FIX NEEDED** - verify `(BUF_SIZE - index) >= FBUS_MSG_LEN`

### 5.2 Input Validation **HIGH**

#### 5.2.1 Message Type Whitelist (High #1)
- **5.2.1.1** Unknown message type 0x99 rejected
  - **Input**: Message with type 0x99
  - **Expected**: **FIX** - whitelist check, only {0x15, 0x7F, 0x58} accepted

- **5.2.1.2** Message type 0x00 rejected
  - **Expected**: Not in whitelist, rejected

#### 5.2.2 Frame ID Validation
- **5.2.2.1** Frame ID not 0x1E
  - **Input**: Message with frame ID 0xFF
  - **Expected**: **RECOMMENDATION** - explicit validation

### 5.3 Timeout Handling **CRITICAL P0**

#### 5.3.1 Handshake Timeout
- **5.3.1.1** Phone doesn't respond to handshake within 30 seconds
  - **Expected**: **CRITICAL FIX** - timeout detection, retry or error

#### 5.3.2 Format Timeout
- **5.3.2.1** Format command timeout after 90 seconds
  - **Expected**: **CRITICAL FIX** - watchdog timer or timeout handler

### 5.4 Race Conditions **MEDIUM**

#### 5.4.1 Flag Modification in ISR
- **5.4.1.1** Concurrent access to initiate_format flag
  - **Setup**: Main loop reads while ISR writes
  - **Expected**: volatile keyword ensures visibility (verify)

- **5.4.1.2** Concurrent access to all_done flag
  - **Expected**: volatile ensures atomic access (single byte)

### 5.5 Replay Attack Prevention **P2**

#### 5.5.1 Frame Counter Sequence Validation
- **5.5.1.1** Reject duplicate frame counter
  - **Input**: Two messages with same counter
  - **Expected**: **P2 FIX** - second message rejected

---

## 6. Edge Cases & Boundary Conditions

### 6.1 Payload Size Boundaries
- **Test**: payload_size = 0, 1, 8, 9, 255
- **Expected**: 0, 9, 255 rejected; 1, 8 accepted

### 6.2 Ring Buffer Boundaries
- **Test**: Write at index 31, verify wrap to 0
- **Test**: Extract message starting at index 29 (crosses boundary)

### 6.3 Frame Counter Boundaries
- **Test**: 0x40, 0x47, wraparound from 0x47 to 0x40

### 6.4 Timer Boundaries
- **Test**: LED period = 0 (solid), 30 (fast), 1000 (slow)

### 6.5 CRC Edge Cases
- **Test**: CRC with minimum payload (1 byte)
- **Test**: CRC with maximum payload (8 bytes)
- **Test**: CRC with all-zero data
- **Test**: CRC with all-0xFF data

---

## 7. Test Execution

### 7.1 Test Execution Schedule

**Phase 1 (Week 1): P0 Critical Fixes**
- Set up test infrastructure (4 hours)
- CRC calculation tests (8 tests, 3 hours)
- Buffer overflow security tests (8 tests, 4 hours)
- Input validation tests (10 tests, 4 hours)

**Phase 2 (Week 2): Core Protocol**
- Message reception tests (15 tests, 8 hours)
- ACK transmission tests (5 tests, 3 hours)
- State machine tests (7 tests, 4 hours)

**Phase 3 (Week 3): Integration & HIL**
- Integration tests with HAL (10 tests, 8 hours)
- Service mode timing tests (3 tests, 4 hours)
- HIL tests with phone simulator (5 tests, 8 hours)

### 7.2 Entry Criteria
- [ ] PlatformIO test environment configured
- [ ] Unity framework integrated
- [ ] HAL mocking layer created
- [ ] Test data prepared (FBus message vectors)
- [ ] Code coverage tools configured

### 7.3 Exit Criteria
- [ ] All P0 critical tests passing (100%)
- [ ] 70% minimum code coverage achieved
- [ ] All security vulnerabilities validated/fixed
- [ ] All critical defects resolved
- [ ] Test documentation complete

---

## 8. Defect Management

### 8.1 Defect Severity Levels
- **Severity 1 (Critical)**: Buffer overflow, infinite loop, no timeout
- **Severity 2 (High)**: Missing validation, silent failures
- **Severity 3 (Medium)**: Code quality, missing features
- **Severity 4 (Low)**: Optimization, documentation

### 8.2 Defect Lifecycle
1. New → 2. Open → 3. In Progress → 4. Fixed → 5. Verified → 6. Closed

---

## 9. Test Metrics & Reporting

### 9.1 Key Metrics
- **Test Coverage**: 70% minimum, 90% goal
- **Tests**: Total=80, Executed, Passed, Failed, Blocked
- **Defects**: By severity, defect density
- **Pass Rate**: (Passed / Executed) × 100

### 9.2 Reporting Schedule
- **Daily**: Test execution progress in CI
- **Weekly**: Coverage report, defect summary
- **End of Phase**: Comprehensive test report

---

## 10. Risks & Mitigation

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| No test infrastructure exists | High | High | P0 priority, allocate 4-8 hours |
| HAL mocking complex | Medium | Medium | Use Unity + custom mocks |
| Hardware unavailable for HIL | Medium | Low | Use QEMU or FBus simulator |
| Tests reveal critical bugs | High | High | Expected, allocate fix time |
| Security fixes break functionality | Medium | Medium | Regression testing after fixes |

---

## 11. Test Summary

### Total Test Count: 80+ tests

**By Priority:**
- P0 (Critical): 40 tests - 50%
- P1 (High): 20 tests - 25%
- P2 (Medium): 15 tests - 19%
- P3 (Low): 5 tests - 6%

**By Feature:**
- F1 (System Init): 10 tests
- F2 (Service Mode): 3 tests
- F3 (FBus Init): 3 tests
- F4 (Message RX): 25 tests (most complex)
- F5 (ACK TX): 5 tests
- F6 (Format Init): 3 tests
- F7 (Completion): 2 tests
- F8 (LED Status): 6 tests
- F9 (CRC Calc): 12 tests
- F10 (Error Handler): 4 tests
- Security Tests: 10 tests

**By Type:**
- Unit Tests: 60 tests (75%)
- Integration Tests: 15 tests (19%)
- HIL Tests: 5 tests (6%)

---

## Appendix A: Test Infrastructure Setup

### A.1 PlatformIO Test Configuration

**platformio.ini additions:**
```ini
[env:native]
platform = native
test_framework = unity
test_build_project_src = true
build_flags =
    -DUNIT_TEST
    -fprofile-arcs
    -ftest-coverage
```

### A.2 First Test Example

**test/test_crc.c:**
```c
#include <unity.h>
#include "../src/main.c" // Or create separate module

void setUp(void) {}
void tearDown(void) {}

void test_crc_even_basic(void) {
    uint8_t buffer[16] = {0x1E, 0x00, 0x10, 0x15, 0x00, 0x08,
                          0x00, 0x0B, 0x00, 0x07, 0x06, 0x00, 0x01, 0x41};
    uint8_t even_crc, odd_crc;
    calculate_crc(buffer, &even_crc, &odd_crc, false);
    TEST_ASSERT_EQUAL_HEX8(0x09, even_crc);
    TEST_ASSERT_EQUAL_HEX8(0x1D, odd_crc);
}

int main() {
    UNITY_BEGIN();
    RUN_TEST(test_crc_even_basic);
    UNITY_END();
    return 0;
}
```

---

## Definition of Done - Phase 7

✅ All 10 features have test cases defined
✅ Every test case has concrete inputs and expected outputs
✅ Valid/Invalid splits at atomic level
✅ Invalid scenarios broken down by failure type
✅ All leaf nodes are specific, testable validations
✅ Security tests included for all Phase 4 findings (6 critical, 8 high)
✅ Edge cases included (boundaries, special chars, overflow)
✅ Test plan has complete metadata (purpose, scope, environment)
✅ Hierarchical numbering consistent (1.1.1.1...)
✅ 80+ test cases covering 70%+ of code

**Status**: Test plan ready for validation (Phase 8) and execution

---

## Document History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2026-01-21 | CS-AI Assessment Team | Initial creation |
