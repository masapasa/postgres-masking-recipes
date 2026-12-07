SELECT 'emails left' AS check, count(*) FROM users WHERE email !~ '^u[0-9a-f]{16}@example\.invalid$'
UNION ALL SELECT 'duplicate emails', count(*) - count(DISTINCT email) FROM users
UNION ALL SELECT 'orphaned orders', count(*) FROM orders o WHERE NOT EXISTS (SELECT 1 FROM users u WHERE u.email = o.customer_email)
UNION ALL SELECT 'real-looking phones', count(*) FROM users WHERE phone IS NOT NULL AND phone !~ '^\+1 555 01[0-9]{8}$'
UNION ALL SELECT 'exact birthdays', count(*) FROM users WHERE birth_date <> date_trunc('year', birth_date)
UNION ALL SELECT 'full IPv4 addresses', count(*) FROM users WHERE family(last_ip) = 4 AND host(last_ip) !~ '\.0\.0$'
UNION ALL SELECT 'JSON with phone or email', count(*) FROM users WHERE profile ? 'phone' OR profile #> '{contact}' ? 'email'
UNION ALL SELECT 'notes not redacted', count(*) FROM users WHERE notes IS NOT NULL AND notes <> '[redacted]';
