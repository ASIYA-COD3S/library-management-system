# Kisii University Library Management System API

This project builds a library management API and the applications, data services, and integrations that use it. Groups may use different programming languages, frameworks, databases, and tools. Their implementations must still provide the same observable API behavior described in the shared OpenAPI contract.

## Project contract

Use [`library-openapi-spec.yaml`](library-openapi-spec.yaml) as the canonical API contract. Do not build against a separate or older spec copy. The current contract describes **32 paths and 44 operations**, each with a unique `operationId`. It covers books, members, loans, reservations, fines, categories, authors, notifications, authentication, external integrations, and AI features.

The `servers` entry currently points to `http://localhost:3000/v1` for local development. Add the real deployment URL when it is confirmed. Student registry verification accepts `regNo` as a query parameter:

```text
GET /v1/external/students/verify?regNo=CS%2F0001%2F2022
```

Encode reserved characters such as `/` in query values. The notification contract includes a general notification operation and channel-specific email and SMS operations. The AI contract includes recommendations, natural-language search, demand forecasting, book categorization, and chatbot support.

## Validate the contract

Run an OpenAPI linter before merging changes. For example, with Node.js and `npx` available:

```bash
npx --yes @redocly/cli lint library-openapi-spec.yaml
```

The current spec has zero structural errors and four Redocly warnings:

- No license is listed because the project has not selected one.
- The linter flags `localhost`; it is the intentional local development server.
- `GET /health` and `GET /categories` have no 4xx responses because they are public reads without client-supplied input that would produce a client error.

Do not invent a license, deployment URL, or error response just to silence a warning. Revisit these items if project decisions or operation behavior change, and document the reason for any warning the team intentionally retains.

## Shared implementation principles

- **Contract first:** agree on the method, path, parameters, schemas, status codes, permissions, and business outcomes before separate groups implement consumers or providers.
- **Stack independent:** implementation details may differ. Requests and responses visible at the API boundary must remain compatible with the contract.
- **Test the boundary:** use shared examples and contract tests so that an implementation in one stack can serve a client written in another.
- **Mock while building:** frontend teams can work before the real backend is ready. A mock does not replace business logic, persistence, or backend authorization.
- **Coordinate changes:** propose contract changes to the affected groups, update this spec first once agreed, and then update mocks, clients, services, tests, and documentation.
- **Protect data:** use synthetic data for development; do not commit credentials, tokens, or real member records.

## Backend team implementation guide

For each operation owned by the backend group:

1. Read the operation in the OpenAPI spec and confirm its inputs, security requirements, success response, and documented errors.
2. Implement request validation for required fields, types, formats, allowed values, and limits.
3. Enforce authentication and authorization in the service. Do not trust a caller-supplied `memberId` when the member identity can be derived from a validated token. Define and test any librarian exception.
4. Apply the business rule, such as book availability, loan eligibility, renewal limits, reservation order, or fine status.
5. Read or write data through the database group's agreed interface. Preserve transaction and consistency rules for operations that change related records.
6. Return the documented status code and response shape. Use the shared error format and avoid exposing stack traces, database details, credentials, or private member data.
7. Add tests for success and relevant failure cases, including invalid input, missing resources, unauthorized access, conflicts, and dependency failures.

Organize code using the chosen stack's conventions. The contract does not require a particular controller, service, repository, or framework structure; it does require consistent behavior at the HTTP boundary.

**Backend handoff:** provide startup instructions, required configuration names (without secret values), implemented operations, test results, and known deviations from the contract. Resolve deviations with the other groups and update the spec when approved.

## Database and deployment team implementation guide

1. Model the project concepts and relationships needed by the API: books, authors, categories, members, loans, reservations, fines, and notifications.
2. Agree identifiers, ownership, lifecycle states, and integrity rules with backend teams before finalizing schemas.
3. Add appropriate keys, constraints, indexes, and migrations for the chosen database. Use transactions or equivalent guarantees for operations such as borrowing a copy or recording a payment.
4. Create synthetic seed data that lets backend and frontend teams exercise normal, empty, missing, and conflict cases.
5. Document how each environment is configured. Keep credentials and connection strings in environment-specific secret storage, not in source control.
6. Define backup, restore, logging, health, and monitoring practices appropriate to the selected deployment environment. Never log tokens or unnecessary personal data.
7. Coordinate changes to persisted fields or state transitions with the API and backend owners; do not silently change response behavior through a database migration.

**Database and deployment handoff:** provide schema diagrams or equivalent notes, migration and seed instructions, integrity rules, configuration requirements, and a restore or deployment check where applicable.

## Frontend team implementation guide

1. Read the canonical OpenAPI operation and identify the exact path, method, parameters, request body, response shape, and errors needed by the screen.
2. Start a contract-based mock server from this project directory with Prism:

   ```bash
   npx --yes @stoplight/prism-cli mock library-openapi-spec.yaml --port 4010
   ```

   Keep the mock process running. Prism lists the routes it serves. For the current spec, use `http://localhost:4010` as the mock base URL and append the listed path, such as `/books`. Do not add `/v1` to the Prism URL; the current Prism mock serves the operation paths without that server prefix. For the deployed API, use its confirmed base URL instead.

3. Store the base URL in the frontend's normal configuration mechanism so the team can switch between the mock and a real API without rewriting requests.
4. Use the documented request fields and parse the documented response fields. Handle loading, success, empty, validation, authentication, authorization, missing-resource, conflict, and server-error states.
5. Protected operations require a bearer token according to the spec. A placeholder such as `Bearer demo-token` can be used to exercise the mock; it is not a real credential and does not test real authentication.
6. Add a frontend test for the important user flow and its failure states. Confirm behavior against the mock, then repeat against a conforming backend when it is available.

Prism generates responses from the contract's examples and schemas. A generated mock is useful for building clients but may not preserve changes between requests or enforce library business rules. Use explicit examples or a stateful test service when a screen needs a predictable multi-step scenario.

**Frontend handoff:** provide the screens or flows implemented, configuration needed to set the API base URL, tests or demonstration steps, and any data or operations missing from the contract.

## Cross-team integration workflow

1. Assign an owner to every operation and identify dependent frontend, backend, and database groups.
2. Agree on request and response examples before work is split across stacks.
3. Let frontend groups build against the mock while backend and database groups implement the same operations.
4. Integrate using the shared contract and test requests across language and service boundaries.
5. Review authentication, ownership, pagination, error handling, and state transitions across all affected groups.
6. Demonstrate the integrated flow, record any mismatches, and assign owners for corrections.

## Definition of done

- The canonical OpenAPI file is used by all groups and has no structural errors.
- Each group has a named owner, run instructions, and a reviewable contribution.
- At least one feature works end to end across the API boundary.
- Important authentication, ownership, and business rules have relevant tests.
- Mocks or provider sandboxes are used when live credentials or services are unavailable.
- Remaining warnings, scope gaps, and implementation work have a reason, an owner, and a next step.
