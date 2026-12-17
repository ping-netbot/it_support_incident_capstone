-- ============================================================================
-- NileTech Support Desk - sample data, CRUD, filters, aggregation and joins
-- sql/queries.sql
--
-- Run order:  sqlite3 supportdesk.db < sql/schema.sql
--             sqlite3 supportdesk.db < sql/queries.sql
--
-- Every statement below was executed on the build machine and its real output is
-- recorded in evidence/sql_run_output.txt.
-- ============================================================================

PRAGMA foreign_keys = ON;

-- ---------------------------------------------------------------------------
-- 1. Sample data (CREATE)
-- ---------------------------------------------------------------------------

INSERT INTO employees (full_name, email, department, office, hired_on) VALUES
    ('Mariam Adel',    'mariam.adel@niletech.example',    'Finance',    'Cairo HQ',      '2021-03-15'),
    ('Youssef Hany',   'youssef.hany@niletech.example',   'Sales',      'Cairo HQ',      '2019-11-04'),
    ('Salma Nabil',    'salma.nabil@niletech.example',    'Engineering','Alexandria',    '2022-07-01'),
    ('Omar Fathy',     'omar.fathy@niletech.example',     'Engineering','Alexandria',    '2020-01-20'),
    ('Hana Kamal',     'hana.kamal@niletech.example',     'HR',         'Cairo HQ',      '2023-02-13'),
    ('Tarek Samir',    'tarek.samir@niletech.example',    'Finance',    'Remote',        '2018-09-30');

INSERT INTO technicians (full_name, email, team, level) VALUES
    ('Nour Ibrahim',  'nour.ibrahim@niletech.example',  'Service Desk', 'L1'),
    ('Karim Mostafa', 'karim.mostafa@niletech.example', 'Service Desk', 'L2'),
    ('Dina Salah',    'dina.salah@niletech.example',    'Network',      'L3'),
    ('Hassan Ali',    'hassan.ali@niletech.example',    'Field Support','L1');

INSERT INTO devices (employee_id, asset_tag, hostname, device_type, operating_system, ip_address, last_seen_at) VALUES
    (1, 'NT-LT-1042', 'fin-madel-lt',  'laptop',  'Windows 11 Pro', '10.20.4.21',  '2026-12-15 09:12:00'),
    (2, 'NT-LT-1087', 'sal-yhany-lt',  'laptop',  'Windows 11 Pro', '10.20.4.35',  '2026-12-15 08:47:00'),
    (3, 'NT-LT-1150', 'eng-snabil-lt', 'laptop',  'Ubuntu 24.04',   '10.20.5.18',  '2026-12-15 10:03:00'),
    (4, 'NT-DT-2011', 'eng-ofathy-dt', 'desktop', 'Windows 10 Pro', '10.20.5.22',  '2026-12-14 17:40:00'),
    (5, 'NT-LT-1177', 'hr-hkamal-lt',  'laptop',  'macOS 15.1',     '10.20.6.11',  '2026-12-15 09:55:00'),
    (6, 'NT-LT-1093', 'fin-tsamir-lt', 'laptop',  'Windows 11 Pro', '10.20.7.44',  '2026-12-12 14:20:00');

INSERT INTO ticket_categories (name, description, default_priority) VALUES
    ('Network / DNS',   'Name resolution failures, slow lookups, unreachable internal hosts', 'high'),
    ('Connectivity',    'No network access, intermittent drops, Wi-Fi problems',              'high'),
    ('Hardware',        'Failing disks, batteries, peripherals, printers',                    'medium'),
    ('Software',        'Application errors, installs, licence problems',                     'medium'),
    ('Account Access',  'Password resets, locked accounts, permission requests',              'low');

INSERT INTO tickets (ticket_ref, employee_id, device_id, category_id, technician_id, title, description, priority, status, created_at, updated_at, resolved_at) VALUES
    ('NT-1001', 1, 1, 1, 3, 'Internal portal resolves slowly after lunch',    'The intranet name resolves in 6-9 seconds between 13:00 and 15:00. Direct IP access is instant.', 'high',     'resolved',    '2026-12-10 13:20:00', '2026-12-10 16:05:00', '2026-12-10 16:05:00'),
    ('NT-1002', 2, 2, 1, NULL, 'DNS lookups fail on sales laptop',            'Browser reports DNS_PROBE_FINISHED_NXDOMAIN for all external names. Ping to 8.8.8.8 works.',      'high',     'new',         '2026-12-15 09:05:00', '2026-12-15 09:05:00', NULL),
    ('NT-1003', 3, 3, 2, 2, 'Wi-Fi drops every 20 minutes in Alexandria',     'Connection resets roughly every 20 minutes on the 5 GHz SSID only.',                              'medium',   'in_progress', '2026-12-14 11:10:00', '2026-12-15 09:30:00', NULL),
    ('NT-1004', 4, 4, 3, 4, 'Desktop does not wake from sleep',               'Machine needs a hard reset after sleeping overnight.',                                            'medium',   'assigned',    '2026-12-13 08:15:00', '2026-12-14 10:00:00', NULL),
    ('NT-1005', 5, 5, 4, 1, 'Payroll add-in missing from Excel',              'The payroll add-in disappeared after the last update.',                                           'low',      'waiting',     '2026-12-09 15:45:00', '2026-12-12 09:20:00', NULL),
    ('NT-1006', 6, 6, 1, 3, 'Remote worker cannot reach intranet by name',    'Split-tunnel VPN: internal names fail, public names resolve.',                                    'critical', 'in_progress', '2026-12-15 07:50:00', '2026-12-15 10:15:00', NULL),
    ('NT-1007', 1, 1, 5, 1, 'Password expired on finance portal',             'Account locked after password expiry; needs reset and unlock.',                                   'low',      'closed',      '2026-12-08 10:05:00', '2026-12-08 10:40:00', '2026-12-08 10:40:00'),
    ('NT-1008', 2, 2, 2, 2, 'Printer on third floor unreachable',             'Print jobs queue but never leave the spooler.',                                                   'medium',   'resolved',    '2026-12-11 12:30:00', '2026-12-11 15:10:00', '2026-12-11 15:10:00'),
    ('NT-1009', 3, 3, 1, NULL, 'Slow DNS for package registries',             'npm and pip installs stall on name resolution for 10+ seconds.',                                  'medium',   'new',         '2026-12-15 10:25:00', '2026-12-15 10:25:00', NULL),
    ('NT-1010', 4, 4, 3, 4, 'Laptop battery drains in under an hour',         'Battery health reported at 62 percent after 14 months.',                                          'low',      'waiting',     '2026-12-12 16:40:00', '2026-12-14 09:05:00', NULL);

INSERT INTO ticket_logs (ticket_id, technician_id, kind, note, minutes_spent, created_at) VALUES
    (1, 3, 'diagnosis', 'Ping to the portal IP answers in 12 ms; name lookup takes 6-9 s. Suspect resolver, not the host.', 20, '2026-12-10 14:10:00'),
    (1, 3, 'fix',       'Flushed the stale resolver cache entry and pointed the client at the secondary DNS server. Lookup back to 40 ms.', 25, '2026-12-10 16:00:00'),
    (2, NULL, 'note',   'User reports no external names resolve at all. Waiting for a technician to pick the ticket up.', 0, '2026-12-15 09:06:00'),
    (3, 2, 'diagnosis', 'Packet loss 3 percent on 5 GHz, 0 percent on 2.4 GHz in the same spot. Suspect access point radio or channel overlap.', 30, '2026-12-14 12:00:00'),
    (3, 2, 'note',      'Scheduled a site visit to swap the access point on the third floor of the Alexandria office.', 5, '2026-12-15 09:30:00'),
    (4, 4, 'diagnosis', 'Wake-on-LAN disabled in BIOS. Re-enabling and testing with a scheduled wake.', 15, '2026-12-14 10:00:00'),
    (5, 1, 'status_change', 'Moved to waiting on the vendor add-in package.', 5, '2026-12-12 09:20:00'),
    (6, 3, 'diagnosis', 'Internal names fail over VPN while public names resolve. VPN DNS suffix not pushed to the client.', 40, '2026-12-15 09:10:00'),
    (6, 3, 'fix',       'Pushed the internal DNS suffix through the VPN profile and reconnected. Internal names now resolve in 25 ms.', 20, '2026-12-15 10:15:00'),
    (7, 1, 'fix',       'Reset the password, unlocked the account, confirmed sign-in with the user.', 10, '2026-12-08 10:40:00'),
    (8, 2, 'fix',       'Printer had a stale DHCP reservation. Renewed the lease and reinstalled the queue.', 20, '2026-12-11 15:10:00'),
    (10, 4, 'note',     'Battery replacement approved; part ordered.', 5, '2026-12-14 09:05:00');

INSERT INTO network_checks (ticket_id, check_type, target, result, latency_ms, packet_loss_pct, checked_at, notes) VALUES
    (1, 'ping',   '10.20.1.10',              'pass',    12.0, 0.0, '2026-12-10 14:02:00', 'Portal host answers by IP'),
    (1, 'dns',    'intranet.niletech.example','slow',  6800.0, NULL,'2026-12-10 14:04:00', 'Name lookup took 6.8 s, IP path fine'),
    (1, 'dns',    'intranet.niletech.example','pass',    40.0, NULL,'2026-12-10 16:01:00', 'After cache flush and resolver change'),
    (2, 'ping',   '8.8.8.8',                 'pass',    28.0, 0.0, '2026-12-15 09:07:00', 'IP connectivity is fine'),
    (2, 'dns',    'example.com',             'fail',    NULL, NULL,'2026-12-15 09:08:00', 'NXDOMAIN for every external name'),
    (3, 'ping',   '10.20.5.1',               'slow',    95.0, 3.0, '2026-12-14 11:40:00', '3 percent loss on 5 GHz'),
    (6, 'dns',    'intranet.niletech.example','fail',    NULL, NULL,'2026-12-15 08:05:00', 'Internal name fails over VPN'),
    (6, 'dns',    'example.com',             'pass',    35.0, NULL,'2026-12-15 08:06:00', 'Public names resolve'),
    (6, 'dns',    'intranet.niletech.example','pass',    25.0, NULL,'2026-12-15 10:14:00', 'After pushing the DNS suffix'),
    (8, 'ping',   '10.20.3.50',              'timeout', NULL, 100.0,'2026-12-11 12:45:00', 'Printer did not answer'),
    (8, 'ping',   '10.20.3.50',              'pass',     4.0, 0.0, '2026-12-11 15:05:00', 'After DHCP lease renewal'),
    (9, 'dns',    'registry.npmjs.org',      'slow',  9200.0, NULL,'2026-12-15 10:30:00', 'Resolution stalls, transfer itself is fast');

-- ---------------------------------------------------------------------------
-- 2. READ: the queue a service desk actually looks at
-- ---------------------------------------------------------------------------

-- 2a. Open tickets, oldest first, with who raised them and who owns them.
SELECT t.ticket_ref,
       t.title,
       e.full_name  AS raised_by,
       COALESCE(tc.full_name, 'unassigned') AS owner,
       t.priority,
       t.status,
       t.created_at
FROM tickets t
JOIN employees e    ON e.employee_id = t.employee_id
LEFT JOIN technicians tc ON tc.technician_id = t.technician_id
WHERE t.status IN ('new', 'assigned', 'in_progress', 'waiting')
ORDER BY CASE t.priority
             WHEN 'critical' THEN 1
             WHEN 'high'     THEN 2
             WHEN 'medium'   THEN 3
             ELSE 4
         END,
         t.created_at ASC;

-- 2b. High and critical priority tickets only.
SELECT ticket_ref, title, priority, status, created_at
FROM tickets
WHERE priority IN ('high', 'critical')
ORDER BY created_at DESC;

-- 2c. Network-related tickets, with the evidence attached to them.
SELECT t.ticket_ref, t.title, c.name AS category, COUNT(n.check_id) AS checks,
       SUM(CASE WHEN n.result IN ('fail', 'timeout') THEN 1 ELSE 0 END) AS failed_checks
FROM tickets t
JOIN ticket_categories c ON c.category_id = t.category_id
LEFT JOIN network_checks n ON n.ticket_id = t.ticket_id
WHERE c.name IN ('Network / DNS', 'Connectivity')
GROUP BY t.ticket_id
ORDER BY failed_checks DESC, t.ticket_ref;

-- ---------------------------------------------------------------------------
-- 3. UPDATE
-- ---------------------------------------------------------------------------

-- 3a. Assign the unowned DNS ticket to the L3 network engineer.
UPDATE tickets
SET technician_id = 3,
    status = 'assigned',
    updated_at = CURRENT_TIMESTAMP
WHERE ticket_ref = 'NT-1002';

-- 3b. Log the assignment so the ticket history explains who did what.
INSERT INTO ticket_logs (ticket_id, technician_id, kind, note, minutes_spent)
SELECT ticket_id, 3, 'status_change', 'Assigned to the network queue and triaged as a resolver fault.', 5
FROM tickets WHERE ticket_ref = 'NT-1002';

-- 3c. Close a resolved ticket and stamp the time.
UPDATE tickets
SET status = 'closed',
    updated_at = '2026-12-10 16:30:00'
WHERE ticket_ref = 'NT-1001';

-- ---------------------------------------------------------------------------
-- 4. DELETE
-- ---------------------------------------------------------------------------

-- 4a. Remove a duplicate ticket. Its logs and network checks go with it through
--     ON DELETE CASCADE, so no orphan rows are left behind.
DELETE FROM tickets WHERE ticket_ref = 'NT-1009';

-- 4b. Prove the cascade: the log rows for the deleted ticket are gone.
SELECT COUNT(*) AS orphan_logs
FROM ticket_logs
WHERE ticket_id NOT IN (SELECT ticket_id FROM tickets);

-- ---------------------------------------------------------------------------
-- 5. Aggregation
-- ---------------------------------------------------------------------------

-- 5a. Ticket count by status.
SELECT status, COUNT(*) AS tickets
FROM tickets
GROUP BY status
ORDER BY tickets DESC;

-- 5b. Ticket count by category, with the share of the queue.
SELECT c.name AS category,
       COUNT(t.ticket_id) AS tickets,
       ROUND(100.0 * COUNT(t.ticket_id) / (SELECT COUNT(*) FROM tickets), 1) AS pct_of_all
FROM ticket_categories c
LEFT JOIN tickets t ON t.category_id = c.category_id
GROUP BY c.category_id
ORDER BY tickets DESC;

-- 5c. Workload per technician, including technicians with nothing open.
SELECT tc.full_name, tc.level,
       COUNT(t.ticket_id) AS open_tickets,
       COALESCE(SUM(l.minutes), 0) AS logged_minutes
FROM technicians tc
LEFT JOIN tickets t ON t.technician_id = tc.technician_id
     AND t.status IN ('new', 'assigned', 'in_progress', 'waiting')
LEFT JOIN (SELECT ticket_id, SUM(minutes_spent) AS minutes FROM ticket_logs GROUP BY ticket_id) l
     ON l.ticket_id = t.ticket_id
GROUP BY tc.technician_id
ORDER BY open_tickets DESC, logged_minutes DESC;

-- 5d. Average resolution time in hours, by priority.
SELECT priority,
       COUNT(*) AS resolved_tickets,
       ROUND(AVG((julianday(resolved_at) - julianday(created_at)) * 24), 2) AS avg_hours
FROM tickets
WHERE resolved_at IS NOT NULL
GROUP BY priority
ORDER BY avg_hours DESC;

-- ---------------------------------------------------------------------------
-- 6. JOINs (the brief asks for at least three)
-- ---------------------------------------------------------------------------

-- 6a. Ticket, employee and device: who is affected and on what machine.
SELECT t.ticket_ref, e.full_name AS employee, d.hostname, d.operating_system, t.status
FROM tickets t
JOIN employees e ON e.employee_id = t.employee_id
JOIN devices d   ON d.device_id = t.device_id
ORDER BY t.ticket_ref;

-- 6b. Ticket, technician and category: the queue grouped by owner and reason.
SELECT tc.full_name AS technician, c.name AS category, COUNT(*) AS tickets
FROM tickets t
JOIN technicians tc     ON tc.technician_id = t.technician_id
JOIN ticket_categories c ON c.category_id = t.category_id
GROUP BY tc.technician_id, c.category_id
ORDER BY tickets DESC;

-- 6c. Ticket and its network evidence: the measured proof behind each network fault.
SELECT t.ticket_ref, t.title, n.check_type, n.target, n.result, n.latency_ms, n.checked_at
FROM tickets t
JOIN network_checks n ON n.ticket_id = t.ticket_id
WHERE t.category_id = 1
ORDER BY t.ticket_ref, n.checked_at;

-- 6d. Four-table join: the full story of one incident, ready for the report.
SELECT t.ticket_ref,
       e.full_name AS employee,
       d.hostname,
       tc.full_name AS technician,
       l.kind,
       l.note,
       l.minutes_spent
FROM tickets t
JOIN employees e      ON e.employee_id = t.employee_id
LEFT JOIN devices d   ON d.device_id = t.device_id
JOIN ticket_logs l    ON l.ticket_id = t.ticket_id
LEFT JOIN technicians tc ON tc.technician_id = l.technician_id
WHERE t.ticket_ref = 'NT-1001'
ORDER BY l.created_at;
