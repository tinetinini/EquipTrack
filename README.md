# EquipTrack

### Equipment Borrowing Management System

An academic database management system designed to manage
equipment inventory, borrowing requests, approval, release,
return processing, and database-level access control.

## Project Status

Repository initialization completed.
Implementation uploads and final integration are pending.

## Project Objectives

- Centralize equipment inventory and borrowing records.
- Maintain accurate equipment availability.
- Enforce borrowing and return business rules.
- Protect data through database-level access control.
- Preserve data integrity through constraints and transactions.
- Demonstrate advanced relational database concepts.

## Technology Stack

| Technology | Purpose |
|---|---|
| PostgreSQL 18.3 | Relational database management |
| pgAdmin 4 | Database administration and SQL execution |
| SQL | Schema, queries, routines, and security |
| PL/pgSQL | Functions, procedures, and triggers |
| Python | Automated security testing |
| Git and GitHub | Version control and collaboration |

## System Workflow

Borrower submits request
-> Staff reviews request
-> Equipment is released
-> Equipment is returned
-> Borrowing transaction is completed

## Database Architecture

- Official database: equiptrack_team
- Schema: equiptrack
- Schema version: v1.0
- Nine core relational tables
- Two database views
- Two performance indexes
- Four stored procedures
- Four calculation and identity functions
- Four business triggers

## Database Security

EquipTrack uses Role-Based Access Control (RBAC),
Row-Level Security (RLS), and controlled routine execution.

| Group Role | Responsibility |
|---|---|
| equip_admin | Authorized administration and staff operations |
| equip_custodian | Equipment borrowing lifecycle management |
| equip_borrower | Request submission and own-record access |

The security implementation includes three group roles,
five application login users, four RLS-enabled tables,
and nine RLS policies.

## Repository Structure

    EquipTrack/
    |-- database/
    |-- documentation/
    |-- diagrams/
    |-- testing/
    |-- presentation/
    |-- setup/
    |-- README.md
    |-- CONTRIBUTING.md
    `-- .gitignore

## Team Responsibilities

| Member | Assigned Responsibility |
|---|---|
| Member 1 | System analysis and CRUD |
| Member 2 | Database design, schema, and sample data |
| Member 3 | Queries, views, and indexes |
| Member 4 | Functions, procedures, triggers, and transactions |
| Member 5 | Database security and RBAC |
| Member 6 | Final integration and acceptance testing |

## Testing and Verification

Member 5 reported the following verified results:

| Testing Phase | Passed | Total |
|---|---:|---:|
| Installation verification | 157 | 157 |
| Functional security testing | 96 | 96 |
| Final verification | 33 | 33 |
| Combined check executions | 286 | 286 |

The combined count includes overlapping verification coverage.
Supporting evidence will be uploaded during repository integration.

Final system acceptance testing remains pending.

## Installation

Detailed installation instructions will be provided in
the setup directory after the reviewed SQL implementation
files have been uploaded.

Do not execute unreviewed scripts against an existing database.

## Contribution Guidelines

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Security Notice

Database passwords, credentials, password hashes,
private backups, and sensitive records must never be committed.

## Academic Project

Developed as an academic Database Management Systems
final project at Caraga State University.
