# Software Engineering Brief - NileTech Support Desk

## 1. Problem statement

NileTech Support Desk handles every IT incident in the company by hand. Requests
arrive by phone, chat and walk-up, and an agent writes them into a shared
spreadsheet or a personal notebook. Three consequences follow, and all three were
named by the engineering lead:

* **Nothing joins up.** A ticket for "slow internal portal" does not record which
  machine was affected, which category of fault it was, or what the technician
  measured. When the same symptom returns two weeks later, the investigation
  starts from zero.
* **Ownership is unclear.** The spreadsheet has no assignment step, so a request
  can sit unowned for a day while two agents each assume the other has it.
* **Patterns are invisible.** Because categories are free text, "DNS" appears as
  `dns`, `DNS issue`, `name resolution` and `cannot resolve`. Counting incidents by
  cause is impossible, so the recurring resolver fault behind this capstone's
  network incident was never visible as a trend.

At the same time the desk is fielding a live network complaint: employees can
reach services by IP address, but names fail or resolve slowly. Proving the cause
requires evidence, not opinion, and that evidence has to end up attached to the
ticket so the next engineer can read it.

The system in this repository addresses both halves: a normalised ticket database
that records who, what, where and what was measured; and a documented
investigation method that turns command output and packet captures into a
conclusion the desk can act on.

## 2. Target users

| User | What they need | What the system gives them |
| --- | --- | --- |
| **Employees** (the reporters) | To raise an incident quickly, and to see it is owned and moving | A ticket with a reference, a category, a priority, an owner and a visible status |
| **IT support agents** (technicians) | A prioritised queue, the history of each incident, and a place to record findings | Assignment, status transitions, an append-only log per ticket, and network checks stored against the ticket |
| **System administrators** | To see patterns, workload and repeat offenders across devices and departments | Category and status reporting, technician workload, resolution-time statistics, and device history through foreign keys |

## 3. Main features

1. **Create ticket** - a reporter or an agent records an incident against an
   employee, optionally a device, with a category, priority and description. The
   database assigns a reference (`NT-1001`) and timestamps the creation.
2. **Assign ticket** - an agent takes ownership. Assignment sets the technician
   and moves the status from `new` to `assigned`.
3. **Update status** - the ticket moves through `new`, `assigned`, `in_progress`,
   `waiting`, `resolved`, `closed`. `resolved` requires a resolution timestamp.
4. **Log troubleshooting notes** - every action is appended to `ticket_logs` with
   its kind (`note`, `status_change`, `diagnosis`, `fix`) and minutes spent, so the
   history is a record rather than a memory.
5. **Review incident history** - one query returns a ticket with its employee,
   device, owner, log entries and measurements, which is what a handover needs.
6. **Record network checks** - `ping`, `dns`, `traceroute`, `port_scan` and `speed`
   results are stored against the ticket with latency, packet loss and a note. A
   network conclusion can therefore be audited later.

## 4. SDLC plan

The work followed a linear plan with a review gate at each phase; the Git history
in `evidence/git_history.txt` shows one commit per phase.

| Phase | What was produced | Gate before moving on |
| --- | --- | --- |
| 1. Requirements | This brief: problem, users, features, API concept | The five features cover every row of the problem statement |
| 2. Design | Workflow diagram (`docs/workflow_diagram.png`), ERD (`docs/erd.png`) | Every feature maps to a table or a transition in the diagrams |
| 3. Implementation - data | `sql/schema.sql` | Schema creates cleanly and every constraint fires when it should |
| 4. Implementation - operations | `sql/queries.sql` | Inserts, CRUD, filters, aggregation and four joins all return the expected rows |
| 5. Verification - system | `evidence/terminal_commands_log.txt` | The database rejects an invalid status, and the cascade delete leaves no orphans |
| 6. Investigation | `network/wireshark_capture.pcapng`, network commands in the evidence log | The conclusion is supported by both command output and packets |
| 7. Reporting | `docs/capstone_project_report.docx` | A reader who has not seen the work can follow it end to end |

## 5. API concept

The database is the contract; these are the operations an application layer would
expose over it. Each one maps to a statement that already exists in
`sql/queries.sql`, which is deliberate: the API surface was derived from the
queries, not invented separately.

| Operation | Method and path | Request body (essential fields) | Response | SQL behind it |
| --- | --- | --- | --- | --- |
| Create ticket | `POST /tickets` | `employee_id`, `category_id`, `title`, `description`, `priority`, `device_id?` | `201` with `ticket_ref`, `status`, `created_at` | `INSERT INTO tickets` |
| Update ticket | `PATCH /tickets/{ticket_ref}` | `status?`, `priority?`, `technician_id?` | `200` with the updated ticket | `UPDATE tickets ... WHERE ticket_ref = ?` |
| View ticket history | `GET /tickets/{ticket_ref}/history` | - | Ticket, employee, device, owner, log entries, network checks | The four-table join in section 6d of `queries.sql` |
| List open queue | `GET /tickets?status=open&sort=priority` | - | Ordered list of open tickets with owners | Section 2a of `queries.sql` |
| Add log entry | `POST /tickets/{ticket_ref}/logs` | `kind`, `note`, `minutes_spent`, `technician_id?` | `201` with the log row | `INSERT INTO ticket_logs` |
| Record network check | `POST /tickets/{ticket_ref}/network-checks` | `check_type`, `target`, `result`, `latency_ms?`, `packet_loss_pct?` | `201` with the check row | `INSERT INTO network_checks` |
| Ticket statistics | `GET /reports/tickets?group_by=status\|category` | - | Counts and shares | Sections 5a and 5b of `queries.sql` |

Error behaviour the API would inherit from the schema: `409` for a duplicate
`ticket_ref` or `email` (UNIQUE), `400` for an invalid `status`, `priority`,
`device_type`, `check_type` or `result` (CHECK), `422` when `resolved_at` is
missing on a `resolved` ticket, and `404` for an unknown reference.
