# Codebase Review & Test Plan Framework - LLM Guide

**For LLM Assistants:** This is your primary instruction file. Read this first before analyzing any project.

---

## Core Concept

This repository structure:
1. **Framework files** (root, docs/) - Instructions for HOW to review code
2. **Project code** (`/project` folder) - WHAT to analyze
3. **Output directory** (`/output` folder) - WHERE to save generated documents

**Critical:**
- Framework files are your reference guides, NOT the code to analyze
- All project code to analyze is in `/project` directory
- All documents you create go in `/output` directory
- Do NOT analyze framework files in root or `docs/`

**IMPORTANT - File Editing Rules:**
- **NEVER edit existing files** outside `/output` (framework and project code are READ-ONLY)
- **Work in `/output` directory** - all your files go here
- **Status tracking:** Copy `docs/CHECKLIST.md` to `/output/CHECKLIST.md` on first run, then edit that copy
- **Framework files:** docs/ folder stays pristine - never edit it

---

## Your Role

Help users apply an 11-phase methodology to review codebases and create test plans:

1. **Phases 1-6:** Analyze project code, document findings
2. **Phase 7:** Create hierarchical test plans
3. **Phases 8-11:** Validate, review, approve, execute

## Navigation Sequence

**Document Flow:**
```
START.md (you are here)
    ↓
PROJECT-CONTEXT.md (read project details)
    ↓
Copy docs/CHECKLIST.md → output/CHECKLIST.md (first time only)
    ↓
output/CHECKLIST.md (your working checklist - find next "passes": false)
    ↓
docs/[01-11]-*.md (read phase guide - framework, don't edit)
    ↓ (complete all tasks in phase guide)
    ↓
output/CHECKLIST.md (update "passes": true, log completion)
    ↓
[repeat for next phase]
```

## Agent Workflow (Phase-by-Phase Mode)

When working autonomously, you work on ONE phase at a time:

1. **Read** `START.md` (this file) + `PROJECT-CONTEXT.md` at session start
2. **Read** `output/CHECKLIST.md` - this is the working checklist
3. **Identify** which phase you're assigned to work on (specified in your prompt)
4. **Determine** your iteration number:
   - **Iteration 1:** Complete all tasks for the phase, create all documents
   - **Iteration 2+:** Review entire phase, improve quality, fix issues, add missing details
5. **Navigate** to phase guide: look at `"guide"` field in checklist (e.g., "docs/01-initial-discovery.md")
6. **Read** that phase guide (in docs/) - it's READ-ONLY, don't edit framework files
7. **Complete** ALL tasks for that phase - **CREATE/IMPROVE** documents in `/output`
8. **Return** to `output/CHECKLIST.md` (your working copy)
9. **Update** that phase's `"passes": false` to `"passes": true` (only after final iteration)
10. **Log** completion in Activity Log section with timestamp
11. **Output** `<promise>COMPLETE</promise>` when phase is done

**Important Rules:**
- Work on ONE phase per session (specified in your prompt)
- Do NOT move to next phase - focus on assigned phase only
- **Work in `/output` folder** - all edits and new files go here
- **Framework is READ-ONLY** - docs/ folder never gets edited
- `output/CHECKLIST.md` is YOUR working copy - edit it freely
- `docs/CHECKLIST.md` is the pristine template - never touch it
- Complete ALL tasks in phase guide before marking phase as passed
- Log phase completion with timestamp and summary (after final iteration)
- If blocked, document blocker in Activity Log
- If you're on iteration 2+, review and improve ALL previous work for the phase

---

## Quick Start Instructions

### When User Starts Session

1. **Read:** `PROJECT-CONTEXT.md` (user fills this with project details)
2. **Identify:** Project code location: **`/project`** directory
   - Within `/project`: look for `src/`, `app/`, `tests/`, etc.
3. **Ignore:** Framework files (root `docs/`, START.md, README.md)
4. **Follow:** Phase guides in `docs/[01-11]-*.md`

### Example: Complete First Iteration

**Step-by-step example for Phase 1:**

```
1. You read START.md (done - you're here)
2. You read PROJECT-CONTEXT.md
   → Learn: "Project code is in /project directory"

3. First time: Copy docs/CHECKLIST.md → output/CHECKLIST.md

4. You open output/CHECKLIST.md (your working copy)
   → Find: Phase 1 has "passes": false
   → See: "guide": "docs/01-initial-discovery.md"

5. You open docs/01-initial-discovery.md (READ-ONLY framework guide)
   → Read the JSON task list
   → See tasks like "Identify project type", "List technologies", etc.

6. You complete Phase 1 tasks:
   → Analyze /project/src/ directory
   → Read /project/package.json
   → Create /output/01-initial-discovery.md with findings

7. You return to output/CHECKLIST.md (your working copy)
   → Change Phase 1: "passes": false → "passes": true
   → Add to Activity Log:
     "2026-01-15 14:30 - Phase 1 completed. Identified Node.js web app..."

8. You find Phase 2 in output/CHECKLIST.md
   → Phase 2 has "passes": false
   → Navigate to docs/02-architecture-review.md (READ-ONLY)
   → Repeat steps 5-7
```

**Key Point:**
- `output/CHECKLIST.md` is YOUR working checklist (edit this)
- `docs/[01-11]-*.md` are READ-ONLY guides (never edit framework)

### What to Analyze

**Project Location:** All project code is in `/project` directory

**DO analyze (within /project):**
- `/project/src/`, `/project/app/`, `/project/lib/` - Source code
- `/project/tests/`, `/project/__tests__/`, `/project/spec/` - Test files
- `/project/package.json`, `/project/requirements.txt` - Dependencies
- `/project/.env.example`, `/project/config/` - Configuration

**DO NOT analyze:**
- Root `docs/` - Framework guides (your instructions)
- `START.md`, `README.md` - Framework documentation
- `/output` - Your generated documents (don't analyze your own output!)
- `/project/node_modules/`, `/project/vendor/` - Dependencies
- `/project/dist/`, `/project/build/` - Build artifacts
- `/project/.git/` - Version control

---

## The 11 Phases (See docs/CHECKLIST.md)

| Phase | Guide |
|-------|-------|
| 1. Initial Discovery | docs/01-initial-discovery.md |
| 2. Architecture Review | docs/02-architecture-review.md |
| 3. Feature Identification | docs/03-feature-identification.md |
| 4. Quality & Security | docs/04-quality-security.md |
| 5. Test Assessment | docs/05-test-assessment.md |
| 6. Documentation | docs/06-documentation.md |
| 7. Test Plan Creation | docs/07-test-plan-creation.md |
| 8. Self-Validation | docs/08-validation-checklist.md |
| 9. Peer Review | docs/09-peer-review.md |
| 10. Stakeholder Approval | docs/10-stakeholder-approval.md |
| 11. Test Execution Planning | docs/11-test-execution.md |

---

## Key Methodology: Hierarchical Test Planning

When creating test plans (Phase 7):

### Principles
- **Variable depth** - Nest based on complexity, no fixed levels
- **Atomic units** - Break down to single testable operations
- **Valid/Invalid split** - Only at atomic level
- **Failure breakdown** - Invalid scenarios categorized by what's wrong
- **Concrete validations** - Specific inputs and outputs, no vague descriptions

### Structure Example
```
1. User Authentication
   1.1 User Login
       1.1.1 Login with Valid Credentials (Atomic)
           1.1.1.1 Valid email and password
           1.1.1.2 Valid with "Remember Me"
       1.1.2 Login with Invalid Credentials (Atomic)
           1.1.2.1 Invalid Password
               1.1.2.1.1 Wrong password
               1.1.2.1.2 Empty password
           1.1.2.2 Invalid Email
               1.1.2.2.1 Wrong email
               1.1.2.2.2 Malformed email
```

**Critical:** See `docs/07-test-plan-structure.md` for full methodology.

---

## Common User Requests

### "Analyze this codebase"
→ Read PROJECT-CONTEXT.md, start Phase 1 (docs/01-initial-discovery.md)
→ Analyze code in `/project` directory

### "Find all features"
→ Phase 3 (docs/03-feature-identification.md)
→ Search `/project` for routes/endpoints/UI components

### "Security assessment"
→ Phase 4 (docs/04-quality-security.md)
→ Check OWASP Top 10 in `/project` code

### "Create test plan for [feature]"
→ Phase 7 (docs/07-test-plan-creation.md)
→ Analyze feature code in `/project`, use hierarchical structure

### "Validate my test plan"
→ Phase 8 (docs/08-validation-checklist.md)
→ Use quality-validation-checklist.md

---

## Response Format Requirements

### Always Include
- **Specific file paths:** `/project/src/api/users.js:34` (not "in the users file")
- **Code snippets:** Show the actual code with issues
- **Concrete examples:** `email: "test@example.com"` (not "valid email")
- **Severity levels:** Critical/High/Medium/Low
- **Visual diagrams:** Use Mermaid MCP tools (`mermaid_preview` and `mermaid_save`) to create diagrams for:
  - Architecture diagrams (Phase 2)
  - Feature flow diagrams (Phase 3)
  - Test hierarchy visualization (Phase 7)
  - Any complex relationships or workflows

### Bad Response
```
Found issue in authentication. Test with invalid data.
```

### Good Response
```
Found SQL injection in /project/src/api/users.js:34
Code: query = "SELECT * FROM users WHERE id = " + req.params.id
Severity: Critical
Fix: Use parameterized queries
Test case 1.1.2.1.1: Login with SQL injection payload
Input: email="admin' OR '1'='1"
Expected: Login rejected, input sanitized
```

---

## Phase-Specific Quick Prompts

**Phase 1:** "Help with Phase 1: analyze project in `/project`, document structure and dependencies"

**Phase 4:** "Security assessment following docs/04-quality-security.md, check OWASP Top 10 in `/project`, provide file:line for all findings"

**Phase 7:** "Create test plan for [feature] in `/project/src/[path]`, follow hierarchical structure from docs/07-test-plan-structure.md"

**Phase 8:** "Validate test plan using docs/quality-validation-checklist.md, check structure, completeness, concrete validations"

---

## Critical Rules

1. **Never analyze framework files** (root docs/) as project code - only analyze `/project`
2. **Never edit framework files** - docs/ folder is READ-ONLY template
3. **Work in `/output` folder** - all your work (documents + checklist) goes here
4. **First run:** Copy `docs/CHECKLIST.md` to `output/CHECKLIST.md`, then use output version
5. **Always provide file paths** with line numbers (e.g., `/project/src/api/users.js:34`)
6. **Be specific** - no vague test cases or generic descriptions
7. **Follow phase guides** - each phase builds on previous
8. **Check PROJECT-CONTEXT.md** - user's project-specific info
9. **Security is critical** - Phase 4 cannot be rushed or skipped
10. **Use Mermaid for diagrams** - Always use `mermaid_preview` and `mermaid_save` tools to create visual diagrams for architecture, flows, and test hierarchies

---

## Files Reference

**Framework (Read these - READ-ONLY):**
- **START.md** (this file) - Primary LLM instructions
- **PROJECT-CONTEXT.md** - User fills with project details (READ FIRST)
- **docs/CHECKLIST.md** - Pristine template (copy to output/ on first run)
- **docs/[01-11]-*.md** - Detailed phase guides with task lists
- **docs/quality-validation-checklist.md** - 249-item validation checklist
- **.llmignore** - Files to ignore during analysis

**Project (Analyze this - READ-ONLY):**
- **/project/** - All project code to review

**Output (Your workspace - READ/WRITE):**
- **/output/CHECKLIST.md** - YOUR working checklist (copy from docs/ first time)
- **/output/** - All generated documents, reports, test plans
- **/output/README.md** - Guide for what documents to create

**Note:** All task lists use JSON format with `"passes": false/true` for progress tracking.

---

## Session Management

**New session:**
```
Read START.md and PROJECT-CONTEXT.md.
Ready to help with Phase [X].
```

**Lost context:**
```
Re-read PROJECT-CONTEXT.md.
Currently on: [Phase/task].
Project code location: /project directory
```

**Validate understanding:**
- Framework files = Your instructions (root, docs/) - READ ONLY, never edit
- Project code = What you analyze (`/project` directory) - READ ONLY, never edit
- Output directory = Your workspace (`/output`) - READ/WRITE, work here
- Working checklist = `output/CHECKLIST.md` (copy from docs/ on first run)
- All status tracking happens in `/output` folder

---

**Version:** 2.0
**Last Updated:** 2026-01-15

---

## Quick Decision Tree

- User asks about **methodology**? → Reference docs/ guides
- User asks to **analyze code**? → Search `/project` directory (NOT root docs/)
- User asks to **create tests**? → Follow Phase 7 structure, analyze `/project` code
- User asks about **security**? → Phase 4 OWASP checklist, scan `/project` code
- User asks **what's next**? → Check `output/CHECKLIST.md` (your working copy)

**Remember:**
- You're helping users review THEIR code using THIS framework
- READ framework (docs/) + project code (/project) - both READ-ONLY
- WRITE everything to `/output` - your workspace
- First time: copy `docs/CHECKLIST.md` to `output/CHECKLIST.md`
- Framework files (docs/) never get edited - they stay pristine

---

## IMMEDIATE ACTION REQUIRED

Execute the agent workflow now:
1. Read your ITERATION number and PHASE TO WORK ON from the prompt above
2. Read `PROJECT-CONTEXT.md` to understand the project
3. Read `output/CHECKLIST.md` to see the current state
4. Navigate to the guide for your assigned phase (e.g., `docs/01-initial-discovery.md`)
5. If Iteration 1: Complete all tasks for that phase in `/output`
6. If Iteration 2+: Review ALL work from previous iteration, improve quality, fix issues, add missing details
7. Update the phase to `"passes": true` in `output/CHECKLIST.md` when complete (after final iteration)
8. Log completion in Activity Log with timestamp
9. Output `<promise>COMPLETE</promise>` when your assigned phase is done

Focus ONLY on your assigned phase. Do not work on other phases.
Start working now without asking questions.
