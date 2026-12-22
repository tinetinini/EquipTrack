# Contribution Guidelines

## Branching Strategy

- main: Final approved submission.
- develop: Integration and review branch.
- feature branches: Individual member contributions.

## Assigned Branches

| Member | Branch |
|---|---|
| 1 | feature/system-analysis-crud |
| 2 | feature/database-design |
| 3 | feature/queries-optimization |
| 4 | feature/advanced-database |
| 5 | feature/security-rbac |
| 6 | feature/final-integration |

## Contribution Workflow

1. Clone the repository.
2. Switch to your assigned feature branch.
3. Synchronize your branch with develop when needed.
4. Add only your assigned and reviewed deliverables.
5. Review staged changes before committing.
6. Commit using a clear descriptive message.
7. Push your feature branch.
8. Open a pull request targeting develop.
9. Wait for review before merging.

Do not push unfinished implementation directly to main.

## Commit Message Examples

- feat: add database schema
- feat: implement borrowing procedures
- feat: configure role-based access control
- test: add security verification results
- docs: add database design documentation
- fix: correct SQL constraint validation

## Database Rules

- Preserve the approved schema v1.0.
- Coordinate changes to shared database objects.
- Do not overwrite another member's implementation.
- Test SQL changes before submitting a pull request.
- Preserve official sample data.
- Document implementation dependencies.
- Keep existing SQL numbering where applicable.

## Security Rules

- Never commit passwords or connection credentials.
- Never commit password hashes or private database backups.
- Review screenshots and CSV files for sensitive information.
- Use verified synthetic sample data only.
- Configure application passwords locally.

## Review Requirements

Pull requests should describe the implemented changes,
testing evidence, affected files, and known limitations.

Final integration must be reviewed before merging
develop into main.
