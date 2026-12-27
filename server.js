require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { Pool } = require('pg');

const app = express();
const PORT = process.env.PORT || 3000;
const JWT_SECRET = process.env.JWT_SECRET || 'dsmi_local_secret_2026';


const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
function asUuid(val) {
  return (typeof val === 'string' && UUID_RE.test(val)) ? val : null;
}

const pool = new Pool({
  connectionString: process.env.DATABASE_URL
});

// Génère le numéro BL côté serveur. Le compteur est incrémenté dans la transaction
// qui crée le BL : deux créations simultanées ne peuvent donc pas obtenir le même code.
async function generateDeliveryNoteCode(db) {
  const yearResult = await db.query(
    'SELECT EXTRACT(YEAR FROM CURRENT_DATE)::int AS year'
  );
  const year = yearResult.rows[0].year;

  // Initialise le compteur à partir des BL déjà présents, sans modifier leurs codes.
  await db.query(
    `INSERT INTO document_counters (document_type, document_year, last_number)
     SELECT 'BL', $1::integer,
       COALESCE(MAX(substring(code FROM ('^BL-' || $1::integer::text || '-([0-9]+)$'))::bigint), 0)
     FROM delivery_notes
     WHERE code ~ ('^BL-' || $1::integer::text || '-[0-9]+$')
     ON CONFLICT (document_type, document_year) DO NOTHING`,
    [year]
  );

  const counterResult = await db.query(
    `UPDATE document_counters
     SET last_number = last_number + 1
     WHERE document_type = 'BL' AND document_year = $1
     RETURNING last_number`,
    [year]
  );

  if (!counterResult.rows.length) {
    throw new Error('Impossible de générer le numéro du bon de livraison.');
  }

  return `BL-${year}-${String(counterResult.rows[0].last_number).padStart(3, '0')}`;
}

app.use(cors());
app.use(express.json({ limit: '5mb' }));
app.use(express.static(path.join(__dirname, 'public')));

async function seedDefaultData() {
  try {
    await pool.query('ALTER TABLE items ADD COLUMN IF NOT EXISTS description TEXT');
    // Migration sûre pour les bases déjà existantes : conserve les bons et leurs numéros.
    await pool.query(`
      CREATE TABLE IF NOT EXISTS document_counters (
        document_type VARCHAR(20) NOT NULL,
        document_year INTEGER NOT NULL,
        last_number BIGINT NOT NULL DEFAULT 0 CHECK (last_number >= 0),
        PRIMARY KEY (document_type, document_year)
      )
    `);
    const { rows: uRows } = await pool.query('SELECT COUNT(*)::int AS cnt FROM users');
    if (uRows[0].cnt === 0) {
      const adminHash = await bcrypt.hash('admin123', 10);
      const empHash = await bcrypt.hash('emp123', 10);
      await pool.query(
        `INSERT INTO users (full_name, email, password_hash, role) VALUES
         ('Anas D.', 'admin@dsmi.ma', $1, 'admin'),
         ('Karim B.', 'employe@dsmi.ma', $2, 'employe')`,
        [adminHash, empHash]
      );
    }

    const { rows: iRows } = await pool.query('SELECT COUNT(*)::int AS cnt FROM items');
    if (iRows[0].cnt === 0) {
      const { rows: sups } = await pool.query('SELECT id, name FROM suppliers');
      const supId = (name) => (sups.find(s => s.name === name) || {}).id || null;
      const demoItems = [
        ['MAT-IT-001', 'PC Portable Dell Latitude 5540', 'Informatique', 14, 5, 8900, 11500, 'SN-DL5540-2026', 'Neuf', '2028-11-01', 'Entrepôt A - Rayon 1', supId('TechDistri Maroc')],
        ['MAT-IT-002', 'Écran Dell 27" 4K USB-C', 'Informatique', 4, 6, 3100, 4200, 'SN-U2723-881', 'Neuf', '2028-06-15', 'Entrepôt A - Rayon 2', supId('TechDistri Maroc')],
        ['MAT-NET-003', 'Switch Cisco Catalyst 24P PoE', 'Réseau', 3, 2, 6700, 8900, 'FOC2419X01', 'Bon état', '2027-09-20', 'Baie Réseau B1', supId('Atlas Réseaux')],
        ['MAT-NET-004', 'Borne Wi-Fi 6 Ubiquiti UniFi', 'Réseau', 0, 4, 1350, 1850, 'UBNT-U6-440', 'Neuf', '2028-03-10', 'Baie Réseau B2', supId('Atlas Réseaux')],
        ['MAT-OUT-005', 'Perceuse-visseuse Makita 18V', 'Outillage', 9, 3, 1550, 2100, 'MK-18V-309', 'Bon état', '2027-05-01', 'Atelier C - Armoire 1', supId('ProOutillage Services')],
        ['MAT-OUT-006', 'Multimètre numérique Fluke 117', 'Outillage', 2, 3, 1950, 2650, 'FLK-117-92', 'À réviser', '2026-12-30', 'Atelier C - Armoire 2', supId('ProOutillage Services')],
        ['MAT-ELC-007', 'Onduleur APC Back-UPS 1400VA', 'Électronique', 7, 3, 1750, 2400, 'APC-1400-77', 'Neuf', '2028-01-18', 'Entrepôt A - Rayon 4', supId('ÉlectroPro Casa')],
        ['MAT-NET-008', 'Bobine Câble Cat6A S/FTP 305m', 'Réseau', 11, 4, 950, 1350, 'LOT-C6A-11', 'Neuf', null, 'Entrepôt B - Sol', supId('Atlas Réseaux')],
        ['MAT-BUR-009', 'Imprimante Laser HP LaserJet Pro', 'Bureautique', 5, 2, 2850, 3800, 'HP-LJ400-51', 'Bon état', '2027-08-12', 'Entrepôt A - Rayon 3', supId('TechDistri Maroc')],
        ['MAT-IT-010', 'SSD NVMe Samsung 1 To', 'Informatique', 22, 8, 680, 950, 'SAM-990P-22', 'Neuf', '2029-10-01', 'Coffre IT', supId('TechDistri Maroc')]
      ];
      for (const it of demoItems) {
        await pool.query(
          `INSERT INTO items (sku, name, category, qty, min_qty, cost_price, unit_price, serial_number, condition, warranty_end, location, supplier_id)
           VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12) ON CONFLICT (sku) DO NOTHING`,
          it
        );
      }
    }
  } catch (err) {
    console.error('Seed warning:', err.message);
  }
}

function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return res.status(401).json({ error: 'Authentification requise.' });
  try {
    req.user = jwt.verify(token, JWT_SECRET);
    next();
  } catch {
    res.status(401).json({ error: 'Session expirée ou invalide.' });
  }
}

function requireAdmin(req, res, next) {
  if (!req.user || req.user.role !== 'admin') {
    return res.status(403).json({ error: 'Accès réservé aux administrateurs.' });
  }
  next();
}

app.get('/api/health', async (_req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok', app: 'DSMI TECHNOLOGIES' });
  } catch (err) {
    res.status(500).json({ status: 'error', message: err.message });
  }
});

app.post('/api/auth/login', async (req, res) => {
  const { email, password } = req.body;
  try {
    const { rows } = await pool.query('SELECT * FROM users WHERE LOWER(email) = LOWER($1)', [email]);
    const user = rows[0];
    if (!user || !(await bcrypt.compare(password, user.password_hash))) {
      return res.status(401).json({ error: 'Email ou mot de passe incorrect.' });
    }
    const token = jwt.sign(
      { id: user.id, name: user.full_name, email: user.email, role: user.role },
      JWT_SECRET,
      { expiresIn: '12h' }
    );
    res.json({ token, user: { id: user.id, name: user.full_name, email: user.email, role: user.role } });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.get('/api/users', requireAuth, requireAdmin, async (_req, res) => {
  const { rows } = await pool.query('SELECT id, full_name AS name, email, role FROM users ORDER BY created_at ASC');
  res.json(rows);
});

app.post('/api/users', requireAuth, requireAdmin, async (req, res) => {
  const { name, email, password, role = 'employe' } = req.body;
  try {
    const hash = await bcrypt.hash(password, 10);
    const { rows } = await pool.query(
      `INSERT INTO users (full_name, email, password_hash, role) VALUES ($1, $2, $3, $4)
       RETURNING id, full_name AS name, email, role`,
      [name, email, hash, role]
    );
    res.status(201).json(rows[0]);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.delete('/api/users/:id', requireAuth, requireAdmin, async (req, res) => {
  await pool.query('DELETE FROM users WHERE id = $1', [req.params.id]);
  res.status(204).send();
});

app.get('/api/state', requireAuth, async (req, res) => {
  const isAdmin = req.user.role === 'admin';
  try {
    const [itemsRes, movRes, cliRes, supRes, qtRes, qtLinesRes, blRes, blLinesRes, usersRes] = await Promise.all([
      pool.query(`SELECT id, sku, name, category, qty, min_qty AS "minQty",
        ${isAdmin ? 'cost_price::float AS "costPrice",' : ''}
        unit_price::float AS price, COALESCE(description, '') AS description, serial_number AS "serialNumber", condition,
        TO_CHAR(warranty_end, 'YYYY-MM-DD') AS "warrantyEnd", location, supplier_id AS "supplierId"
        FROM items ORDER BY created_at DESC`),
      pool.query('SELECT id, created_at AS date, type, item_id AS "itemId", qty, assigned_to AS "assignedTo", reason, operator_name AS operator FROM movements ORDER BY created_at DESC LIMIT 300'),
      pool.query('SELECT id, code_client AS "codeClient", name, city, ice, email, phone FROM clients ORDER BY name ASC'),
      pool.query('SELECT id, name, category, lead_time_days AS "leadTime", email, phone FROM suppliers ORDER BY name ASC'),
      pool.query('SELECT id, code, client_id AS "clientId", client_name AS "clientName", TO_CHAR(valid_until, \'YYYY-MM-DD\') AS "validUntil", notes, status, created_at AS "createdAt" FROM quotes ORDER BY created_at DESC'),
      pool.query('SELECT quote_id AS "quoteId", item_id AS "itemId", item_name AS "itemName", item_sku AS "itemSku", qty, unit_price::float AS "unitPrice", discount::float AS discount FROM quote_lines'),
      pool.query('SELECT id, code, client_id AS "clientId", client_name AS "clientName", ref_facture AS "refFacture", bc_num AS "bcNum", notes, TO_CHAR(expected_date, \'YYYY-MM-DD\') AS "expectedDate", status, payment_status AS "paymentStatus", payment_method AS "paymentMethod", TO_CHAR(due_date, \'YYYY-MM-DD\') AS "dueDate", created_at AS "createdAt" FROM delivery_notes ORDER BY created_at DESC'),
      pool.query('SELECT delivery_note_id AS "orderId", item_id AS "itemId", item_name AS "itemName", item_sku AS "itemSku", qty, unit_price::float AS "unitPrice" FROM delivery_note_lines'),
      isAdmin ? pool.query('SELECT id, full_name AS name, email, role FROM users ORDER BY created_at ASC') : Promise.resolve({ rows: [] })
    ]);

    const quotes = qtRes.rows.map(q => ({ ...q, lines: qtLinesRes.rows.filter(l => l.quoteId === q.id) }));
    const orders = blRes.rows.map(o => ({ ...o, lines: blLinesRes.rows.filter(l => l.orderId === o.id) }));

    res.json({
      items: itemsRes.rows,
      movements: movRes.rows,
      clients: cliRes.rows,
      suppliers: supRes.rows,
      quotes,
      orders,
      users: usersRes.rows
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.post('/api/items', requireAuth, requireAdmin, async (req, res) => {
  const { sku, name, description = '', category, qty = 0, minQty = 3, costPrice = 0, price = 0, serialNumber = '', condition = 'Neuf', warrantyEnd = null, location, supplierId = null } = req.body;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const { rows } = await client.query(
      `INSERT INTO items (sku, name, description, category, qty, min_qty, cost_price, unit_price, serial_number, condition, warranty_end, location, supplier_id)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13) RETURNING id`,
      [sku, name, description, category, qty, minQty, costPrice, price, serialNumber, condition, warrantyEnd || null, location, supplierId || null]
    );
    if (qty > 0) {
      await client.query(
        `INSERT INTO movements (item_id, type, qty, assigned_to, reason, operator_name)
         VALUES ($1, 'in', $2, $3, 'Stock initial à la création', $4)`,
        [rows[0].id, qty, location, req.user.name]
      );
    }
    await client.query('COMMIT');
    res.status(201).json(rows[0]);
  } catch (err) {
    await client.query('ROLLBACK');
    res.status(400).json({ error: err.message });
  } finally {
    client.release();
  }
});

app.put('/api/items/:id', requireAuth, requireAdmin, async (req, res) => {
  const { sku, name, description = '', category, qty, minQty, costPrice = 0, price, serialNumber = '', condition = 'Neuf', warrantyEnd = null, location, supplierId = null } = req.body;
  try {
    const { rows } = await pool.query(
      `UPDATE items SET sku=$1, name=$2, description=$3, category=$4, qty=$5, min_qty=$6, cost_price=$7, unit_price=$8, serial_number=$9, condition=$10, warranty_end=$11, location=$12, supplier_id=$13, updated_at=NOW()
       WHERE id=$14 RETURNING id`,
      [sku, name, description, category, qty, minQty, costPrice, price, serialNumber, condition, warrantyEnd || null, location, supplierId || null, req.params.id]
    );
    if (!rows.length) return res.status(404).json({ error: 'Article introuvable.' });
    res.json(rows[0]);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.delete('/api/items/:id', requireAuth, requireAdmin, async (req, res) => {
  await pool.query('DELETE FROM items WHERE id = $1', [req.params.id]);
  res.status(204).send();
});

app.post('/api/movements', requireAuth, async (req, res) => {
  const { itemId, type, qty, assignedTo = '', reason } = req.body;
  const parsedQty = parseInt(qty, 10);
  if (!['in', 'out', 'adj'].includes(type) || !Number.isInteger(parsedQty) || parsedQty <= 0) {
    return res.status(400).json({ error: 'Paramètres invalides.' });
  }
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const itemRes = await client.query('SELECT qty FROM items WHERE id = $1 FOR UPDATE', [itemId]);
    if (!itemRes.rows.length) {
      await client.query('ROLLBACK');
      return res.status(404).json({ error: 'Article introuvable.' });
    }
    let newQty = itemRes.rows[0].qty;
    if (type === 'in') newQty += parsedQty;
    else if (type === 'out') {
      if (parsedQty > newQty) {
        await client.query('ROLLBACK');
        return res.status(409).json({ error: `Stock insuffisant (${newQty} disponible).` });
      }
      newQty -= parsedQty;
    } else newQty = parsedQty;

    await client.query('UPDATE items SET qty = $1, updated_at = NOW() WHERE id = $2', [newQty, itemId]);
    const movRes = await client.query(
      `INSERT INTO movements (item_id, type, qty, assigned_to, reason, operator_name)
       VALUES ($1,$2,$3,$4,$5,$6) RETURNING *`,
      [itemId, type, parsedQty, assignedTo, reason, req.user.name]
    );
    await client.query('COMMIT');
    res.status(201).json({ movement: movRes.rows[0], newQty });
  } catch (err) {
    await client.query('ROLLBACK');
    res.status(500).json({ error: err.message });
  } finally {
    client.release();
  }
});

app.post('/api/clients', requireAuth, async (req, res) => {
  const { codeClient = '', name, city, ice = '', email, phone } = req.body;
  try {
    const { rows } = await pool.query(
      `INSERT INTO clients (code_client, name, city, ice, email, phone) VALUES ($1,$2,$3,$4,$5,$6) RETURNING id`,
      [codeClient, name, city, ice, email, phone]
    );
    res.status(201).json(rows[0]);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.put('/api/clients/:id', requireAuth, async (req, res) => {
  const { codeClient = '', name, city, ice = '', email, phone } = req.body;
  try {
    await pool.query(
      `UPDATE clients SET code_client=$1, name=$2, city=$3, ice=$4, email=$5, phone=$6 WHERE id=$7`,
      [codeClient, name, city, ice, email, phone, req.params.id]
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.post('/api/suppliers', requireAuth, requireAdmin, async (req, res) => {
  const { name, category, leadTime = 3, email, phone } = req.body;
  try {
    const { rows } = await pool.query(
      `INSERT INTO suppliers (name, category, lead_time_days, email, phone) VALUES ($1,$2,$3,$4,$5) RETURNING id`,
      [name, category, leadTime, email, phone]
    );
    res.status(201).json(rows[0]);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

app.post('/api/quotes', requireAuth, async (req, res) => {
  const { code, clientId = null, clientName, validUntil, notes = '', lines = [] } = req.body;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const qRes = await client.query(
      `INSERT INTO quotes (code, client_id, client_name, valid_until, notes) VALUES ($1,$2,$3,$4,$5) RETURNING id`,
      [code, asUuid(clientId), clientName, validUntil || null, notes]
    );
    const quoteId = qRes.rows[0].id;
    for (const l of lines) {
      await client.query(
        `INSERT INTO quote_lines (quote_id, item_id, item_name, item_sku, qty, unit_price, discount)
         VALUES ($1,$2,$3,$4,$5,$6,$7)`,
        [quoteId, asUuid(l.itemId), l.itemName, l.itemSku || '', l.qty, l.unitPrice || 0, l.discount || 0]
      );
    }
    await client.query('COMMIT');
    res.status(201).json({ id: quoteId });
  } catch (err) {
    await client.query('ROLLBACK');
    res.status(400).json({ error: err.message });
  } finally {
    client.release();
  }
});


app.put('/api/quotes/:id', requireAuth, async (req, res) => {
  const { code, clientId = null, clientName, validUntil, notes = '', lines = [] } = req.body;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(
      `UPDATE quotes SET code=$1, client_id=$2, client_name=$3, valid_until=$4, notes=$5 WHERE id=$6`,
      [code, asUuid(clientId), clientName, validUntil || null, notes, req.params.id]
    );
    await client.query('DELETE FROM quote_lines WHERE quote_id = $1', [req.params.id]);
    for (const l of lines) {
      await client.query(
        `INSERT INTO quote_lines (quote_id, item_id, item_name, item_sku, qty, unit_price, discount)
         VALUES ($1,$2,$3,$4,$5,$6,$7)`,
        [req.params.id, l.itemId || null, l.itemName, l.itemSku || '', l.qty, l.unitPrice || 0, l.discount || 0]
      );
    }
    await client.query('COMMIT');
    res.json({ ok: true });
  } catch (err) {
    await client.query('ROLLBACK');
    res.status(400).json({ error: err.message });
  } finally {
    client.release();
  }
});

app.post('/api/quotes/:id/convert', requireAuth, async (req, res) => {
  const { code, expectedDate } = req.body;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const qRes = await client.query('SELECT * FROM quotes WHERE id = $1', [req.params.id]);
    const qt = qRes.rows[0];
    if (!qt) { await client.query('ROLLBACK'); return res.status(404).json({ error: 'Devis introuvable.' }); }
    await client.query("UPDATE quotes SET status = 'accepted' WHERE id = $1", [qt.id]);
    const { rows: qLines } = await client.query('SELECT * FROM quote_lines WHERE quote_id = $1', [qt.id]);
    const code = await generateDeliveryNoteCode(client);
    const dnRes = await client.query(
      `INSERT INTO delivery_notes (code, client_id, client_name, notes, expected_date, due_date)
       VALUES ($1,$2,$3,$4,$5, CURRENT_DATE + INTERVAL '30 days') RETURNING id`,
      [code, qt.client_id, qt.client_name, `Issu du devis ${qt.code}`, expectedDate]
    );
    const dnId = dnRes.rows[0].id;
    for (const l of qLines) {
      const netUnit = Number(l.unit_price) * (1 - Number(l.discount || 0) / 100);
      await client.query(
        `INSERT INTO delivery_note_lines (delivery_note_id, item_id, item_name, item_sku, qty, unit_price)
         VALUES ($1,$2,$3,$4,$5,$6)`,
        [dnId, l.item_id, l.item_name, l.item_sku, l.qty, Math.round(netUnit * 100) / 100]
      );
    }
    await client.query('COMMIT');
    res.status(201).json({ id: dnId, code });
  } catch (err) {
    await client.query('ROLLBACK');
    const status = err.code === '23505' ? 409 : 400;
    res.status(status).json({ error: err.code === '23505' ? 'Un numéro de document existe déjà. Réessayez.' : err.message });
  } finally {
    client.release();
  }
});


app.delete('/api/quotes/:id', requireAuth, requireAdmin, async (req, res) => {
  await pool.query('DELETE FROM quotes WHERE id = $1', [req.params.id]);
  res.status(204).send();
});

app.delete('/api/orders/:id', requireAuth, requireAdmin, async (req, res) => {
  await pool.query('DELETE FROM delivery_notes WHERE id = $1', [req.params.id]);
  res.status(204).send();
});

app.post('/api/orders', requireAuth, async (req, res) => {
  const { clientId = null, clientName, refFacture = '', bcNum = '', notes = '', expectedDate, paymentStatus = 'unpaid', paymentMethod = '', dueDate = null, lines = [] } = req.body;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const code = await generateDeliveryNoteCode(client);
    const dnRes = await client.query(
      `INSERT INTO delivery_notes (code, client_id, client_name, ref_facture, bc_num, notes, expected_date, payment_status, payment_method, due_date)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) RETURNING id`,
      [code, asUuid(clientId), clientName, refFacture, bcNum, notes, expectedDate || null, paymentStatus, paymentMethod || null, dueDate || null]
    );
    const dnId = dnRes.rows[0].id;
    for (const l of lines) {
      await client.query(
        `INSERT INTO delivery_note_lines (delivery_note_id, item_id, item_name, item_sku, qty, unit_price)
         VALUES ($1,$2,$3,$4,$5,$6)`,
        [dnId, asUuid(l.itemId), l.itemName, l.itemSku || '', l.qty, l.unitPrice || 0]
      );
    }
    await client.query('COMMIT');
    res.status(201).json({ id: dnId, code });
  } catch (err) {
    await client.query('ROLLBACK');
    const status = err.code === '23505' ? 409 : 400;
    res.status(status).json({ error: err.code === '23505' ? 'Un numéro de document existe déjà. Réessayez.' : err.message });
  } finally {
    client.release();
  }
});

app.post('/api/orders/:id/deliver', requireAuth, async (req, res) => {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const ordRes = await client.query('SELECT * FROM delivery_notes WHERE id = $1 FOR UPDATE', [req.params.id]);
    const ord = ordRes.rows[0];
    if (!ord || ord.status !== 'pending') {
      await client.query('ROLLBACK');
      return res.status(400).json({ error: 'BL introuvable ou déjà livré.' });
    }
    const { rows: lines } = await client.query('SELECT * FROM delivery_note_lines WHERE delivery_note_id = $1', [ord.id]);
    for (const l of lines) {
      if (!l.item_id) continue;
      const itRes = await client.query('SELECT name, qty FROM items WHERE id = $1 FOR UPDATE', [l.item_id]);
      if (itRes.rows[0] && itRes.rows[0].qty < l.qty) {
        await client.query('ROLLBACK');
        return res.status(409).json({ error: `Stock insuffisant pour ${itRes.rows[0].name}` });
      }
      await client.query('UPDATE items SET qty = qty - $1, updated_at = NOW() WHERE id = $2', [l.qty, l.item_id]);
      await client.query(
        `INSERT INTO movements (item_id, type, qty, assigned_to, reason, operator_name)
         VALUES ($1, 'out', $2, $3, $4, $5)`,
        [l.item_id, l.qty, ord.client_name, `Livraison ${ord.code}`, req.user.name]
      );
    }
    await client.query("UPDATE delivery_notes SET status = 'received' WHERE id = $1", [ord.id]);
    await client.query('COMMIT');
    res.json({ status: 'received' });
  } catch (err) {
    await client.query('ROLLBACK');
    res.status(500).json({ error: err.message });
  } finally {
    client.release();
  }
});

app.patch('/api/orders/:id/payment', requireAuth, async (req, res) => {
  const { paymentStatus, paymentMethod, dueDate } = req.body;
  try {
    await pool.query(
      'UPDATE delivery_notes SET payment_status = $1, payment_method = $2, due_date = $3 WHERE id = $4',
      [paymentStatus, paymentMethod || null, dueDate || null, req.params.id]
    );
    res.json({ ok: true });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

seedDefaultData().finally(() => {
  app.listen(PORT, () => {
    console.log(`DSMI TECHNOLOGIES — Application démarrée sur http://localhost:${PORT}`);
  });
});
