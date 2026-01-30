# Test Plan Structure Guide

## Overview
This document describes a hierarchical test plan structure that can be applied to any feature or product. Use this description in prompts to generate consistent, comprehensive test plans.

---

## Structure Definition

### Hierarchical Tree Pattern
The test plan follows a **multi-level tree structure** where:
- Each level represents increasing specificity
- Branches split into logical test scenarios
- **Leaf nodes (terminal nodes) are always concrete validation points**
- Non-leaf nodes are organizational categories

### Level Breakdown (Flexible Depth)

**IMPORTANT**: The number of levels is NOT fixed. The structure adapts to the complexity of the feature being tested.

#### **Level 1: Features/Components** (Always present)
- Represents major features, pages, or functional areas
- Examples: "Login Page", "Dashboard", "Payment Processing", "Search Functionality"
- These are the highest-level organizational units

#### **Levels 2-N: Functional Areas** (Variable depth - nest as needed)
- Specific functionalities and sub-functionalities within a feature
- **Can be nested multiple levels deep** depending on complexity
- Break down until you reach an **atomic testable unit**
- Examples:
  - Simple: "Login Functionality" → directly to Valid/Invalid
  - Complex: "Data Management" → "User Data" → "Profile Management" → "Avatar Upload" → Valid/Invalid

**Key Rule**: Keep subdividing functional areas until you reach a point where you can meaningfully split into Valid/Invalid test scenarios.

#### **Valid/Invalid Split Level** (Occurs at appropriate depth)
- This is where scenario categories begin
- **NOT a fixed level** - happens when functional breakdown is complete
- **Primary branching pattern**: Valid vs Invalid scenarios
- Examples: "Valid Credentials", "Invalid Credentials", "Valid Upload", "Invalid Upload"
- Can also include: "Edge Cases", "Boundary Conditions", "Security Tests", "Performance Tests"

#### **Post-Split Levels: Specific Scenario Branches** (Further breakdown of Invalid)
- Further breakdown of invalid scenarios into specific failure types
- Examples under "Invalid Credentials":
  - "Invalid Password"
  - "Invalid Username/Login"
- Examples under "Invalid Upload":
  - "Unsupported File Types"
  - "File Size Violations"

#### **Leaf Level: Validation Points** (Always at the end)
- **These are the actual test cases/validations**
- Must be concrete, testable, and specific
- Should describe a single validation scenario
- Examples:
  - "Valid username with incorrect password"
  - "Empty username with valid password"
  - "Oversized file rejected"
  - "SQL injection attempts in login field"

---

## Key Principles

### 1. Flexible Depth - Nest Until Atomic
- **No fixed level requirements**: Structure depth adapts to feature complexity
- Keep breaking down functional areas into sub-areas as needed
- Stop subdividing when you reach an **atomic testable unit** (a single operation/action)
- Only then apply the Valid/Invalid split

Examples:
```
Simple Feature (3 levels before split):
Login Page → Login Functionality → [Valid/Invalid split]

Complex Feature (5 levels before split):
Dashboard → Data Management → User Data → Profile Settings → Email Management → [Valid/Invalid split]
```

### 2. Binary Branching for Happy/Unhappy Paths
Once you reach an atomic testable unit, always split into:
- **Valid/Success scenarios**: Expected happy path behavior
- **Invalid/Failure scenarios**: Error handling and validation

### 3. Invalid Paths Require Further Breakdown
Invalid scenarios should branch into specific failure categories:
- **What is invalid?** (password, username, format, size, type)
- **Why is it invalid?** (missing, incorrect, malformed, unauthorized)

Example:
```
Invalid Credentials
├── Invalid Password
│   ├── Incorrect password
│   ├── Empty password
│   └── Password with special characters
└── Invalid Username
    ├── Non-existent username
    ├── Empty username
    └── Malformed username format
```

### 4. Leaf Nodes Must Be Testable
Every path through the tree must end with a specific validation that answers:
- **What is being tested?**
- **What input/condition is used?**
- **What is the expected outcome?**

Bad (too vague): "Password validation"
Good (specific): "Valid username with empty password field shows error message"

### 5. Maintain Consistent Numbering
Use hierarchical numbering for traceability regardless of depth:
- Level 1: `1, 2, 3...`
- Level 2: `1.1, 1.2, 1.3...`
- Level 3: `1.1.1, 1.1.2, 1.1.3...`
- Level 4: `1.1.1.1, 1.1.1.2...`
- Level N: Continue pattern as needed (`1.1.1.1.1.1...`)

---

## Standard Categories to Include

### For User Input Features
1. **Valid Input**: All correct data
2. **Invalid Input**
   - Missing/Empty fields
   - Invalid format
   - Invalid values (out of range, wrong type)
3. **Edge Cases**
   - Boundary values (min/max length)
   - Special characters
   - Unicode/internationalization


### For Data Operations (CRUD)
1. **Create/Add**
   - Valid creation
   - Invalid data handling
   - Duplicate handling
2. **Read/Retrieve**
   - Valid retrieval
   - Not found scenarios
   - Unauthorized access
3. **Update/Modify**
   - Valid updates
   - Invalid updates
   - Concurrent modification
4. **Delete/Remove**
   - Successful deletion
   - Delete confirmation
   - Cascade effects

### For API/Backend Testing
1. **Request Structure**
   - Valid requests
   - Invalid format/structure
   - Missing required parameters
2. **Authentication/Authorization**
   - Valid credentials
   - Invalid/missing credentials
   - Expired tokens
   - Insufficient permissions
3. **Response Handling**
   - Success responses (2xx)
   - Client errors (4xx)
   - Server errors (5xx)

### For UI/Frontend Testing
1. **Functional Behavior**
   - User interactions
   - Form submissions
   - Navigation flows
2. **Visual/Display**
   - Rendering correctness
   - Responsive design
   - Accessibility
3. **Browser/Device Compatibility**
   - Different browsers
   - Different screen sizes
   - Different operating systems

---

## Application Pattern

### Step 1: Identify Top-Level Features
List all major features or components of the product/feature being tested.

### Step 2: Decompose Features into Functional Areas (Variable Depth)
For each feature, recursively break down until reaching atomic units:
- Ask: "Can this be subdivided into smaller functional areas?"
- If YES: Create sub-categories and repeat
- If NO: You've reached an atomic testable unit → proceed to Step 3

**Examples:**
- Login → Already atomic (single action)
- Data Management → NOT atomic → subdivide into:
  - User Data → NOT atomic → subdivide into:
    - Profile Management → NOT atomic → subdivide into:
      - Avatar Upload → Atomic ✓
      - Name Edit → Atomic ✓
  - System Data → etc.

### Step 3: Apply Valid/Invalid Split
For each atomic testable unit:
- Define the happy path (valid scenarios)
- Define all possible failure modes (invalid scenarios)

### Step 4: Subdivide Invalid Scenarios
Group invalid scenarios by:
- **Type of failure**: What specific element fails?
- **Cause of failure**: Why does it fail?
- Continue subdividing until reaching concrete validation points

### Step 5: Define Concrete Validations (Leaf Nodes)
For each branch endpoint, specify:
- Exact input/conditions
- Expected behavior/outcome
- Any prerequisites or setup required

---

## Example Applications

### Example 1: Simple Feature (Shallow Nesting)

**Feature: User Login**

```
1. Login Page
   1.1 Login Functionality [Atomic - apply split here]
       1.1.1 Valid Credentials
           - Valid username and valid password
           - Valid email and valid password
           - Remember me option enabled
       1.1.2 Invalid Credentials
           1.1.2.1 Invalid Password
               - Valid username with incorrect password
               - Valid username with empty password
           1.1.2.2 Invalid Username
               - Non-existent username with valid password
               - Empty username with valid password
```

### Example 2: Complex Feature (Deep Nesting)

**Feature: E-commerce Dashboard**

```
1. E-commerce Dashboard
   1.1 Data Management [NOT atomic - subdivide]
       1.1.1 User Data [NOT atomic - subdivide]
           1.1.1.1 Profile Management [NOT atomic - subdivide]
               1.1.1.1.1 Avatar Upload [Atomic - apply split here]
                   1.1.1.1.1.1 Valid Upload
                       - Upload JPG within size limit
                       - Upload PNG within size limit
                       - Upload with transparent background
                   1.1.1.1.1.2 Invalid Upload
                       1.1.1.1.1.2.1 Invalid File Type
                           - Upload PDF file rejected
                           - Upload executable rejected
                       1.1.1.1.1.2.2 Invalid File Size
                           - Oversized file rejected
                           - Empty file rejected
               1.1.1.1.2 Email Management [Atomic - apply split here]
                   1.1.1.1.2.1 Valid Email Change
                       - Change to new unused email
                       - Verification email sent
                   1.1.1.1.2.2 Invalid Email Change
                       1.1.1.1.2.2.1 Invalid Format
                           - Invalid email format rejected
                           - Empty email rejected
                       1.1.1.1.2.2.2 Duplicate Email
                           - Email already in use rejected
           1.1.1.2 Order History [Atomic - apply split here]
               1.1.1.2.1 Valid Retrieval
                   - Display all orders paginated
                   - Filter by date range
                   - Search by order number
               1.1.1.2.2 Invalid Retrieval
                   - Non-existent order number returns 404
                   - Invalid date format handled gracefully
       1.1.2 Product Data [NOT atomic - subdivide]
           1.1.2.1 Inventory Management [Atomic - apply split here]
               1.1.2.1.1 Valid Updates
                   - Update stock quantity
                   - Update price
               1.1.2.1.2 Invalid Updates
                   - Negative quantity rejected
                   - Invalid price format rejected
```

**Note**: In Example 2, the Valid/Invalid split occurs at different depths:
- Avatar Upload: Level 5
- Order History: Level 4
- Inventory Management: Level 4

This demonstrates the flexibility - the split happens when the functional area is atomic, not at a predetermined level.

---

## Visual Structure Flow

### Decision Flow for Building the Hierarchy

```
Start: Feature/Component
    ↓
Ask: "Can this be broken into smaller functional areas?"
    ↓
  ┌─YES─────────────────────────────┐
  │                                  │
  ↓                                  ↓
Create Sub-functional Areas    NO → It's ATOMIC
  │                                  │
  ↓                                  ↓
Repeat for each sub-area ────→  Apply Valid/Invalid Split
                                     │
                                     ↓
                              ┌──────┴──────┐
                              │              │
                           Valid         Invalid
                              │              │
                              ↓              ↓
                         Leaf Nodes    Break down by
                        (Validations)   failure types
                                             │
                                             ↓
                                        Leaf Nodes
                                       (Validations)
```

### Depth Comparison

```
SHALLOW STRUCTURE (Simple Feature):
1. Feature
   1.1 Function [ATOMIC]
       1.1.1 Valid → Validations
       1.1.2 Invalid → Breakdown → Validations

MEDIUM STRUCTURE:
1. Feature
   1.1 Function Area
       1.1.1 Sub-function [ATOMIC]
           1.1.1.1 Valid → Validations
           1.1.1.2 Invalid → Breakdown → Validations

DEEP STRUCTURE (Complex Feature):
1. Feature
   1.1 Function Area
       1.1.1 Sub-function
           1.1.1.1 Sub-sub-function
               1.1.1.1.1 Atomic Operation [ATOMIC]
                   1.1.1.1.1.1 Valid → Validations
                   1.1.1.1.1.2 Invalid → Breakdown → Validations
```



## Quality Checklist

Use this checklist to verify the test plan structure:

- [ ] Every branch eventually leads to a concrete validation point
- [ ] No leaf nodes are too vague or general
- [ ] Invalid scenarios are comprehensively broken down
- [ ] Valid scenarios cover all happy paths
- [ ] Hierarchical numbering is consistent and complete
- [ ] Each validation describes specific input and expected outcome
- [ ] Security, edge cases, and boundary conditions are included where relevant
- [ ] Structure is balanced (no overly deep or shallow branches)
- [ ] Related validations are grouped under appropriate categories
- [ ] Coverage is comprehensive for the feature scope

---

## Customization Notes

This structure is **highly flexible** and adapts based on:
- **Product type**: Web app, mobile app, API, desktop application
- **Testing focus**: Functional, performance, security, usability
- **Feature complexity**:
  - Simple features (login, logout) → 2-3 levels before Valid/Invalid split
  - Medium features (search, filters) → 3-4 levels
  - Complex features (dashboards, admin panels) → 5-7+ levels
- **Team preferences**: Adjust depth and granularity based on team needs
- **Testing capabilities**: More sophisticated testing environments may justify deeper breakdowns

### Key Flexibility Points:
1. **No maximum depth**: Nest as deeply as makes sense for the feature
2. **No minimum depth**: If a feature is truly atomic at level 2, that's fine
3. **Asymmetric trees**: Different branches can have different depths
4. **Mixed granularity**: Some areas detailed, others high-level (based on risk/priority)

The core principle remains: **hierarchical organization with concrete validations at leaf nodes**.

### When to Go Deeper:
- Feature is complex with multiple sub-components
- Different user roles have different paths
- Multiple integration points exist
- High-risk/critical functionality requires detailed coverage

### When to Stay Shallow:
- Feature is genuinely simple (single action)
- Low-risk functionality
- Well-tested third-party components
- Proof-of-concept or prototype features

---

## Quick Reference Summary

### Core Concept
**Flexible hierarchical test plan structure that adapts to feature complexity**

### Structure Pattern
```
Feature → [Functional Areas (nest as needed)] → Atomic Unit → Valid/Invalid → [Failure Types] → Validations
```

### Key Rules
1. **Variable depth**: No fixed level requirements
2. **Decompose until atomic**: Break down functional areas recursively
3. **Split when atomic**: Apply Valid/Invalid only at atomic units
4. **Always end with validations**: Leaf nodes must be concrete and testable
5. **Asymmetric OK**: Different branches can have different depths

### Questions to Ask
- "Can this be subdivided?" → YES = create sub-areas, NO = it's atomic
- "Is this testable as a single unit?" → YES = atomic, NO = subdivide
- "Does this validation describe specific input and outcome?" → YES = good leaf node

### Common Pitfall to Avoid
**Don't force Valid/Invalid split at a fixed level (e.g., always at Level 3)**
**Do apply Valid/Invalid when you reach an atomic testable unit (any level)**

### Example Patterns
- **Login**: `Login Page → Login Function → Valid/Invalid` (3 levels)
- **Complex Dashboard**: `Dashboard → Data Mgmt → User Data → Profile → Avatar → Valid/Invalid` (6 levels)
- **Both valid in the same test plan!**
