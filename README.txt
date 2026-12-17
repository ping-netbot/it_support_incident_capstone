NileTech Support Desk - IT Support Incident Management & Network Troubleshooting System
=====================================================================================

Sprint 1 capstone (Engineering Foundations). This repository holds the technical
foundation of an IT support incident management system for NileTech Support Desk,
plus the investigation of one real network incident: "employees can reach some IP
addresses, but domain names fail or load slowly".

What is in here
---------------
docs/
  capstone_project_report.docx     The main report: brief, SDLC plan, workflow
                                   diagram, ERD, database explanation, SQL summary,
                                   Git evidence, terminal evidence, Wireshark
                                   packet analysis, troubleshooting conclusion,
                                   lessons learned.
  network_evidence_appendix.docx   Extended evidence: the full packet table, the
                                   full command outputs, and how the capture was
                                   taken.
  software_engineering_brief.md    Problem statement, users, features, SDLC plan
                                   and the API concept, in Markdown for review.
  erd.png                          Entity relationship diagram (source: erd.dot).
  workflow_diagram.png             Ticket lifecycle diagram (workflow.dot).

sql/
  schema.sql                       The complete DDL: seven tables, primary and
                                   foreign keys, NOT NULL, UNIQUE and CHECK
                                   constraints, and indexes for the support queue.
  queries.sql                      Sample data plus CRUD, filters, sorting,
                                   aggregation and four join queries.

evidence/
  terminal_commands_log.txt        Real terminal sessions: file operations, grep,
                                   wc, the SQLite runs, the network diagnostics and
                                   the capture commands, with exit codes.
  git_history.txt                  Exported Git history of this repository.
  sql_run_output.txt               The raw output of queries.sql.

network/
  wireshark_capture.pcapng         The capture analysed in the report.
  README.md                        Exactly how that capture was produced, what it
                                   contains, and how to take the office-network
                                   version on your own machine.
  capture_packets.py               The capture tool used (AF_PACKET + pcapng writer).
  dns_responder.py                 The small DNS responder that generated the DNS
                                   query and response.
  run_capture.sh                   The script that builds the lab segment and runs
                                   the capture end to end.

How to read this project
------------------------
1. Start with docs/capstone_project_report.docx. Section 2 states the problem,
   section 5 explains the database, section 8 walks the network incident.
2. Open sql/schema.sql next to the ERD in section 4 of the report.
3. sql/queries.sql is the proof the schema works; evidence/sql_run_output.txt is
   what it printed.
4. evidence/terminal_commands_log.txt is the command trail, including the commands
   that failed on this machine and why.
5. network/README.md is the honest account of the capture: what it is, what it is
   not, and how to reproduce it.

Environment used
----------------
Ubuntu 22.04, bash, SQLite 3.37, Python 3.10, graphviz, python-docx.
The schema targets SQLite (one of the two engines the brief allows) and every
constraint used also exists in PostgreSQL; sql/schema.sql lists the type
equivalents.

Git workflow
------------
The repository was built in phases and committed after each one: structure,
software engineering brief, diagrams, schema, queries, terminal evidence, network
evidence, and the report. The exported history is in evidence/git_history.txt.
