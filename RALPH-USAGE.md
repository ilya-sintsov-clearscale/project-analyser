# Ralph Loop - Usage Guide

Ralph automates phase-by-phase execution of the codebase review framework using Claude CLI.

## How It Works

**One Phase Per Run:** Each execution of `ralph.sh` processes ONE phase from the checklist.

**Multiple Iterations Per Phase:** The parameter controls how many times the entire phase is executed:
- `1` = Complete the phase once
- `2` = First iteration completes phase, second iteration reviews and improves everything
- `3` = Three full passes through the phase (progressive refinement)

## Quick Start

### 1. Setup (First Time Only)

```bash
# Copy checklist template to output
mkdir -p output
cp docs/CHECKLIST.md output/CHECKLIST.md

# Fill out project context
# Edit PROJECT-CONTEXT.md with your project details
```

### 2. Run Ralph

```bash
# Run with 2 agents (recommended)
./ralph.sh 2
```

**What happens:**
1. Ralph finds the current phase (first with `"passes": false`)
2. Iteration 1: Completes all tasks for that phase
3. Iteration 2: Reviews entire phase, improves quality, fixes issues, adds missing details
4. Phase marked complete in `output/CHECKLIST.md`

### 3. Script Continues Automatically

Ralph automatically moves to the next phase after completing the current one. The script will:
- Complete Phase 3 (2 iterations)
- Move to Phase 4 (2 iterations)
- Move to Phase 5 (2 iterations)
- ... continue until all 11 phases are complete

**You only need to run `./ralph.sh 2` once** - it will process all remaining phases.

## Iteration Modes

### Single Iteration (Fast)
```bash
./ralph.sh 1
```
- One pass through the phase
- Faster but no refinement
- Good for: Simple phases, draft runs

### Double Iteration (Recommended)
```bash
./ralph.sh 2
```
- Iteration 1: Complete all phase tasks
- Iteration 2: Review entire phase, improve quality, fix issues
- Balanced speed and quality
- Good for: Most phases

### Triple Iteration (High Quality)
```bash
./ralph.sh 3
```
- Iteration 1: Complete phase tasks
- Iteration 2: Review and improve
- Iteration 3: Final refinement and validation
- Highest quality but slower
- Good for: Critical phases (4, 7, 8)

## Example Workflow

```bash
# Run once - processes ALL remaining phases automatically
./ralph.sh 2

# The script will:
# - Phase 1: Complete (2 iterations)
# - Phase 2: Complete (2 iterations)
# - Phase 3: Complete (2 iterations)
# - Phase 4: Complete (2 iterations)
# - Phase 5: Complete (2 iterations)
# - Phase 6: Complete (2 iterations)
# - Phase 7: Complete (2 iterations)
# - Phase 8: Complete (2 iterations)
# - Phase 9: Complete (2 iterations)
# - Phase 10: Complete (2 iterations)
# - Phase 11: Complete (2 iterations)
# - 🎉 ALL PHASES COMPLETE!
```

**For specific phases with different iteration counts:**

```bash
# If you want Phase 4, 7, 8 to have 3 iterations instead of 2:
# Complete phases 1-3 first:
./ralph.sh 2  # Runs until Phase 3 complete, then stops at Phase 4

# Manually complete Phase 4 with 3 iterations:
# (Stop the script when it reaches Phase 4, or edit checklist)
# Then adjust and continue
```

**Note:** The script runs continuously until all phases are done or an error occurs.

## Progress Tracking

Check progress at any time:
```bash
# View current state
cat output/CHECKLIST.md | grep '"passes"'

# See which phase is next
grep -n '"passes": false' output/CHECKLIST.md | head -1
```

## Output Files

All generated documents are in the `/output` directory:
- `output/CHECKLIST.md` - Progress tracker (your working copy)
- `output/01-initial-discovery.md` - Phase 1 findings
- `output/02-architecture-review.md` - Phase 2 findings
- `output/02-*.svg` - Architecture diagrams (Mermaid)
- `output/03-feature-inventory.md` - Phase 3 findings
- `output/04-security-assessment.md` - Phase 4 findings
- And so on...

## Tips

**Using different iteration counts for different phases:**

Since Ralph runs continuously through all phases, all phases will use the same iteration count. If you want different counts:

```bash
# Option 1: Stop between phases (Ctrl+C)
./ralph.sh 2  # Start with 2 iterations
# When Phase 3 completes, press Ctrl+C
# Manually run critical phase with more iterations:
./ralph.sh 3  # Phase 4 will get 3 iterations

# Option 2: Let it run with consistent quality
./ralph.sh 2  # Good quality for all phases
# or
./ralph.sh 3  # High quality for all phases (slower but thorough)
```

**Recommended approach:** Use `./ralph.sh 2` for all phases - it provides good balance

**Monitor output:**
- Watch for improvements in iteration 2+ output
- Review generated files after each phase
- Press Ctrl+C to stop between phases if needed

**Resume after interruption:**
- Ralph automatically picks up where it left off
- Just run `./ralph.sh <N>` again - it will find the next incomplete phase

## Troubleshooting

**Error: "output/CHECKLIST.md not found"**
```bash
mkdir -p output && cp docs/CHECKLIST.md output/CHECKLIST.md
```

**Error: "All phases complete"**
- All phases are done! Review files in `/output`

**Phase didn't complete:**
- Check output for errors
- Review `output/CHECKLIST.md` to see if phase was marked complete
- Run again with more iterations if needed

## Advanced Usage

**Custom phase targeting:**
Edit `output/CHECKLIST.md` manually to set specific phase to `"passes": false` if you want to rerun it.

**Different iteration strategies:**
- Use 1 iteration for draft/initial pass
- Use 2 iterations for normal quality
- Use 3 iterations for final production-ready output

---

**Ready?** Start with: `./ralph.sh 2`
