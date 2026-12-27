-- Schéma PostgreSQL complet — DSMI TECHNOLOGIES
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name VARCHAR(120) NOT NULL,
  email VARCHAR(160) UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  role VARCHAR(20) NOT NULL DEFAULT 'employe' CHECK (role IN ('admin', 'employe')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS suppliers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(160) NOT NULL,
  category VARCHAR(120) NOT NULL,
  lead_time_days INTEGER NOT NULL DEFAULT 3 CHECK (lead_time_days >= 1),
  email VARCHAR(160) NOT NULL,
  phone VARCHAR(40) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS clients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code_client VARCHAR(40),
  name VARCHAR(200) NOT NULL,
  city VARCHAR(120) NOT NULL,
  ice VARCHAR(60),
  email VARCHAR(160) NOT NULL,
  phone VARCHAR(40) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sku VARCHAR(60) UNIQUE NOT NULL,
  name VARCHAR(200) NOT NULL,
  category VARCHAR(80) NOT NULL,
  qty INTEGER NOT NULL DEFAULT 0 CHECK (qty >= 0),
  min_qty INTEGER NOT NULL DEFAULT 3 CHECK (min_qty >= 0),
  cost_price NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (cost_price >= 0),
  unit_price NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (unit_price >= 0),
  serial_number VARCHAR(120),
  condition VARCHAR(40) NOT NULL DEFAULT 'Neuf',
  warranty_end DATE,
  location VARCHAR(160) NOT NULL,
  supplier_id UUID REFERENCES suppliers(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS movements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id UUID NOT NULL REFERENCES items(id) ON DELETE CASCADE,
  type VARCHAR(10) NOT NULL CHECK (type IN ('in', 'out', 'adj')),
  qty INTEGER NOT NULL CHECK (qty > 0),
  assigned_to VARCHAR(160),
  reason TEXT NOT NULL,
  operator_name VARCHAR(120) NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS quotes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(60) UNIQUE NOT NULL,
  client_id UUID REFERENCES clients(id) ON DELETE SET NULL,
  client_name VARCHAR(200) NOT NULL,
  valid_until DATE NOT NULL,
  notes TEXT,
  status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'refused')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS quote_lines (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  quote_id UUID NOT NULL REFERENCES quotes(id) ON DELETE CASCADE,
  item_id UUID REFERENCES items(id) ON DELETE SET NULL,
  item_name VARCHAR(200) NOT NULL,
  item_sku VARCHAR(60),
  qty INTEGER NOT NULL CHECK (qty > 0),
  unit_price NUMERIC(12, 2) NOT NULL DEFAULT 0,
  discount NUMERIC(5, 2) NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS delivery_notes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(60) UNIQUE NOT NULL,
  client_id UUID REFERENCES clients(id) ON DELETE SET NULL,
  client_name VARCHAR(200) NOT NULL,
  ref_facture VARCHAR(80),
  bc_num VARCHAR(80),
  notes TEXT,
  expected_date DATE NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'received')),
  payment_status VARCHAR(20) NOT NULL DEFAULT 'unpaid' CHECK (payment_status IN ('unpaid', 'paid')),
  payment_method VARCHAR(30),
  due_date DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS delivery_note_lines (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  delivery_note_id UUID NOT NULL REFERENCES delivery_notes(id) ON DELETE CASCADE,
  item_id UUID REFERENCES items(id) ON DELETE SET NULL,
  item_name VARCHAR(200) NOT NULL,
  item_sku VARCHAR(60),
  qty INTEGER NOT NULL CHECK (qty > 0),
  unit_price NUMERIC(12, 2) NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_items_sku ON items(sku);
CREATE INDEX IF NOT EXISTS idx_movements_item ON movements(item_id);
CREATE INDEX IF NOT EXISTS idx_dn_status ON delivery_notes(status, payment_status);

-- Données de démonstration initiales
INSERT INTO suppliers (name, category, lead_time_days, email, phone) VALUES
  ('TechDistri Maroc', 'Informatique', 2, 'commandes@techdistri.ma', '+212 522 48 12 90'),
  ('Atlas Réseaux', 'Réseau & Télécom', 4, 'pro@atlasreseaux.ma', '+212 522 31 74 10'),
  ('ProOutillage Services', 'Outillage industriel', 3, 'ventes@prooutillage.ma', '+212 523 32 19 45'),
  ('ÉlectroPro Casa', 'Électronique & Énergie', 5, 'b2b@electropro.ma', '+212 522 65 88 21')
ON CONFLICT DO NOTHING;

INSERT INTO clients (code_client, name, city, ice, email, phone) VALUES
  ('G189', 'OCP Maintenance Solutions', 'Mohammedia', '001524890000012', 'achats@ocp-ms.ma', '+212 523 31 45 00'),
  ('G190', 'Maroc Telecom Pro', 'Casablanca', '001487520000088', 'logistique@iam-pro.ma', '+212 522 98 11 20'),
  ('G191', 'Sothema Industrie', 'Bouskoura', '001632100000034', 'parc-it@sothema.ma', '+212 522 43 70 15'),
  ('G192', 'LogiPort Casablanca', 'Casablanca', '001904320000061', 'exploitation@logiport.ma', '+212 522 75 62 40')
ON CONFLICT DO NOTHING;
