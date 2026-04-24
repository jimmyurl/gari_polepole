-- ============================================================
-- GARI POLEPOLE - Car Instalment Platform (Tanzania)
-- Supabase Schema
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- DEALERS TABLE
-- ============================================================
CREATE TABLE dealers (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  business_name TEXT NOT NULL,
  owner_name TEXT NOT NULL,
  phone TEXT NOT NULL UNIQUE,
  email TEXT NOT NULL UNIQUE,
  location TEXT NOT NULL,
  region TEXT NOT NULL,
  tin_number TEXT, -- Tanzania Tax Identification Number
  logo_url TEXT,
  is_verified BOOLEAN DEFAULT FALSE,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- CARS TABLE
-- ============================================================
CREATE TABLE cars (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  dealer_id UUID REFERENCES dealers(id) ON DELETE CASCADE,
  make TEXT NOT NULL,           -- Toyota, Nissan, etc.
  model TEXT NOT NULL,          -- Corolla, X-Trail, etc.
  year INTEGER NOT NULL,
  color TEXT NOT NULL,
  mileage INTEGER DEFAULT 0,
  engine_size TEXT,             -- e.g., "1500cc"
  transmission TEXT CHECK (transmission IN ('Manual', 'Automatic')),
  fuel_type TEXT CHECK (fuel_type IN ('Petrol', 'Diesel', 'Hybrid', 'Electric')),
  condition TEXT CHECK (condition IN ('New', 'Foreign Used', 'Local Used')),
  price DECIMAL(15, 2) NOT NULL, -- Price in TZS
  description TEXT,
  is_available BOOLEAN DEFAULT TRUE,
  featured BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- CAR IMAGES TABLE
-- ============================================================
CREATE TABLE car_images (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  car_id UUID REFERENCES cars(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL,
  is_primary BOOLEAN DEFAULT FALSE,
  display_order INTEGER DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- INSTALMENT PLANS TABLE
-- ============================================================
CREATE TABLE instalment_plans (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  dealer_id UUID REFERENCES dealers(id) ON DELETE CASCADE,
  plan_name TEXT NOT NULL,          -- e.g., "Standard Plan"
  upfront_percentage DECIMAL(5,2) DEFAULT 50.00, -- 50%
  duration_months INTEGER NOT NULL CHECK (duration_months IN (6, 12, 24)),
  interest_rate DECIMAL(5,2) DEFAULT 0.00, -- Monthly interest %
  processing_fee DECIMAL(15,2) DEFAULT 0.00, -- Fixed fee in TZS
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- CUSTOMERS TABLE
-- ============================================================
CREATE TABLE customers (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  full_name TEXT NOT NULL,
  phone TEXT NOT NULL,
  email TEXT,
  national_id TEXT,             -- Tanzania National ID
  address TEXT,
  region TEXT,
  employment_status TEXT CHECK (employment_status IN ('Employed', 'Self-Employed', 'Business Owner', 'Other')),
  monthly_income DECIMAL(15,2),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- ORDERS TABLE
-- ============================================================
CREATE TABLE orders (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  order_number TEXT UNIQUE NOT NULL, -- e.g., GP-2024-001234
  customer_id UUID REFERENCES customers(id),
  car_id UUID REFERENCES cars(id),
  dealer_id UUID REFERENCES dealers(id),
  plan_id UUID REFERENCES instalment_plans(id),
  
  -- Financial breakdown
  car_price DECIMAL(15,2) NOT NULL,
  upfront_amount DECIMAL(15,2) NOT NULL,     -- 50% of car price
  remaining_amount DECIMAL(15,2) NOT NULL,   -- 50% to be paid
  interest_amount DECIMAL(15,2) DEFAULT 0,
  processing_fee DECIMAL(15,2) DEFAULT 0,
  total_amount DECIMAL(15,2) NOT NULL,       -- Total including fees
  monthly_instalment DECIMAL(15,2) NOT NULL,
  duration_months INTEGER NOT NULL,
  
  -- Status tracking
  status TEXT DEFAULT 'Pending' CHECK (status IN (
    'Pending', 'Approved', 'Upfront_Paid', 'Active', 'Completed', 'Defaulted', 'Cancelled'
  )),
  
  notes TEXT,
  approved_by UUID REFERENCES auth.users(id),
  approved_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- PAYMENTS TABLE
-- ============================================================
CREATE TABLE payments (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  payment_number INTEGER NOT NULL,   -- 0 = upfront, 1-24 = instalments
  amount_due DECIMAL(15,2) NOT NULL,
  amount_paid DECIMAL(15,2) DEFAULT 0,
  due_date DATE NOT NULL,
  paid_date DATE,
  payment_method TEXT CHECK (payment_method IN ('M-Pesa', 'Tigo Pesa', 'Airtel Money', 'Bank Transfer', 'Cash', 'Halopesa')),
  transaction_reference TEXT,
  status TEXT DEFAULT 'Pending' CHECK (status IN ('Pending', 'Paid', 'Partial', 'Overdue', 'Waived')),
  notes TEXT,
  recorded_by UUID REFERENCES auth.users(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- FUNCTIONS & TRIGGERS
-- ============================================================

-- Auto-generate order number
CREATE OR REPLACE FUNCTION generate_order_number()
RETURNS TRIGGER AS $$
BEGIN
  NEW.order_number := 'GP-' || TO_CHAR(NOW(), 'YYYY') || '-' || LPAD(NEXTVAL('order_seq')::TEXT, 6, '0');
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE SEQUENCE IF NOT EXISTS order_seq START 1000;

CREATE TRIGGER set_order_number
  BEFORE INSERT ON orders
  FOR EACH ROW EXECUTE FUNCTION generate_order_number();

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_dealers_updated_at BEFORE UPDATE ON dealers FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_cars_updated_at BEFORE UPDATE ON cars FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_orders_updated_at BEFORE UPDATE ON orders FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER update_customers_updated_at BEFORE UPDATE ON customers FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Auto-generate instalment payment schedule when order is approved
CREATE OR REPLACE FUNCTION generate_payment_schedule()
RETURNS TRIGGER AS $$
DECLARE
  i INTEGER;
  due DATE;
BEGIN
  -- Only generate when status changes to Approved
  IF NEW.status = 'Approved' AND OLD.status = 'Pending' THEN
    -- Insert upfront payment (payment_number = 0)
    INSERT INTO payments (order_id, payment_number, amount_due, due_date, status)
    VALUES (NEW.id, 0, NEW.upfront_amount, CURRENT_DATE, 'Pending');
    
    -- Insert monthly instalments
    FOR i IN 1..NEW.duration_months LOOP
      due := CURRENT_DATE + (i * INTERVAL '1 month');
      INSERT INTO payments (order_id, payment_number, amount_due, due_date, status)
      VALUES (NEW.id, i, NEW.monthly_instalment, due, 'Pending');
    END LOOP;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER generate_payments_on_approval
  AFTER UPDATE ON orders
  FOR EACH ROW EXECUTE FUNCTION generate_payment_schedule();

-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================
ALTER TABLE dealers ENABLE ROW LEVEL SECURITY;
ALTER TABLE cars ENABLE ROW LEVEL SECURITY;
ALTER TABLE car_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE instalment_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;

-- Dealers can manage their own data
CREATE POLICY "dealers_own_data" ON dealers FOR ALL USING (user_id = auth.uid());
CREATE POLICY "dealers_read_all" ON dealers FOR SELECT USING (is_active = TRUE);

-- Cars - dealers manage their own, public can view available cars
CREATE POLICY "cars_dealer_manage" ON cars FOR ALL USING (
  dealer_id IN (SELECT id FROM dealers WHERE user_id = auth.uid())
);
CREATE POLICY "cars_public_view" ON cars FOR SELECT USING (is_available = TRUE);

-- Car images
CREATE POLICY "car_images_dealer_manage" ON car_images FOR ALL USING (
  car_id IN (SELECT c.id FROM cars c JOIN dealers d ON c.dealer_id = d.id WHERE d.user_id = auth.uid())
);
CREATE POLICY "car_images_public_view" ON car_images FOR SELECT USING (TRUE);

-- Plans
CREATE POLICY "plans_dealer_manage" ON instalment_plans FOR ALL USING (
  dealer_id IN (SELECT id FROM dealers WHERE user_id = auth.uid())
);
CREATE POLICY "plans_public_view" ON instalment_plans FOR SELECT USING (is_active = TRUE);

-- Orders - dealer can see their orders
CREATE POLICY "orders_dealer_view" ON orders FOR ALL USING (
  dealer_id IN (SELECT id FROM dealers WHERE user_id = auth.uid())
);

-- Payments - dealer can manage payments for their orders
CREATE POLICY "payments_dealer_manage" ON payments FOR ALL USING (
  order_id IN (
    SELECT o.id FROM orders o 
    JOIN dealers d ON o.dealer_id = d.id 
    WHERE d.user_id = auth.uid()
  )
);

-- ============================================================
-- SEED DATA - Sample Instalment Plans
-- ============================================================
-- (Run after registering a dealer)

-- ============================================================
-- VIEWS
-- ============================================================

CREATE OR REPLACE VIEW order_summary AS
SELECT 
  o.id,
  o.order_number,
  o.status,
  o.car_price,
  o.upfront_amount,
  o.monthly_instalment,
  o.duration_months,
  o.total_amount,
  o.created_at,
  c.full_name AS customer_name,
  c.phone AS customer_phone,
  cr.make || ' ' || cr.model || ' ' || cr.year AS car_name,
  d.business_name AS dealer_name,
  -- Payment progress
  (SELECT COUNT(*) FROM payments p WHERE p.order_id = o.id AND p.status = 'Paid') AS payments_made,
  (SELECT COALESCE(SUM(amount_paid), 0) FROM payments p WHERE p.order_id = o.id) AS total_paid
FROM orders o
JOIN customers c ON o.customer_id = c.id
JOIN cars cr ON o.car_id = cr.id
JOIN dealers d ON o.dealer_id = d.id;
