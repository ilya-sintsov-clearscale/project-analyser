# Project Context for LLM Analysis

**INSTRUCTIONS:** Fill out this template to help LLM assistants understand your project. This helps the AI provide better, more targeted assistance when using the testing framework.

**IMPORTANT:** Your project code should be located in `/project` directory. The LLM will analyze code in `/project`, not in the framework root or `docs/` folder.

---

## Project Overview

**Project Name:** [Your project name]

**Project Type:** [Web app / Mobile app / API / Library / Desktop app / Other]

**Brief Description:**
[What does this project do? 1-3 sentences]

**Primary Language(s):** [JavaScript, Python, Java, Go, etc.]

**Framework(s):** [React, Django, Spring Boot, Express, etc.]

---

## Repository Structure

**IMPORTANT:** Your project code is in `/project` directory. Tell the LLM the structure within `/project`.

### Source Code Location
**Main source code directory:** `/project/src/` [or /project/app/, /project/lib/, etc.]

**Key subdirectories:**
- `/project/src/api/` - [Description: API endpoints]
- `/project/src/models/` - [Description: Data models]
- `/project/src/services/` - [Description: Business logic]
- `/project/src/components/` - [Description: UI components]
- [Add more as needed]

### Test Location
**Test directory:** `/project/tests/` [or /project/test/, /project/__tests__/, /project/spec/]

**Test structure:**
- `/project/tests/unit/` - [Unit tests]
- `/project/tests/integration/` - [Integration tests]
- `/project/tests/e2e/` - [End-to-end tests]

### Configuration Files
**Important config files:**
- `/project/package.json` - [Node.js dependencies]
- `/project/.env.example` - [Environment variables template]
- `/project/docker-compose.yml` - [Docker configuration]
- [Add others]

### What to IGNORE
**Directories/files to skip during analysis:**
- `/project/node_modules/` - Dependencies
- `/project/dist/` or `/project/build/` - Build output
- `/project/.git/` - Git metadata
- Root `docs/` - Framework documentation (not your project docs)
- [Add others specific to your project]

---

## Technology Stack

### Frontend (if applicable)
- **Framework:** [React, Vue, Angular, vanilla JS]
- **UI Library:** [Material-UI, Bootstrap, Tailwind, etc.]
- **State Management:** [Redux, MobX, Context API, etc.]
- **Build Tool:** [Webpack, Vite, Parcel, etc.]

### Backend (if applicable)
- **Framework:** [Express, Django, Spring Boot, Flask, etc.]
- **Language:** [Node.js, Python, Java, Go, etc.]
- **API Type:** [REST, GraphQL, gRPC, etc.]

### Database
- **Type:** [PostgreSQL, MySQL, MongoDB, Redis, etc.]
- **ORM/ODM:** [Sequelize, TypeORM, Mongoose, etc.]
- **Migrations:** [How are migrations handled?]

### External Services
**Third-party integrations:**
- [Stripe - Payment processing]
- [SendGrid - Email service]
- [AWS S3 - File storage]
- [Add others]

### Authentication
- **Method:** [JWT, Sessions, OAuth, Auth0, Firebase Auth, etc.]
- **Implementation location:** [src/auth/, middleware/auth.js, etc.]

---

## Key Features to Review

List the main features of your application. This helps LLM focus on what matters.

### Critical Features (Must test thoroughly)
1. **[Feature name]** - [Brief description] - Location: [/project/src/...]
2. **[Feature name]** - [Brief description] - Location: [/project/src/...]

### High-Priority Features
1. **[Feature name]** - [Brief description] - Location: [/project/src/...]
2. **[Feature name]** - [Brief description] - Location: [/project/src/...]

### Medium-Priority Features
[List]

### Low-Priority Features (Can defer if needed)
[List]

---

## Known Issues or Concerns

**Security Concerns:**
- [Any known security issues or areas of concern]
- [e.g., "User input not validated in search feature"]

**Technical Debt:**
- [Areas with known issues]
- [e.g., "Authentication module needs refactoring"]

**Performance Issues:**
- [Known bottlenecks]
- [e.g., "Dashboard loads slowly with large datasets"]

**Untested Areas:**
- [Features with no tests]
- [e.g., "Payment integration has no tests"]

---

## Entry Points

**Where does execution start?**

### Application Entry Points
- **Main file:** [/project/src/index.js, /project/app/main.py, etc.]
- **Server startup:** [/project/src/server.js, etc.]
- **Key routes/endpoints:** [/project/src/routes/index.js, etc.]

### User Entry Points
- **Login page:** [/login or /project/components/Login.jsx]
- **Home page:** [/home or /project/components/Home.jsx]
- **Main dashboard:** [/dashboard]

---

## Business Logic Location

**Where is the core business logic?**

- **Validation rules:** [/project/src/validators/, /project/models/validation.js]
- **Business rules:** [/project/src/services/business-rules.js]
- **Calculations:** [/project/src/utils/calculations.js]
- **Workflows:** [/project/src/workflows/]

---

## API Documentation

**If this is an API or has an API:**

**API endpoint patterns:**
- Authentication: `POST /api/auth/login`
- Users: `GET/POST/PUT/DELETE /api/users/:id`
- [Add main endpoint patterns]

**API documentation location:**
- [Swagger docs at /api-docs]
- [Postman collection at /project/docs/api/]
- [OpenAPI spec at /project/api-spec.yml]

---

## Testing Information

### Existing Tests
**Current test coverage:** [X%] (if known)

**Test frameworks used:**
- Unit: [Jest, PyTest, JUnit, etc.]
- Integration: [Supertest, etc.]
- E2E: [Cypress, Selenium, Playwright, etc.]

**How to run tests:**
```bash
npm test              # Unit tests
npm run test:e2e      # E2E tests
npm run test:coverage # Coverage report
```

### Test Gaps
**Known untested areas:**
- [Feature X has no tests]
- [Integration with Service Y not tested]

---

## Development Workflow

**How to set up locally:**
```bash
1. git clone [repo-url]
2. npm install  # or pip install, etc.
3. cp .env.example .env
4. npm run dev
```

**How to build:**
```bash
npm run build
```

**How to deploy:**
[Brief deployment process or "See DEPLOY.md"]

---

## Team Context

**Team size:** [Number of developers]

**Roles on team:**
- [X developers]
- [Y QA engineers]
- [Z DevOps engineers]

**Team expertise:**
- [Strong in: Backend development]
- [Weak in: Security testing]

---

## Project Goals for This Review

**Why are you reviewing this codebase?**
- [ ] Preparing for release
- [ ] Security audit required
- [ ] Creating comprehensive test plan
- [ ] Onboarding new team members
- [ ] Technical debt assessment
- [ ] Other: [Specify]

**Specific areas of focus:**
- [e.g., "Focus on authentication security"]
- [e.g., "Need test coverage for payment flow"]

**Timeline:**
- Review start date: [Date]
- Review completion target: [Date]
- Testing start date: [Date]

---

## Additional Context

**Anything else the LLM should know:**
- [Special considerations]
- [Unusual patterns used]
- [Legacy code areas]
- [Recent refactoring]

---

## Quick Reference for LLM

**When LLM analyzes this project, focus on:**
1. Source code in: [`/project/src/`] ← Main analysis target
2. Tests in: [`/project/tests/`]
3. Entry point: [`/project/src/index.js`]
4. Key features: [List top 3 most important features]

**Ignore these directories:**
- Root `docs/` (framework documentation - NOT your project)
- `/project/node_modules/` (dependencies)
- `/project/build/` or `/project/dist/` (build artifacts)

---

## Status

**Last Updated:** [Date]
**Updated By:** [Your name]
**Current Phase:** [Phase 1-11 from CHECKLIST.md]

---

**Note to LLM Assistants:** Read this file FIRST before analyzing the project. This context will help you provide more accurate and relevant assistance.
