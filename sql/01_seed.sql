-- Sample data: 2,000 users and 5,000 orders that reference them by email.
CREATE TABLE users (
  id          bigint PRIMARY KEY,
  email       text NOT NULL UNIQUE,
  full_name   text,
  phone       text,
  birth_date  date,
  last_ip     inet,
  profile     jsonb,
  notes       text,
  password_hash text NOT NULL,
  salary      numeric(10,2)
);
CREATE TABLE orders (
  id             bigint PRIMARY KEY,
  customer_email text NOT NULL REFERENCES users(email),
  total_cents    integer NOT NULL
);
INSERT INTO users
SELECT i,
       'person' || i || '@' || (ARRAY['gmail.com','acme.io','web.de'])[1 + i % 3],
       (ARRAY['Maria Garcia','John Smith','Aiko Tanaka','Lena Fischer'])[1 + i % 4] || ' ' || i,
       CASE WHEN i % 5 = 0 THEN NULL ELSE '+49 151 ' || lpad((i * 7919 % 10000000)::text, 7, '0') END,
       date '1960-01-01' + (i * 997 % 15000),
       CASE WHEN i % 7 = 0 THEN ('2001:db8:' || to_hex(i) || '::1')::inet ELSE ('81.' || (i % 250) || '.' || (i * 3 % 250) || '.' || (i * 7 % 250))::inet END,
       jsonb_build_object('phone', '+1 202 555 ' || i, 'contact', jsonb_build_object('email', 'p' || i || '@x.com', 'city', 'Berlin'), 'plan', 'pro'),
       CASE WHEN i % 3 = 0 THEN 'Call me at +49 151 1234567 or mail person' || i || '@gmail.com' END,
       '$2b$12$' || md5(i::text),
       40000 + i * 13
FROM generate_series(1, 2000) i;
INSERT INTO orders SELECT i, 'person' || (1 + i % 2000) || '@' || (ARRAY['gmail.com','acme.io','web.de'])[1 + (1 + i % 2000) % 3], 1000 + i FROM generate_series(1, 5000) i;
