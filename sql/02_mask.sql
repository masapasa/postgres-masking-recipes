-- The recipes, exactly as on https://getdatamask.site/guides/postgres-masking-recipes/ . Run on a COPY, never on production.
BEGIN;
SET LOCAL session_replication_role = replica;  -- pause FK checks for this transaction (needs superuser / rds_superuser)
CREATE TEMP TABLE mask_salt ON COMMIT DROP AS
  SELECT md5(random()::text || clock_timestamp()::text) AS s;

UPDATE users SET
  email = 'u' || substr(md5((SELECT s FROM mask_salt) || email), 1, 16) || '@example.invalid',
  full_name = (ARRAY['Alex','Sam','Jordan','Taylor','Morgan','Casey','Riley','Jamie','Avery','Quinn'])
                [1 + ('x' || substr(md5((SELECT s FROM mask_salt) || full_name), 1, 7))::bit(28)::int % 10]
           || ' ' ||
           (ARRAY['Smith','Jones','Brown','Wilson','Evans','Walker','Wright','Green','Hall','Wood'])
                [1 + ('x' || substr(md5((SELECT s FROM mask_salt) || 'L' || full_name), 1, 7))::bit(28)::int % 10],
  phone = '+1 555 01' || lpad((('x' || substr(md5((SELECT s FROM mask_salt) || phone), 1, 7))::bit(28)::int % 100000000)::text, 8, '0'),
  birth_date = date_trunc('year', birth_date)::date,
  last_ip = CASE WHEN family(last_ip) = 4 THEN host(network(set_masklen(last_ip, 16)))::inet
                 ELSE host(network(set_masklen(last_ip, 48)))::inet END,
  profile = (profile - 'phone') #- '{contact,email}',
  notes = CASE WHEN notes IS NULL THEN NULL ELSE '[redacted]' END,
  password_hash = md5(random()::text || clock_timestamp()::text),
  salary = round((salary * (0.9 + random() * 0.2))::numeric, 2);

-- The foreign key gets exactly the same expression as the key it points at.
UPDATE orders SET
  customer_email = 'u' || substr(md5((SELECT s FROM mask_salt) || customer_email), 1, 16) || '@example.invalid';
COMMIT;
