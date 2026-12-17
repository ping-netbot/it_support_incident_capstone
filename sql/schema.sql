-- ============================================================================
-- NileTech Support Desk - IT Support Incident Management System
-- sql/schema.sql
--
-- Target engine: SQLite 3 (the engine available on the build machine, and one of
-- the two the brief allows). Every constraint used here also exists in
-- PostgreSQL; the notes below give the PostgreSQL type where it differs.
--
-- Design rules followed:
--   * snake_case table and column names, one fact per column.
--   * Every table has a surrogate primary key, and every relationship is
--     protected by a foreign key.
--   * Status, priority, device type, log kind and network result values are
--     restricted with CHECK constraints, so the database itself rejects an
--     invalid value instead of trusting the application.
--   * Third normal form: no repeating groups, no partial dependencies, and no
--     column that can be derived from another table. A ticket refers to its
--     employee, device, category and technician by id, so a name change is one
--     row update, not a sweep through history.
--
-- PostgreSQL notes:
--   INTEGER PRIMARY KEY AUTOINCREMENT  ->  GENERATED ALWAYS AS IDENTITY
--   TEXT                               ->  TEXT / VARCHAR(n)
--   DATETIME                           ->  TIMESTAMPTZ
--   The CHECK constraints are identical.
-- ============================================================================

PRAGMA foreign_keys = ON;

-- Drop in dependency order so the script can be re-run on a clean database.
DROP TABLE IF EXISTS network_checks;
DROP TABLE IF EXISTS ticket_logs;
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS ticket_categories;
DROP TABLE IF EXISTS devices;
DROP TABLE IF EXISTS technicians;
DROP TABLE IF EXISTS employees;

-- ---------------------------------------------------------------------------
-- employees: the people who raise tickets. They are not support staff, so they
-- are a separate table from technicians.
-- ---------------------------------------------------------------------------
CREATE TABLE employees (
    employee_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name     TEXT    NOT NULL,
    email         TEXT    NOT NULL UNIQUE,
    department    TEXT    NOT NULL,
    office        TEXT    NOT NULL,
    hired_on      DATE    NOT NULL,
    is_active     INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    CHECK (length(trim(full_name)) > 0),
    CHECK (email LIKE '%_@_%._%')
);

-- ---------------------------------------------------------------------------
-- technicians: the support agents who own tickets.
-- level is the support tier, and it drives the assignment rules in queries.sql.
-- ---------------------------------------------------------------------------
CREATE TABLE technicians (
    technician_id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name     TEXT    NOT NULL,
    email         TEXT    NOT NULL UNIQUE,
    team          TEXT    NOT NULL,
    level         TEXT    NOT NULL CHECK (level IN ('L1', 'L2', 'L3')),
    is_active     INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
    CHECK (email LIKE '%_@_%._%')
);

-- ---------------------------------------------------------------------------
-- devices: the hardware each employee uses. A device belongs to exactly one
-- employee; an employee may have several (laptop plus phone, for example).
-- ---------------------------------------------------------------------------
CREATE TABLE devices (
    device_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    employee_id   INTEGER NOT NULL,
    asset_tag     TEXT    NOT NULL UNIQUE,
    hostname      TEXT    NOT NULL UNIQUE,
    device_type   TEXT    NOT NULL CHECK (device_type IN ('laptop', 'desktop', 'phone', 'printer', 'router')),
    operating_system TEXT NOT NULL,
    ip_address    TEXT,
    last_seen_at  DATETIME,
    FOREIGN KEY (employee_id) REFERENCES employees (employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- ---------------------------------------------------------------------------
-- ticket_categories: the reason a ticket exists. A lookup table rather than a
-- free-text column, so reporting by category is a join and not a spelling
-- lottery.
-- ---------------------------------------------------------------------------
CREATE TABLE ticket_categories (
    category_id   INTEGER PRIMARY KEY AUTOINCREMENT,
    name          TEXT    NOT NULL UNIQUE,
    description   TEXT    NOT NULL,
    default_priority TEXT NOT NULL DEFAULT 'medium'
        CHECK (default_priority IN ('low', 'medium', 'high', 'critical'))
);

-- ---------------------------------------------------------------------------
-- tickets: the incident itself.
--
--   * device_id is nullable because some incidents are not tied to one machine
--     (an office-wide DNS failure, for example).
--   * technician_id is nullable because a new ticket may be unassigned.
--   * resolved_at is nullable and may never precede created_at.
--   * status and priority are closed sets enforced by CHECK.
-- ---------------------------------------------------------------------------
CREATE TABLE tickets (
    ticket_id     INTEGER PRIMARY KEY AUTOINCREMENT,
    ticket_ref    TEXT    NOT NULL UNIQUE,
    employee_id   INTEGER NOT NULL,
    device_id     INTEGER,
    category_id   INTEGER NOT NULL,
    technician_id INTEGER,
    title         TEXT    NOT NULL,
    description   TEXT    NOT NULL,
    priority      TEXT    NOT NULL DEFAULT 'medium'
        CHECK (priority IN ('low', 'medium', 'high', 'critical')),
    status        TEXT    NOT NULL DEFAULT 'new'
        CHECK (status IN ('new', 'assigned', 'in_progress', 'waiting', 'resolved', 'closed')),
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at   DATETIME,
    CHECK (length(trim(title)) > 0),
    CHECK (resolved_at IS NULL OR resolved_at >= created_at),
    CHECK (status <> 'resolved' OR resolved_at IS NOT NULL),
    FOREIGN KEY (employee_id) REFERENCES employees (employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (device_id) REFERENCES devices (device_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
    FOREIGN KEY (category_id) REFERENCES ticket_categories (category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (technician_id) REFERENCES technicians (technician_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

-- ---------------------------------------------------------------------------
-- ticket_logs: the append-only troubleshooting diary for a ticket. Deleting a
-- ticket deletes its log, which is why the delete in queries.sql needs no
-- separate cleanup statement.
-- ---------------------------------------------------------------------------
CREATE TABLE ticket_logs (
    log_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    ticket_id     INTEGER NOT NULL,
    technician_id INTEGER,
    kind          TEXT    NOT NULL CHECK (kind IN ('note', 'status_change', 'diagnosis', 'fix')),
    note          TEXT    NOT NULL,
    minutes_spent INTEGER NOT NULL DEFAULT 0 CHECK (minutes_spent >= 0),
    created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (length(trim(note)) > 0),
    FOREIGN KEY (ticket_id) REFERENCES tickets (ticket_id)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (technician_id) REFERENCES technicians (technician_id)
        ON UPDATE CASCADE ON DELETE SET NULL
);

-- ---------------------------------------------------------------------------
-- network_checks: the measured evidence behind a network ticket. A ticket may
-- carry several checks (ping then DNS then a port test), which is why this is a
-- child table and not columns on tickets.
-- ---------------------------------------------------------------------------
CREATE TABLE network_checks (
    check_id      INTEGER PRIMARY KEY AUTOINCREMENT,
    ticket_id     INTEGER NOT NULL,
    check_type    TEXT    NOT NULL CHECK (check_type IN ('ping', 'dns', 'traceroute', 'port_scan', 'speed')),
    target        TEXT    NOT NULL,
    result        TEXT    NOT NULL CHECK (result IN ('pass', 'fail', 'slow', 'timeout')),
    latency_ms    REAL    CHECK (latency_ms IS NULL OR latency_ms >= 0),
    packet_loss_pct REAL  CHECK (packet_loss_pct IS NULL OR (packet_loss_pct >= 0 AND packet_loss_pct <= 100)),
    checked_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    notes         TEXT,
    FOREIGN KEY (ticket_id) REFERENCES tickets (ticket_id)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- ---------------------------------------------------------------------------
-- Indexes for the questions the support desk actually asks: my open tickets,
-- this technician's queue, and the history of one device.
-- ---------------------------------------------------------------------------
CREATE INDEX idx_tickets_status ON tickets (status);
CREATE INDEX idx_tickets_priority ON tickets (priority);
CREATE INDEX idx_tickets_technician ON tickets (technician_id);
CREATE INDEX idx_tickets_employee ON tickets (employee_id);
CREATE INDEX idx_tickets_device ON tickets (device_id);
CREATE INDEX idx_ticket_logs_ticket ON ticket_logs (ticket_id);
CREATE INDEX idx_network_checks_ticket ON network_checks (ticket_id);
