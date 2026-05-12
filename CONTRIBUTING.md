# Contributing to "What's for dinner?"

Welcome! To ensure our team maintains professional engineering standards, all contributors must follow these engineering and Agile practices.

## Pair Programming & Commits

As per our course requirements, **pair programming is mandatory**. To prove this:

1. **Co-authored-by tags:** Every commit made during a pair session MUST include the co-author's information at the end of the commit message.
   ```text
   feat: implement intelligent search logic
   
   Co-authored-by: Name <email@example.com>
   ```
2. **Commit Messages:** Keep them concise and descriptive (1-line messages preferred).

## Workflow Strategy

- **Feature Branching:** Never push directly to `main`. Use `feat/feature-name` or `fix/bug-name`.
- **Pull Requests:** All code must go through a PR and receive at least one approving review.
- **CI Checks:** The GitHub Actions pipeline (Linting, Testing, SonarQube) must pass before a merge is allowed.

## Definition of Done (DoD)

A User Story is only considered **Done** when:
1. **Integrated Testing:** Both Unit Tests (logic) and Integration Tests (full flows) are implemented and passing.
2. **Code Quality:** Static analysis in **SonarQube** shows no new critical code smells or vulnerabilities.
3. **Documentation:** The `README.md` and any relevant design diagrams are updated.
4. **Peer Review:** The code has been reviewed and approved by another team member.

## AI Assistance

When using AI tools (Gemini, ChatGPT, Copilot):
- Apply the `MisterAI` label to the corresponding GitHub Issue.
- Ensure the AI-generated code follows our project's architectural patterns (Layered Architecture).
