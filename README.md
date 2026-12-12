# Arxitect

Arxitect is an agentic coding plugin that enforces best-practice software design & architecture. It adds implementation agents and architecture reviewers to your client that enforce API Design, Object-Oriented Design, and Clean Architecture standards.

Coding agents often burn context, waste tokens, implement partial solutions, or miss major components of coding tasks because they naturally implement repetitive, brittle, and tactical code. Software design principles weren't meant to be just for humans. They were meant to make all code easier and safer to read, understand, refactor, modify, extend, test, and maintain. Arxitect helps coding agents build robust software through best practice design and architecture. It helps coding agents write better code. And in turn, coding agents become more efficient and more accurate.

## How it works

Arxitect provides sub-agents and skills that can implement features and review code against established design principles. These will automatically trigger when the client determines architecture review is important for the requested changes or are relevant for the input prompt. Three specialized reviewers will examine your code from different angles:

- An **API Design Reviewer** assesses naming conventions, method signatures, parameter design, type safety, and REST endpoint design.
- An **Object Oriented Design Reviewer** checks SOLID principles, DRY violations, composition vs. inheritance choices, and design pattern applicability.
- A **Clean Architecture Reviewer** evaluates component cohesion (REP, CRP, CCP), component coupling (ADP, SDP, SAP), and quality attributes like maintainability and testability.

## What it contains

Arxitect contains the following agents:
  - `@architect` that will plan and implement your change using best practices.
  - `@architecture-review` that will review your code for adherence to best practices.
  - Three reviewer agents (`@api-design-reviewer`, `@oo-design-reviewer`, `@clean-architecture-reviewer`) that the orchestrators run for each review.

And it contains the following skills:
  - `/architect` that will plan and implement your change using best practices.
  - `/architecture-review` that will review your code for adherence to best practices.
  - `/api-design-review` that will audit your code for adherence to api design principles.
  - `/oo-design-review` that will audit your code for adherence to object oriented design principles.
  - `/clean-architecture-review` that will audit your code for adherence to clean architecture principles.

## Common Use Patterns

1. Run an architecture review for the module `x/`
2. Design and implement a new feature `Y`.
3. Please review your changes for software design principles.
4. Does class `Z` follow good object oriented design?
5. Build me new API routes for class `Z`.

## What it runs and sends

Arxitect is plain Markdown. It ships no scripts, hooks, or servers, makes no network requests, and sends no data anywhere. The reviewers only read your code. The architect only changes code to implement what you ask for.

## Support

Report bugs and request features at https://github.com/andonimichael/arxitect/issues.

## License

MIT. See `LICENSE`.
