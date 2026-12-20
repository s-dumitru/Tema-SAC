INSERT INTO products (name, price) VALUES
  ('Apple iPhone 16 128GB',            4299.00),
  ('Apple iPhone 16 Pro 256GB',        6499.00),
  ('Apple iPhone 16 Pro Max 256GB',    7299.00),
  ('Apple iPhone 15 128GB',            3599.00),
  ('Samsung Galaxy S25 256GB',         4499.00),
  ('Samsung Galaxy S25 Ultra 512GB',   7199.00),
  ('Samsung Galaxy A56 5G 256GB',      1999.00),
  ('Samsung Galaxy A36 5G 128GB',      1499.00),
  ('Samsung Galaxy Z Flip6 256GB',     5299.00),
  ('Google Pixel 9 128GB',             3899.00),
  ('Google Pixel 9 Pro 256GB',         5199.00),
  ('Google Pixel 9a 128GB',            2499.00),
  ('Xiaomi 15 256GB',                  4299.00),
  ('Xiaomi Redmi Note 14 Pro 256GB',   1599.00),
  ('Motorola Edge 50 Pro 512GB',       2299.00),
  ('Motorola Moto G85 256GB',          1099.00),
  ('OnePlus 13 256GB',                 4599.00),
  ('OnePlus Nord 4 256GB',             1899.00),
  ('Nothing Phone (3a) 256GB',         1799.00),
  ('Honor 200 Pro 512GB',              2999.00);

INSERT INTO users (username, password_hash, role) VALUES
  ('admin', crypt('Adm1n!gen',       gen_salt('bf', 10)), 'admin'),
  ('ana',   crypt('Ana#Rr@-77',      gen_salt('bf', 10)), 'user'),
  ('mihai', crypt('Mihai_nUNu%_42',  gen_salt('bf', 10)), 'user'),
  ('ioana', crypt('vara2024',        gen_salt('bf', 10)), 'user'),
  ('test',  crypt('test123',         gen_salt('bf', 10)), 'user');
