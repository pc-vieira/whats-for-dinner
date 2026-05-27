# Contributing to "What's for dinner?"

Welcome! To ensure our team maintains professional engineering standards, all contributors must follow these engineering and Agile practices.

## Agile Development

We follow an Agile methodology to ensure iterative progress and high-quality deliverables:

- **Sprints:** Our development is organized into 2-week sprints.
- **Sprint Planning:** At the start of each sprint, we select user stories from the product backlog and move them to the sprint backlog.
- **Issue Tracking:** Every task must be associated with a GitHub Issue.
- **Labels:** Use labels to categorize issues (`enhancement`, `bug`, `documentation`, `user story`, `MisterAI`).

## Pair Programming & Commits

As per our course requirements, **pair programming is mandatory**. To prove this:

1. **Co-authored-by tags:** Every commit made during a pair session MUST include the co-author's information at the end of the commit message.
   ```text
   feat: implement intelligent search logic

   Co-authored-by: Name <email@example.com>
   ```
2. **Commit Messages:** Follow the [Conventional Commits](https://www.conventionalcommits.org/) specification for clarity.

## Workflow Strategy

- **Feature Branching:** Never push directly to `main`. Use `feat/feature-name` or `fix/bug-name`.
- **Pull Requests:** All code must go through a PR and receive at least one approving review.
- **CI Checks:** The GitHub Actions pipeline (Linting, Testing, SonarQube) must pass before a merge is allowed.

## Definition of Done (DoD)

A User Story is only considered **Done** when:
1. **Functional Requirements:** All acceptance criteria defined in the User Story are met.
2. **Integrated Testing:** Both Unit Tests (logic) and Integration Tests (full flows) are implemented and passing.
3. **Code Quality:** 
   - Static analysis in **SonarQube** shows no new "Critical" or "Blocker" code smells.
   - Code coverage does not decrease from the previous state.
4. **Documentation:** 
   - The `README.md` and any relevant design diagrams are updated.
   - Code is documented with clear comments for complex logic.
5. **Peer Review:** The code has been reviewed and approved by at least one team member.
6. **Automation:** The code builds successfully on the CI/CD pipeline.

## AI Assistance

When using AI tools (Gemini, ChatGPT, Copilot):
- Apply the `MisterAI` label to the corresponding GitHub Issue.
- Ensure the AI-generated code follows our project's architectural patterns (Layered Architecture).
- **Mandatory Review:** AI-generated code MUST be thoroughly reviewed by a human team member.
