# Postgres masking recipes

Plain SQL to mask personal data in a **staging or test copy** of a PostgreSQL database: emails that stay unique, names, phone numbers, IP addresses, birth dates, JSONB keys, free text, secrets and amounts, with foreign keys still matching. Built-in functions only, so it runs on Amazon RDS, Aurora, Supabase and any Postgres with no extension to install.

[![test](https://github.com/masapasa/postgres-masking-recipes/actions/workflows/test.yml/badge.svg)](https://github.com/masapasa/postgres-masking-recipes/actions/workflows/test.yml) CI seeds 2,000 users and 5,000 orders on Postgres 13–18, runs the recipes and requires every check to be 0.

| File | What it does |
|---|---|
| [`sql/01_seed.sql`](sql/01_seed.sql) | Sample schema and data (users with email, name, phone, birth date, IP, JSONB profile, notes, password hash, salary; orders referencing users by email) |
| [`sql/02_mask.sql`](sql/02_mask.sql) | The recipes, in one transaction with a random salt |
| [`sql/03_check.sql`](sql/03_check.sql) | Counts what the masking missed; every count must be 0 |

```sh
createdb masking_demo
psql -d masking_demo -v ON_ERROR_STOP=1 -f sql/01_seed.sql -f sql/02_mask.sql
psql -d masking_demo -f sql/03_check.sql
```

## The recipes in short

- **Emails:** `'u' || substr(md5(salt || email), 1, 16) || '@example.invalid'` — unique, the same input gives the same fake within a run, and `.invalid` can never receive mail.
- **Names:** a name picked from a short list by a hash of the value: `(ARRAY[...])[1 + ('x' || substr(md5(salt || name), 1, 7))::bit(28)::int % n]`.
- **Phones:** `'+1 555 01' || 8 digits from a hash` — the right shape, never a real number.
- **IP addresses:** `host(network(set_masklen(ip, 16)))::inet` for IPv4 (keep the /16), 48 for IPv6.
- **Birth dates:** `date_trunc('year', birth_date)::date`.
- **JSONB:** `profile - 'phone'` removes a key; `#- '{contact,email}'` removes a nested one.
- **Free text:** replace it (`'[redacted]'`); regexes that hunt for emails inside text miss some.
- **Secrets:** `md5(random()::text || clock_timestamp()::text)` — nothing of the original survives.
- **Amounts:** `round((salary * (0.9 + random() * 0.2))::numeric, 2)` — the `::numeric` is needed, `round(double precision, integer)` doesn't exist.
- **Foreign keys:** the referencing column gets exactly the same expression and salt. The script pauses FK checks with `SET LOCAL session_replication_role = replica` (superuser, or `rds_superuser` on RDS). If your constraint has `ON UPDATE CASCADE`, update only the parent and leave that line out: with checks paused, the cascade doesn't run either.

Every recipe keeps `NULL` as `NULL`. The full explanation of each one, with the caveats, is in the guide: **https://getdatamask.site/guides/postgres-masking-recipes/**. For Supabase's `auth` schema (where `auth.identities.email` is a generated column), see https://getdatamask.site/guides/mask-supabase-staging/.

## For a whole schema

Writing these is the easy part; deciding the method for every column of a real schema, and keeping that right as it changes, is the work. [DataMask](https://getdatamask.site/) does that from `pg_dump --schema-only` (never the data): a method proposed for every column, checked against types, lengths, NOT NULL and keys, and a `mask.sql` plus `check.sql` built from these same expressions.

Masking removes direct identifiers. Whether the remaining columns can still identify someone (a rare combination of city, age and job) depends on your data.

## License

MIT. By Nubri GmbH, the company behind DataMask.
