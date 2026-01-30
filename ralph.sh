#!/bin/bash

if [ -z "$1" ]; then
  echo "Usage: $0 <iterations_per_phase>"
  echo ""
  echo "iterations_per_phase: How many times to run through each phase"
  echo "  1 = One iteration (basic mode)"
  echo "  2 = Two iterations (second pass improves/validates)"
  echo "  3 = Three iterations (progressive refinement)"
  exit 1
fi

iterations=$1

# Check if output/CHECKLIST.md exists
if [ ! -f "output/CHECKLIST.md" ]; then
  echo "ERROR: output/CHECKLIST.md not found."
  echo "Run this first to copy the template:"
  echo "  mkdir -p output && cp docs/CHECKLIST.md output/CHECKLIST.md"
  exit 1
fi

echo "========================================"
echo "Ralph Loop - Automated Phase Execution"
echo "Iterations per phase: $iterations"
echo "========================================"
echo ""

# Loop through all phases until all are complete
while true; do
  # Find current phase (first phase with "passes": false) - only look inside JSON block
  current_phase=$(awk 'BEGIN{injson=0} /^```json$/{injson=1; next} /^```$/{injson=0; next} injson && /"phase":/ {phase=$2; gsub(/,/, "", phase)} injson && /"passes": false/ {print phase; exit}' output/CHECKLIST.md)

  if [ -z "$current_phase" ]; then
    echo ""
    echo "🎉 ALL PHASES COMPLETE! 🎉"
    echo "All 11 phases have been successfully completed."
    echo "Review your output files in the /output directory."
    exit 0
  fi

  echo ""
  echo "========================================"
  echo "Working on Phase $current_phase with $iterations iteration(s)"
  echo "========================================"
  echo ""

  for ((i=1; i<=iterations; i++)); do
    if [ $i -eq 1 ]; then
      role="Iteration $i (Initial Pass)"
      instruction="Complete all tasks for Phase $current_phase. Be thorough and document everything in /output."
    else
      role="Iteration $i (Refinement Pass)"
      instruction="Review and improve Phase $current_phase work from previous iteration. Check completeness, accuracy, and quality. Fix any issues. Add missing details."
    fi

    # Add completion instruction for final iteration
    if [ $i -eq $iterations ]; then
      instruction="$instruction

IMPORTANT: This is the FINAL iteration ($i of $iterations).
After completing your work, you MUST:
1. Update output/CHECKLIST.md
2. Change Phase $current_phase from \"passes\": false to \"passes\": true
3. Add entry to Activity Log section with timestamp and summary
4. Output <promise>COMPLETE</promise>"
    fi

    echo "$role"
    echo "--------------------------------"

    result=$(claude -p "$(cat START.md)

ITERATION: $i of $iterations
SPECIFIC INSTRUCTION: $instruction
PHASE TO WORK ON: Phase $current_phase ONLY

Do NOT work on other phases. Focus exclusively on Phase $current_phase." --output-format text 2>&1) || true

    echo "$result"

    echo ""
    echo "--- End of Iteration $i ---"
    echo ""
  done

  # Verify phase was marked complete
  phase_complete=$(awk -v phase="$current_phase" '
    /"phase":/ { if ($2 == phase",") in_phase=1 }
    /"passes":/ && in_phase { if ($2 == "true" || $2 == "true,") print "yes"; exit }
  ' output/CHECKLIST.md)

  if [ "$phase_complete" = "yes" ]; then
    echo "✅ Phase $current_phase marked COMPLETE after $iterations iteration(s)"
  else
    echo "⚠️  WARNING: Phase $current_phase NOT marked complete. Check output/CHECKLIST.md"
    echo "The agent may not have updated the passes status."
    echo "Stopping execution. Fix the issue and run ./ralph.sh $iterations again."
    exit 1
  fi

  echo ""
  echo "Moving to next phase..."
done