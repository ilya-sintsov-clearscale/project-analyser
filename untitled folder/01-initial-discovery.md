# Phase 1: Initial Discovery & Setup

**Project:** WSODFix - Nokia Symbian Phone Repair Tool
**Date:** 2026-01-21
**Status:** Complete

---

## Executive Summary

WSODFix is an embedded firmware project designed to repair Nokia mobile phones (N-Gage, N-Gage QD) affected by the White Screen of Death (WSOD) issue. The solution uses a STM32F103C8 microcontroller ("Blue Pill" board) to communicate with the phone via the FBus protocol and format the user area memory to restore functionality.

**Key Characteristics:**
- **Project Type:** Embedded firmware / Hardware repair tool
- **Primary Language:** C
- **Framework:** STM32Cube HAL (Hardware Abstraction Layer)
- **Platform:** PlatformIO build system
- **Hardware:** STM32F103C8 microcontroller (ARM Cortex-M3)
- **Protocol:** Nokia FBus (proprietary serial communication)

---

## 1. Project Type & Technology Stack

### Project Classification
- **Type:** Embedded firmware for STM32 microcontroller
- **Domain:** Hardware repair / Phone service tool
- **Architecture:** Bare-metal embedded (no OS)

### Primary Technologies

| Component | Technology | Version/Details |
|-----------|-----------|-----------------|
| **Language** | C | C99/C11 standard |
| **Platform** | STM32F103C8 | ARM Cortex-M3, 72MHz |
| **Framework** | STM32Cube HAL | ST official HAL library |
| **Build System** | PlatformIO | Modern embedded development platform |
| **Upload Protocol** | ST-Link | Standard STM32 debug/flash interface |

### Key Dependencies

**Build Configuration (`platformio.ini`):**
- Platform: `ststm32`
- Framework: `stm32cube`
- Board: `genericSTM32F103C8`
- Compiler flags: `-O2`, `-mcpu=cortex-m3`, `-mthumb`
- Warnings: `-Wall`, `-Wextra`

**Hardware Abstraction Layer (HAL):**
- `stm32f1xx_hal.h` - Core HAL library
- `stm32f1xx_hal_tim.h` - Timer functionality
- UART/USART peripheral drivers
- GPIO peripheral drivers
- Clock and system configuration

**No External Dependencies:** Project is self-contained with ST HAL only.

---

## 2. Project Structure Analysis

### Directory Tree

```
project/
├── .media/              # Documentation images/screenshots
├── docs/                # Hardware schematics and cable diagrams
│   ├── WSODFix.pdf
│   └── Nokia_N-Gage_cable.pdf
├── dslogic/             # Logic analyzer captures
├── firmware/            # (Placeholder directory)
├── fritzing/            # PCB/circuit board design files
├── include/             # Header files (empty placeholder)
├── lib/                 # External libraries (empty placeholder)
├── src/                 # Source code (MAIN CODE LOCATION)
│   ├── main.c                    # Main firmware (580 lines)
│   ├── stm32f1xx_hal_conf.h      # HAL configuration
│   └── system_stm32f1xx.c        # System/clock initialization
├── test/                # Test directory (placeholder)
├── .gitignore
├── .travis.yml          # CI configuration
├── LICENSE.md           # MIT License
├── platformio.ini       # Build configuration
└── README.md            # Project documentation
```

### Entry Points

**Primary Entry Point:**
- File: `/project/src/main.c:50`
- Function: `int main(void)`

**Execution Flow:**
```c
main()
  ├── system_init()          // Initialize MCU, clocks, GPIO, UART, timers
  ├── service_mode_init()    // Enter phone service mode via GPIO pulses
  ├── comm_init()            // Start FBus communication
  └── while(1) {}            // Infinite loop (interrupt-driven)
```

**Interrupt Handlers (Event-Driven Architecture):**
- `HAL_UART_RxCpltCallback()` - Process incoming FBus messages from phone
- `HAL_UART_TxCpltCallback()` - Handle post-transmission actions (initiate format)
- `HAL_TIM_PeriodElapsedCallback()` - LED status indicator updates
- `TIM2_IRQHandler()`, `TIM4_IRQHandler()`, `USART3_IRQHandler()` - Hardware interrupts

### Configuration Files

| File | Purpose | Location |
|------|---------|----------|
| `platformio.ini` | Build configuration, compiler flags | Root |
| `stm32f1xx_hal_conf.h` | HAL module selection | `src/` |
| `.travis.yml` | CI/CD build automation | Root |
| `.gitignore` | Version control ignore rules | Root |

**No runtime configuration files** (embedded system - all config is compile-time)

---

## 3. Core Features & Functionality

### Main Features

1. **Service Mode Entry (GPIO Control)**
   - Location: `src/main.c:189-206`
   - Sends specific timing pulses to phone battery contacts
   - Pulse sequence: 10s wait → 987ms HIGH → 849ms LOW → 592ms HIGH → 5s wait
   - Enters phone into service/flashing mode

2. **FBus Protocol Communication**
   - Location: `src/main.c:59-162` (RX callback), `src/main.c:208-228` (init)
   - Bidirectional serial protocol at 115,200 baud (8N1)
   - Message structure: Header (6 bytes) + Payload (0-8 bytes) + CRC (2 bytes)
   - Frame synchronization using `0x55` bytes
   - Frame ID: `0x1E` (FBus cable communication)

3. **Message Processing & State Machine**
   - Ring buffer for incoming data (32 bytes)
   - Message type handlers:
     - `0x7F` - Acknowledgment (no action)
     - `0x58` - Format complete notification
     - `0x15` - Handshake (triggers format initiation)
   - Frame counter tracking (0x40-0x47 with rollover)

4. **CRC Validation**
   - Location: `src/main.c:230-254`
   - XOR-based checksum (even/odd byte separation)
   - Validates message integrity before processing

5. **User Area Formatting**
   - Location: `src/main.c:164-187` (TX callback)
   - Sends format command (message type `0x58`)
   - Payload: `00 0B 00 07 06 00 01 41` (observed from professional flasher)
   - Formatting duration: ~40-50 seconds

6. **Visual Feedback (LED Status)**
   - Location: `src/main.c:469-495` (timer callback)
   - LED blink patterns:
     - Idle: 500ms toggle
     - Entering service mode: 1000ms toggle
     - Formatting: 30ms toggle (fast blink)
     - Complete: Solid ON (no toggle)
   - Two LEDs: PC13 (onboard) and PB12 (external optional)

7. **Error Handling**
   - Location: `src/main.c:378-384`
   - Disables interrupts on critical errors
   - Sets LEDs to solid state
   - Enters infinite loop (safe failure mode)

### Hardware Interfaces

**GPIO Pins:**
- `PC13` - Onboard LED (status indicator)
- `PB12` - External LED (optional, mirrors PC13)
- `PB1` - Vpp voltage control (phone power/service mode)
- `PB10` - USART3 TX (FBus communication)
- `PB11` - USART3 RX (FBus communication)

**Peripherals:**
- **USART3:** FBus serial communication (115,200 baud, 8N1)
- **TIM2:** LED blink timing (1ms tick)
- **TIM4:** System tick for HAL_Delay (1kHz)

**Clock Configuration:**
- HSE: 8MHz external crystal
- PLL: 9x multiplier → 72MHz system clock
- AHB: 72MHz, APB1: 36MHz, APB2: 72MHz

---

## 4. Build & Run Instructions

### Prerequisites

**Required Software:**
- [PlatformIO Core](http://docs.platformio.org/page/core.html)
- Python 3.x (for PlatformIO)

**Required Hardware:**
- STM32F103C8 "Blue Pill" board
- ST-Link V2 programmer
- UFS flashing cable or custom cable (see `docs/Nokia_N-Gage_cable.pdf`)
- RJ45 Ethernet jack + breakout board
- Optional: 1kΩ and 10kΩ resistors for voltage divider
- Optional: External LED + resistor

### Build Commands

```bash
# Navigate to project directory
cd /Users/ilyasintsov/projects/CS-AI/project

# Build the firmware
platformio run

# Upload to STM32 (requires ST-Link connected)
platformio run --target upload

# Clean build artifacts
platformio run --target clean
```

### Expected Build Output

**Success Indicators:**
- No compilation errors
- Binary output: `.pio/build/genericSTM32F103C8/firmware.bin`
- Firmware size: ~20-30KB (well within 64KB flash limit)

### Running the Firmware

**Hardware Setup:**
1. Connect ST-Link to Blue Pill board (SWDIO, SWCLK, GND, 3.3V)
2. Connect RJ45 cable to Blue Pill pins (see schematic in README)
3. Connect USB cable for power (must supply sufficient current for phone + MCU)

**Operational Procedure:**
1. Upload firmware to STM32
2. Connect UFS cable to phone battery contacts
3. Attach cable to RJ45 connector on WSODFix
4. Power on via USB
5. **LED blinks 1s rate** for ~20s (entering service mode)
6. **LED blinks 30ms rate** (formatting in progress)
7. **LED solid ON** (formatting complete - ~40-50s total)
8. Disconnect phone and attempt boot

**CRITICAL WARNING:** Only use on phones with WSOD - do not test on working phones. Failed formatting may brick the device permanently.

---

## 5. Testing Infrastructure

### Existing Tests

**Test Directory Status:**
- Location: `/project/test/`
- Contents: `README` file only (placeholder)
- **No automated tests currently exist**

### Test Framework Detection

**No test frameworks found:**
- No Unity (common embedded C test framework)
- No CMock or CppUTest
- No test runner scripts

### Coverage Assessment

**Current Test Coverage: 0%**

**Reason:** This is a hardware-dependent embedded firmware project. Traditional unit testing is challenging without:
- Hardware simulation/mocking
- STM32 HAL mocking framework
- Logic analyzer or hardware-in-the-loop (HIL) test setup

### Testing Approach Used

**Manual/Hardware Testing:**
- Based on README: "100% functional" claimed
- Tested on Nokia N-Gage (NEM-4) and N-Gage QD (RH-29)
- Validation via logic analyzer (screenshots in `.media/logic-analyser.jpg`)
- Reverse-engineered from professional flashing equipment

**CI/CD:**
- Travis CI configured (`.travis.yml`)
- Likely validates build process only (no runtime tests)

---

## 6. Dependencies Assessment

### Core Dependencies

**STM32 HAL Library:**
- Vendor: STMicroelectronics
- Type: Hardware Abstraction Layer
- Status: **Stable** (official vendor library)
- Security: **Low risk** (hardware drivers, no network exposure)

**PlatformIO Platform:**
- Package: `platform = ststm32`
- Purpose: Build toolchain, compiler, linker
- Status: **Actively maintained**
- Security: **Low risk** (development tool)

### Dependency Vulnerabilities

**Security Scan Results:**
- **No external dependencies** beyond ST HAL (embedded firmware)
- **No package manager vulnerabilities** (no npm/pip/cargo)
- **No known CVEs** in STM32 HAL for this use case

**Risk Assessment:**
- **Low overall risk** - No network connectivity, no external APIs
- **Single hardware target** - No cross-platform attack surface
- **Proprietary protocol** - FBus not internet-exposed

### Deprecated Dependencies

**None identified.** ST HAL is actively maintained, and STM32F103 is a mature, widely-used chip.

---

## 7. Documentation Assessment

### Existing Documentation

| Document | Location | Quality | Coverage |
|----------|----------|---------|----------|
| **README.md** | Root | **Excellent** | Comprehensive overview, protocol details, hardware setup |
| **Hardware Schematics** | `docs/WSODFix.pdf` | **Good** | Circuit diagram with RJ45 pinout |
| **Cable Diagrams** | `docs/Nokia_N-Gage_cable.pdf` | **Good** | UFS cable pinout for N-Gage |
| **Code Comments** | `src/main.c` | **Moderate** | Function headers, critical sections documented |
| **Protocol Docs** | README.md | **Excellent** | FBus message structure reverse-engineered |

### Documentation Strengths

1. **Protocol Documentation:**
   - Complete FBus message structure breakdown
   - Frame counter mechanism explained
   - CRC calculation documented
   - Message exchange sequence captured

2. **Hardware Documentation:**
   - Complete schematic with voltage divider
   - GPIO pin mappings clear
   - RJ45 pinout documented

3. **Operational Instructions:**
   - Step-by-step usage guide
   - LED status indicators explained
   - Safety warnings included

### Documentation Gaps

1. **Code Architecture:**
   - No high-level state machine diagram
   - No call graph or sequence diagrams
   - Interrupt-driven flow not explicitly documented

2. **Testing Documentation:**
   - No test cases documented
   - No validation criteria beyond "works on 2 phone models"
   - No failure mode analysis

3. **Troubleshooting:**
   - Limited failure scenarios covered
   - No debugging guide for failed formatting attempts
   - No error code explanations

4. **Development Documentation:**
   - No contribution guidelines (beyond CONTRIBUTING.md placeholder)
   - No coding standards documented
   - No development environment setup guide

---

## 8. Key Risks & Concerns Identified

### Critical Risks

1. **Single Point of Failure:**
   - If formatting fails mid-process, phone may be permanently bricked
   - No rollback mechanism
   - No verification before format starts
   - **Severity:** CRITICAL

2. **Limited Error Recovery:**
   - `error_handler()` just hangs infinitely
   - No diagnostic output
   - Cannot distinguish between different failure modes
   - **Severity:** HIGH

3. **Hardcoded Protocol Values:**
   - Format command payload is magic numbers from reverse engineering
   - No documentation of payload meaning: `00 0B 00 07 06 00 01 41`
   - Frame counter logic not fully understood (see README: "I do not know if it is mandatory")
   - **Severity:** MEDIUM

### Security Concerns

4. **No Input Validation:**
   - FBus messages processed without robust validation
   - Payload size checked (0-8 bytes) but content not validated
   - CRC validation is only integrity check
   - **Severity:** MEDIUM (mitigated by closed system)

5. **Buffer Overflow Risks:**
   - Ring buffer size fixed at 32 bytes
   - FBus message extraction at `src/main.c:88-97` uses index wrapping
   - Potential off-by-one if buffer logic incorrect
   - **Severity:** MEDIUM

### Technical Debt

6. **Unused Variables/Code:**
   - `status_led` variable modified but TIM2 callback uses it
   - `all_done` flag set but only checked once
   - Some callback functions have minimal logic
   - **Severity:** LOW

7. **No Modularity:**
   - All code in single `main.c` file (580 lines)
   - FBus protocol could be separate module
   - HAL init could be separate file
   - **Severity:** LOW (acceptable for small embedded projects)

### Hardware Dependencies

8. **Timing-Critical Operations:**
   - Service mode entry relies on precise GPIO timing (987ms, 849ms, 592ms)
   - No tolerance documentation
   - No feedback mechanism to verify service mode entry
   - **Severity:** MEDIUM

9. **Power Supply Requirements:**
   - README warns: "Make sure USB port can supply sufficient power"
   - No power budget calculation provided
   - No voltage monitoring
   - **Severity:** MEDIUM

---

## 9. Project Complexity Assessment

### Complexity Metrics

| Metric | Value | Assessment |
|--------|-------|------------|
| **Total Source Files** | 3 | Low |
| **Lines of Code (main.c)** | 580 | Small |
| **Functions** | ~20 | Low |
| **Interrupt Handlers** | 6 | Moderate |
| **State Variables** | 6 static | Low |
| **External Dependencies** | 1 (ST HAL) | Very Low |

### Code Complexity

**Cyclomatic Complexity:**
- `main()`: **Low** (linear flow)
- `HAL_UART_RxCpltCallback()`: **Moderate** (nested loops, multiple conditions)
- `calculate_crc()`: **Low** (simple loop)
- `system_init()`: **High** (many HAL config calls, multiple error checks)

**Maintainability Index:** **Good** (small codebase, clear purpose)

---

## 10. Compatible Hardware

### Tested Devices

According to README, successfully tested on:
1. **Nokia N-Gage** (NEM-4)
2. **Nokia N-Gage QD** (RH-29)

### Potential Compatibility

**Likely compatible** with other Symbian phones using:
- Same FBus protocol
- Same service mode entry method
- Same user area formatting command

**Unknown compatibility** without testing:
- Other Nokia Nseries phones
- Nokia communicators
- Different Symbian OS versions

---

## 11. Next Steps (Phase 2 Preparation)

### Areas for Phase 2 (Architecture Review)

1. **Create Architecture Diagram:**
   - State machine for FBus communication
   - Interrupt flow diagram
   - Hardware interface diagram

2. **Protocol Deep Dive:**
   - Document all FBus message types
   - Sequence diagrams for message exchange
   - Timing diagrams for GPIO pulses

3. **Failure Mode Analysis:**
   - What happens if phone doesn't respond?
   - What happens if CRC fails repeatedly?
   - What happens if formatting times out?

### Areas for Phase 4 (Security Assessment)

1. **Buffer Safety Review:**
   - Ring buffer index bounds checking
   - Array access validation
   - Integer overflow potential

2. **Error Handling Robustness:**
   - Timeout mechanisms
   - Watchdog timer usage
   - Graceful degradation

### Areas for Phase 7 (Test Plan)

1. **Hardware Test Scenarios:**
   - Valid phone connected
   - No phone connected
   - Phone disconnected mid-operation
   - Invalid FBus messages
   - Timing variations

2. **Protocol Test Cases:**
   - CRC validation tests
   - Frame counter edge cases (0x47 → 0x40 rollover)
   - Message type handling

---

## 12. Definition of Done - Phase 1 Checklist

- [x] **Project type identified:** Embedded firmware (STM32)
- [x] **Primary language identified:** C
- [x] **Framework identified:** STM32Cube HAL + PlatformIO
- [x] **Dependencies listed:** ST HAL only
- [x] **Entry points identified:** `main.c:50`, interrupt handlers
- [x] **Directory structure documented:** See Section 2
- [x] **Build instructions documented:** See Section 4
- [x] **Run instructions documented:** See Section 4
- [x] **Existing tests assessed:** None found (0% coverage)
- [x] **Documentation reviewed:** Excellent README, good schematics
- [x] **Key risks identified:** See Section 8 (9 risks documented)
- [x] **Complexity assessed:** Low-moderate complexity

---

## Appendix A: File Manifest

### Source Files (src/)

| File | Lines | Purpose |
|------|-------|---------|
| `main.c` | 580 | Main firmware logic, FBus protocol, hardware init |
| `stm32f1xx_hal_conf.h` | ~500 | HAL module configuration (enables UART, GPIO, TIM) |
| `system_stm32f1xx.c` | ~200 | System/clock initialization (boilerplate) |

### Configuration Files

| File | Purpose |
|------|---------|
| `platformio.ini` | Build system configuration |
| `.travis.yml` | CI/CD pipeline (build-only tests) |
| `.gitignore` | Version control ignore rules |

### Documentation Files

| File | Type | Purpose |
|------|------|---------|
| `README.md` | Markdown | Main project documentation |
| `LICENSE.md` | Text | MIT License |
| `docs/WSODFix.pdf` | PDF | Hardware schematic |
| `docs/Nokia_N-Gage_cable.pdf` | PDF | UFS cable pinout |

---

## Appendix B: Key Code Locations

### Critical Functions

| Function | Location | Purpose |
|----------|----------|---------|
| `main()` | `main.c:50` | Entry point |
| `system_init()` | `main.c:256` | MCU initialization (300 lines) |
| `service_mode_init()` | `main.c:189` | Enter phone service mode |
| `comm_init()` | `main.c:208` | Start FBus communication |
| `calculate_crc()` | `main.c:230` | XOR checksum calculation |
| `error_handler()` | `main.c:378` | Fatal error handler |

### Interrupt Callbacks

| Callback | Location | Trigger |
|----------|----------|---------|
| `HAL_UART_RxCpltCallback()` | `main.c:59` | UART byte received |
| `HAL_UART_TxCpltCallback()` | `main.c:164` | UART transmission complete |
| `HAL_TIM_PeriodElapsedCallback()` | `main.c:469` | Timer tick (LED update) |

---

**Phase 1 Status:** ✅ COMPLETE
**Next Phase:** [Phase 2: Architecture & Design Review](02-architecture-review.md)
**Estimated Phase 2 Duration:** 3-6 hours
