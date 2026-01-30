# Codebase Review & Test Plan Framework

A comprehensive, 11-phase framework for systematically reviewing codebases and creating professional test documentation.

**Language-agnostic** • **LLM-optimized** • **Production-ready**

---

## Quick Start

### For Humans
1. **Fill out:** `PROJECT-CONTEXT.md` with your project details
2. **Follow:** `docs/CHECKLIST.md` - Master workflow checklist (11 phases)
3. **Reference:** Detailed guides in `docs/` folder as needed

### For LLM Assistants (Claude, ChatGPT, etc.)
1. **Read first:** `START.md` - Primary LLM instructions
2. **Then read:** `PROJECT-CONTEXT.md` - Project-specific context
3. **Follow:** Phase guides in `docs/[01-11]-*.md`

---

## What This Framework Does

- ✅ Systematically review any codebase (any language/stack)
- ✅ Identify all features and functionality
- ✅ Assess security vulnerabilities (OWASP Top 10)
- ✅ Create comprehensive, hierarchical test plans
- ✅ Validate completeness through 249-item checklist
- ✅ Produce professional documentation for stakeholders

---

## Documentation Structure

```
/
├── START.md              → LLM primary instructions (start here for AI)
├── README.md             → This file (project overview)
├── PROJECT-CONTEXT.md    → Fill this out with your project details
├── .llmignore            → Files to ignore during LLM analysis
├── docs/                 → Framework guides (11 phases)
│   ├── CHECKLIST.md      → Master workflow checklist
│   ├── 01-11-*.md        → Detailed phase guides
│   └── *.md              → Supporting documentation
├── project/              → Your project code to analyze
│   ├── src/              → Source code
│   ├── tests/            → Test files
│   └── ...
└── output/               → LLM-generated documents
    ├── README.md         → What documents to create
    ├── 01-*.md           → Phase deliverables
    └── test-plan.md      → Test plans
```

---

## The 11-Phase Workflow

| Phase | What You'll Do |
|-------|----------------|
| 1. Initial Discovery | Set up, understand project basics |
| 2. Architecture Review | Map system architecture |
| 3. Feature Identification | Create feature inventory |
| 4. Quality & Security | Assess vulnerabilities (OWASP Top 10) |
| 5. Test Assessment | Analyze existing test coverage |
| 6. Documentation | Consolidate all findings |
| 7. Test Plan Creation | Create hierarchical test plan |
| 8. Self-Validation | Validate against quality standards |
| 9. Peer Review | Get team feedback |
| 10. Stakeholder Approval | Present and get sign-off |
| 11. Test Execution Planning | Prepare to execute tests |

---

## Key Methodology: Hierarchical Test Planning

This framework uses a unique hierarchical approach:

**Core Principles:**
- Variable depth based on complexity (no fixed levels)
- Break down to atomic testable units
- Valid/Invalid split only at atomic level
- Invalid scenarios broken down by failure type
- Every test case has concrete inputs and outputs

**Example:**
```
1. User Authentication
   1.1 User Login
       1.1.1 Login with Valid Credentials
           1.1.1.1 Valid email and password
       1.1.2 Login with Invalid Credentials
           1.1.2.1 Invalid Password
               1.1.2.1.1 Wrong password
               1.1.2.1.2 Empty password
```

See `docs/07-test-plan-structure.md` for full methodology.

---

## Who Should Use This

- **QA Engineers** - Create comprehensive test plans
- **Developers** - Understand testing requirements
- **Security Teams** - Systematic security assessment
- **Project Managers** - Understand testing scope
- **Consultants** - Review client codebases professionally
- **AI Assistants** - Systematic code analysis framework

---

## What You'll Produce

1. Project Overview Document
2. Architecture Diagrams
3. Feature Inventory
4. Security Assessment Report (OWASP Top 10)
5. Test Coverage Report
6. Comprehensive Test Plan (hierarchical)
7. Risk Assessment
8. Executive Summary

---

## Getting Started

### For Humans

**Step 1:** Fill out `PROJECT-CONTEXT.md` with your project details

**Step 2:** Open `docs/CHECKLIST.md` - your progress tracker

**Step 3:** For each phase:
- Read the phase guide (e.g., `docs/01-initial-discovery.md`)
- Complete all tasks in that guide
- Return to `docs/CHECKLIST.md` and mark phase complete
- Move to next phase

### For LLM Assistants

**Step 1:** Read `START.md` for complete instructions

**Step 2:** Read `PROJECT-CONTEXT.md` for project details

**Step 3:** Follow navigation sequence:
```
START.md → PROJECT-CONTEXT.md → docs/CHECKLIST.md
    → docs/[phase]-*.md → back to CHECKLIST.md → next phase
```

### Navigation Flow

```
┌─────────────────────────────────────────────────┐
│ Entry Points:                                   │
│ • Humans: README.md → docs/CHECKLIST.md         │
│ • LLMs: START.md → docs/CHECKLIST.md            │
└─────────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────────┐
│ docs/CHECKLIST.md (Control Center)              │
│ • Track progress (11 phases)                    │
│ • Find next "passes": false                     │
│ • Navigate to phase guide                       │
└─────────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────────┐
│ docs/[01-11]-*.md (Phase Guides)                │
│ • Detailed JSON task lists                      │
│ • Analyze: /project code                        │
│ • Create: /output documents                     │
└─────────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────────┐
│ Return to docs/CHECKLIST.md                     │
│ • Update "passes": true                         │
│ • Log completion                                │
│ • Move to next phase                            │
└─────────────────────────────────────────────────┘
```

---

## Automated Execution with Ralph

For automated phase-by-phase execution using Claude CLI.

**📖 See [RALPH-USAGE.md](RALPH-USAGE.md) for detailed guide**

### Setup

1. **Prepare the checklist:**
```bash
mkdir -p output
cp docs/CHECKLIST.md output/CHECKLIST.md
```

2. **Fill out project context:**
```bash
# Edit PROJECT-CONTEXT.md with your project details
```

### Run Ralph

Execute one phase at a time with iterative refinement:

```bash
./ralph.sh <iterations_per_phase>
```

**Examples:**

```bash
# Run with 1 iteration (basic mode)
./ralph.sh 1
# Complete the current phase once

# Run with 2 iterations (validated mode - RECOMMENDED)
./ralph.sh 2
# Iteration 1: Complete all phase tasks
# Iteration 2: Review and improve everything

# Run with 3 iterations (high-quality mode)
./ralph.sh 3
# Iteration 1: Complete phase tasks
# Iteration 2: Review and improve
# Iteration 3: Final refinement
```

### Workflow

**Run once - processes all phases automatically:**

1. Ralph finds the first phase with `"passes": false` in `output/CHECKLIST.md`
2. Runs the specified number of iterations on that phase:
   - Iteration 1: Complete all tasks
   - Iteration 2+: Review entire phase, improve quality, fix issues
3. Marks phase as complete in `output/CHECKLIST.md`
4. Automatically moves to next incomplete phase
5. Repeats steps 2-4 until all 11 phases are complete
6. Shows success message when finished

**To stop between phases:** Press `Ctrl+C` during execution

### Benefits

- **Quality assurance:** Multiple passes improve each phase
- **Phase focus:** One phase at a time, no context switching
- **Iterative refinement:** Each iteration improves the output
- **Progress tracking:** Clear phase-by-phase completion

---

## Support

- **Process questions?** See `docs/CHECKLIST.md`
- **Methodology questions?** See `docs/07-test-plan-structure.md`
- **Need examples?** See `docs/07-test-plan-template.md`
- **Quality validation?** See `docs/quality-validation-checklist.md`
- **LLM help?** See `START.md`

---

## License & Usage

Free for professional use. Adapt to your organization's needs.

---

**Version:** 2.0
**Last Updated:** 2026-01-15

**Ready to start?** Open `docs/CHECKLIST.md` (humans) or `START.md` (LLMs) 🚀
