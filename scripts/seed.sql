-- Demo data used to prove the database answers over Tailscale.
CREATE TABLE IF NOT EXISTS customers (
  id   SERIAL PRIMARY KEY,
  name TEXT,
  plan TEXT
);

INSERT INTO customers (name, plan) VALUES
  ('Acme Corp', 'Enterprise'),
  ('Globex',    'Pro'),
  ('Initech',   'Starter');

SELECT * FROM customers;
