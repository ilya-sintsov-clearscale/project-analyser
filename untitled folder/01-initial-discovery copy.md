# Phase 1: Initial Discovery & Setup

## Project Overview

**Project Name:** WSODFix

**Project Type:** Embedded firmware

**Description:** Repair tool for Symbian Nokia phones (N-Gage, N-Gage QD) affected by White Screen of Death (WSOD). Formats internal memory via FBus protocol using STM32F103C8 microcontroller.

**Primary Language:** C

**Framework:** STM32Cube HAL (Hardware Abstraction Layer)

**Platform:** PlatformIO for STM32

## Technology Stack

### Hardware Target
- **Microcontroller:** STM32F103C8 (ARM Cortex-M3, "Blue Pill" board)
- **Clock:** 72 MHz (HSE with PLL)
- **Communication:** UART3 at 115200 baud (FBus protocol)
- **GPIO:** LED status indicators, service mode trigger pin
- **Timers:** TIM2 (LED control), TIM4 (system tick)

### Build System
- **Platform:** PlatformIO
- **Framework:** stm32cube
- **Board:** genericSTM32F103C8
- **Upload Protocol:** ST-Link
- **Debug Tool:** ST-Link
- **Build Flags:** `-O2`, ARM Cortex-M3 flags, warnings enabled

### External Dependencies
- STM32F1xx HAL Driver (via framework)
- CMSIS (Cortex Microcontroller Software Interface Standard)

## Repository Structure

```
/project/
├── src/                      - Source code
│   ├── main.c                - Main firmware (580 lines)
│   ├── stm32f1xx_hal_conf.h  - HAL configuration
│   └── system_stm32f1xx.c    - System initialization
├── include/                  - Header files
│   └── README                - Include directory info
├── lib/                      - Libraries (empty, using framework libs)
│   └── README                - Library directory info
├── test/                     - Test directory (empty)
│   └── README                - Test directory info
├── docs/                     - Documentation
│   ├── Nokia_N-Gage_cable.pdf - Cable schematics
│   └── WSODFix.pdf            - Circuit schematic
├── firmware/                 - Compiled binaries (not analyzed)
├── dslogic/                  - Logic analyzer captures
├── fritzing/                 - PCB design files
├── .media/                   - Images and media
├── platformio.ini            - PlatformIO configuration
├── .travis.yml               - CI configuration (Travis CI)
├── README.md                 - Project documentation
├── LICENSE.md                - MIT License
└── .gitignore                - Git ignore rules
```

## Entry Points

**Main Entry:** `/project/src/main.c:50` - `int main(void)`

**Execution Flow:**
1. `system_init()` - Initialize clocks, GPIO, UART, timers
2. `service_mode_init()` - Enter phone service mode (GPIO pulse sequence)
3. `comm_init()` - Send FBus synchronization and handshake
4. Infinite loop with interrupt-driven communication

**Key Interrupt Handlers:**
- `HAL_UART_RxCpltCallback()` - FBus message reception and parsing
- `HAL_UART_TxCpltCallback()` - Initiate format command after handshake
- `HAL_TIM_PeriodElapsedCallback()` - LED status updates

## Key Features

### 1. FBus Protocol Implementation
- **Location:** `/project/src/main.c:59-162`
- Bi-directional serial protocol at 115200 baud, 8N1
- Message structure: Header (6 bytes) + Payload (0-8 bytes) + CRC (2 bytes)
- Frame counter handling (0x40-0x47 range with overflow)
- Even/odd XOR checksum validation

### 2. Service Mode Entry
- **Location:** `/project/src/main.c:189-206`
- GPIO pulse sequence on PB1:
  - 10s delay
  - HIGH for 987ms
  - LOW for 849ms
  - HIGH for 592ms
  - LOW for 5s
- Puts phone into service/flashing mode

### 3. User Area Format
- **Location:** `/project/src/main.c:167-187`
- Sends FBus command 0x58 with payload
- 40-50 second wait for completion
- Format success indicated by phone response

### 4. LED Status Indication
- **Location:** `/project/src/main.c:469-495`
- PC13 and PB12: Status LEDs
- Patterns:
  - 500ms: Idle (unused)
  - 1000ms: Entering service mode
  - 30ms: Formatting in progress
  - Solid: Completed successfully

### 5. Ring Buffer for Message Parsing
- **Location:** `/project/src/main.c:65-154`
- 32-byte circular buffer for UART reception
- Searches for FBus frame ID (0x1E)
- Extracts and validates 16-byte messages

## Build, Run, Test Commands

### Build
```bash
platformio run
```

### Upload to Hardware
```bash
platformio run --target upload
```

### Clean Build
```bash
platformio run --target clean
```

### CI/CD
- **Travis CI:** Builds on push (Python 3.6 environment)
- **Command:** `platformio run`

### Test Execution
**Status:** No automated tests exist
- `/project/test/` directory contains only README
- Manual testing required with physical hardware

## Development Environment Setup

### Prerequisites
1. PlatformIO Core installed
2. ST-Link programmer/debugger
3. STM32F103C8 "Blue Pill" board
4. UFS flashing cable or custom cable (see `/project/docs/Nokia_N-Gage_cable.pdf`)
5. Nokia N-Gage or N-Gage QD phone (WSOD-affected)

### Setup Steps
```bash
# Install PlatformIO
pip install -U platformio

# Navigate to project
cd /project

# Build firmware
platformio run

# Connect ST-Link to Blue Pill board
# Upload firmware
platformio run --target upload
```

### Runtime Setup
1. Connect UFS cable to phone battery contacts
2. Attach cable to RJ45 connector on device
3. Connect USB cable (must supply sufficient power)
4. Device automatically starts repair sequence

## Dependencies

### Framework Dependencies
- **ststm32 platform** - STM32 development platform
- **stm32cube framework** - STM32 HAL drivers
  - stm32f1xx_hal.h
  - stm32f1xx_hal_tim.h
  - stm32f1xx_hal_uart.h
  - stm32f1xx_hal_gpio.h
  - stm32f1xx_hal_rcc.h

### Build Dependencies
- **PlatformIO** - Build system and package manager
- **GCC ARM Embedded** - ARM Cortex-M compiler (managed by PlatformIO)

### Hardware Dependencies
- External 8 MHz crystal oscillator (HSE)
- Voltage regulator (3.3V for logic, optional voltage divider for Vpp)

## Current Build Status

**Build Status:** Not attempted in this environment (requires PlatformIO installation)

**Expected Result:** Build should succeed based on:
- Travis CI badge shows passing status
- No obvious syntax errors in code
- Standard STM32Cube HAL usage patterns
- PlatformIO configuration appears valid

## Testing Status

**Existing Tests:** None

**Test Directory:** `/project/test/` exists but empty

**Test Coverage:** 0%

**Test Infrastructure:** None configured

**Validation Method:** Manual hardware testing only
- Requires physical phone with WSOD
- Success indicated by LED going solid after 40-50 seconds
- Phone should boot after successful format

## Known Issues and Blockers

### From Code Review

1. **No Input Validation**
   - `/project/src/main.c:101-104` - Invalid payload size silently ignored
   - No bounds checking on ring buffer extraction

2. **Hardcoded Values**
   - GPIO pins hardcoded throughout
   - FBus message payloads hardcoded
   - No configuration file or defines header

3. **No Error Recovery**
   - `/project/src/main.c:378-384` - Error handler infinite loops
   - No retry mechanism for failed operations
   - No timeout handling for phone responses

4. **Debug Limitations**
   - No debug output capability
   - All debugging requires logic analyzer
   - No status reporting beyond LEDs

### Documentation Gaps
- No unit test examples
- No simulation/testing without hardware
- FBus protocol partially reverse-engineered (no official spec)

## Definition of Done - Phase 1

✅ Application structure fully documented
✅ All dependencies identified and listed
✅ Project type and technology stack documented
✅ Entry points and execution flow mapped
✅ Key features identified and located
✅ Build/run/test commands documented
✅ Setup instructions created
⚠️  Build not attempted (requires specialized embedded toolchain)
⚠️  Runtime verification not possible (requires hardware)

**Note:** This is an embedded firmware project requiring physical hardware for execution. Full build/run verification deferred pending environment setup.

## Next Steps

Phase 2: Architecture & Design Review
- Map hardware component relationships
- Document FBus protocol state machine
- Analyze interrupt-driven architecture
- Review HAL usage patterns
- Identify design patterns
