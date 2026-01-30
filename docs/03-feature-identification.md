# Project Plan

## Overview
Feature identification phase to create comprehensive inventory of all user-facing features, API endpoints, and background processes.

**Reference:** `reference-detailed-execution-plan.md` Phase 3

---

## Task List

```json
[
  {
    "category": "feature",
    "description": "User-Facing Features Inventory",
    "steps": [
      "Open the application",
      "Navigate through every page/screen",
      "List every feature a user can access",
      "Document admin/management features separately",
      "Note any hidden or feature-flagged functionality"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "API Endpoints Documentation",
    "steps": [
      "Search codebase for route definitions (app.get, @PostMapping, etc.)",
      "Document each endpoint: METHOD /path - Purpose",
      "Group endpoints by resource/feature",
      "Note any deprecated endpoints"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Background Features Identification",
    "steps": [
      "Identify scheduled jobs (cron, scheduled tasks)",
      "Find background workers (queues, async tasks)",
      "List automated processes (cleanup, notifications, reports)",
      "Document integrations that run automatically"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Feature Count Documentation",
    "steps": [
      "Count total user-facing features",
      "Count total API endpoints",
      "Count total background jobs",
      "Calculate grand total of all features"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "User Registration Flow Analysis",
    "steps": [
      "Document registration steps",
      "Identify required fields",
      "Check for email verification",
      "Document welcome actions"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "User Login Flow Analysis",
    "steps": [
      "Document authentication method",
      "Check for remember me functionality",
      "Document failed login handling",
      "Review session management"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Password Reset Flow Analysis",
    "steps": [
      "Document request flow",
      "Check email/SMS verification",
      "Document password update process",
      "Review security measures"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Profile Management Flow Analysis",
    "steps": [
      "Document view profile functionality",
      "Document edit profile functionality",
      "Check avatar/photo upload",
      "Review settings changes"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Primary User Actions Documentation",
    "steps": [
      "Identify what users do most in application",
      "Document top 5-10 user workflows",
      "Map steps for each workflow",
      "Note any multi-step processes"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "CRUD Operations Mapping",
    "steps": [
      "Document Create operations for each entity",
      "Document Read operations for each entity",
      "Document Update operations for each entity",
      "Document Delete operations for each entity"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Business Rules Identification",
    "steps": [
      "Document pricing calculations",
      "Document discount logic",
      "Document permission rules",
      "Document workflow states",
      "Document validation rules",
      "Document data transformation rules"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "State Machines Documentation",
    "steps": [
      "Identify any state-based workflows",
      "Document state transitions",
      "Note what triggers state changes",
      "Document validation for each state"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Feature Categorization by Complexity",
    "steps": [
      "Identify simple features (1-2 files, basic logic)",
      "Identify medium features (3-5 files, some business logic)",
      "Identify complex features (6+ files, complex logic, external integrations)"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Feature Categorization by Priority",
    "steps": [
      "Identify critical features (app can't function without)",
      "Identify high priority features (important for core functionality)",
      "Identify medium priority features (nice to have, enhances experience)",
      "Identify low priority features (optional, edge case, rarely used)"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Feature Categorization by User Type",
    "steps": [
      "List public/anonymous features",
      "List authenticated user features",
      "List admin/privileged user features",
      "List system/background features"
    ],
    "passes": false
  },
  {
    "category": "documentation",
    "description": "Create Feature Inventory Document",
    "steps": [
      "Create feature-inventory.txt or similar file",
      "List all user features grouped by category",
      "List all API endpoints grouped by resource",
      "List all background jobs with schedules",
      "Add total feature count"
    ],
    "passes": false
  },
  {
    "category": "documentation",
    "description": "Create User Flow Diagrams",
    "steps": [
      "Use Mermaid (mermaid_preview tool) to create diagrams - NEVER use ASCII art or text diagrams",
      "Create flow diagram for user registration",
      "Create flow diagram for user login",
      "Create flow diagrams for key workflows",
      "Document each step in the flow",
      "Save diagrams as .svg files using mermaid_save tool"
    ],
    "passes": false
  },
  {
    "category": "documentation",
    "description": "Create Feature Priority Matrix",
    "steps": [
      "Create table with Feature, Complexity, Priority, User Type columns",
      "Add test priority column",
      "Fill in all features from inventory",
      "Sort by priority"
    ],
    "passes": false
  }
]
```

---

## Definition of Done

Phase 3 is complete when:

- Complete feature inventory created
- All user-facing features listed
- All API endpoints documented
- All CRUD operations identified
- User flows documented for primary journeys
- Business rules documented
- Feature count recorded
- Features categorized by complexity and priority
- You can explain what the application does to a stakeholder

---

## Tips for Finding Features

**Use the Application:**
- Click every menu item
- Fill out every form
- Check for modals, dropdowns, tooltips
- Try different user roles/permissions
- Check mobile vs desktop views

**Search the Code:**
- Routes: `grep -r "get\|post\|put\|delete" app/routes`
- Forms: Look for `<form>` tags or form components
- API calls: Search for `fetch`, `axios`, `http.get`
- Buttons: Search for `onClick`, `onSubmit`

**Check Documentation:**
- API documentation (Swagger, Postman collections)
- User manuals
- Feature specification documents
- Ticket/issue trackers (JIRA, GitHub issues)

---

## Common Mistakes to Avoid

- Don't forget admin features
- Don't miss API-only features (used by mobile apps, etc.)
- Don't overlook background processes
- Don't skip deprecated features (they still need testing)
- Don't assume - verify every feature exists in code

---

**Previous:** [Phase 2: Architecture Review](02-architecture-review.md)
**Next:** [Phase 4: Quality & Security Assessment](04-quality-security.md)

**Need More Detail?** See [reference-detailed-execution-plan.md](reference-detailed-execution-plan.md) Phase 3
