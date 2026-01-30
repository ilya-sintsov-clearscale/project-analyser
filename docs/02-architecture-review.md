# Project Plan

## Overview
Architecture and design review phase to map out system architecture, understand design patterns, and document data flow.

**Reference:** `reference-detailed-execution-plan.md` Phase 2

---

## Task List

```json
[
  {
    "category": "feature",
    "description": "High-Level Architecture - Identify Pattern",
    "steps": [
      "Identify architecture pattern (MVC, MVVM, microservices, monolith, layered)",
      "Document the pattern and why it fits this project",
      "List all major components (frontend, backend, database, cache)",
      "Draw or describe component relationships"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Map External Dependencies",
    "steps": [
      "List all external APIs used",
      "Identify third-party services (payment, email, auth)",
      "Document cloud services (AWS, Azure, GCP)",
      "Note any webhooks or event listeners",
      "Identify scheduled jobs or background workers"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Authentication & Authorization Review",
    "steps": [
      "Identify how users authenticate (JWT, sessions, OAuth)",
      "Document where credentials are stored",
      "Document how authorization is checked",
      "Review password handling (hashing, storage)",
      "Check for multi-factor authentication",
      "Document API key/token management"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Code Organization - Review Module Structure",
    "steps": [
      "Document how code is split into modules/packages",
      "Identify layers (presentation, business logic, data access)",
      "Check for separation of concerns",
      "Note any circular dependencies",
      "Review import/export patterns"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Identify Design Patterns",
    "steps": [
      "Check for Singleton pattern usage",
      "Check for Factory pattern usage",
      "Check for Observer/Event pattern usage",
      "Check for Repository pattern usage",
      "Check for Dependency injection usage",
      "Document other patterns found"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Code Organization Quality Assessment",
    "steps": [
      "Verify naming conventions are consistent",
      "Check for code duplication",
      "Review utilities and helpers organization",
      "Verify clear separation between business logic and infrastructure"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Database Architecture",
    "steps": [
      "Identify what database(s) are used",
      "Determine if SQL or NoSQL",
      "Count databases/schemas",
      "Check for read replicas",
      "Check for database sharding"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Data Models Review",
    "steps": [
      "List all main entities/tables",
      "Document relationships between entities",
      "Review foreign keys and constraints",
      "Check for database migrations",
      "Identify data validation rules"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Data Access Pattern Review",
    "steps": [
      "Identify how data is accessed (ORM, query builder, raw SQL)",
      "Review query patterns for optimization",
      "Check for N+1 query problems",
      "Look for database connection pooling",
      "Identify transaction handling"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Caching & Performance Review",
    "steps": [
      "Check if caching is implemented (Redis, Memcached, in-memory)",
      "Document what is cached",
      "Document cache invalidation strategy",
      "Note any performance optimizations"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Internal Communication Review",
    "steps": [
      "Document how frontend and backend communicate",
      "Identify API format (REST, GraphQL, gRPC, WebSocket)",
      "Document key API endpoints",
      "Review request/response formats",
      "Check error handling in API calls"
    ],
    "passes": false
  },
  {
    "category": "feature",
    "description": "Event-Driven Architecture Review (if applicable)",
    "steps": [
      "Check for message queues (RabbitMQ, Kafka, SQS)",
      "Document what events are published/consumed",
      "Document event flow",
      "Review error handling for async operations"
    ],
    "passes": false
  },
  {
    "category": "documentation",
    "description": "Create Architecture Diagram",
    "steps": [
      "Use Mermaid (mermaid_preview tool) to create diagrams - NEVER use ASCII art or text diagrams",
      "Draw main components as boxes",
      "Add communication paths as arrows",
      "Include external services",
      "Include databases",
      "Include caching layers",
      "Save diagram as .svg file using mermaid_save tool"
    ],
    "passes": false
  },
  {
    "category": "documentation",
    "description": "Create Component Documentation",
    "steps": [
      "Document each component's name and purpose",
      "List technology used for each component",
      "Document dependencies between components",
      "List which components use this component",
      "List key files for each component"
    ],
    "passes": false
  },
  {
    "category": "documentation",
    "description": "Document Data Flow for Critical Operations",
    "steps": [
      "Document user action",
      "Document frontend handling",
      "Document API call",
      "Document backend processing",
      "Document database operation",
      "Document response flow back to user"
    ],
    "passes": false
  },
  {
    "category": "documentation",
    "description": "Create External Integration List",
    "steps": [
      "List service name for each integration",
      "Document purpose of each service",
      "Document integration point in code",
      "Document API key storage location",
      "Add link to external service documentation"
    ],
    "passes": false
  }
]
```

---

## Definition of Done

Phase 2 is complete when:

- Architecture diagram is created or updated
- All major components are identified and documented
- Data flow is documented for critical paths
- External dependencies and integrations are mapped
- Authentication/authorization mechanisms are understood
- You can draw the system architecture from memory
- You understand how data flows through the system

---

## Common Patterns to Look For

**MVC Pattern:**
- Models: Data structures and business logic
- Views: UI components
- Controllers: Request handlers

**Layered Architecture:**
- Presentation Layer: UI
- Business Logic Layer: Core functionality
- Data Access Layer: Database operations

**Microservices:**
- Independent services
- Service discovery
- API gateway
- Inter-service communication

---

## Tips

- Start with a high-level view, then drill down
- Use code search to find key files (grep, IDE search)
- Follow a single request from start to finish
- **Create diagrams using Mermaid only** - Use mermaid_preview and mermaid_save tools to generate .svg files
- Never create ASCII art or text-based diagrams in .txt files
- Ask developers about unclear architectural decisions

---

**Previous:** [Phase 1: Initial Discovery](01-initial-discovery.md)
**Next:** [Phase 3: Feature Identification](03-feature-identification.md)

**Need More Detail?** See [reference-detailed-execution-plan.md](reference-detailed-execution-plan.md) Phase 2
