# 🚗 Gari Polepole
### *Lipa Kidogo Kidogo, Pata Gari Lako*
> Tanzania's Car Instalment Platform — Flutter + Supabase

---

## 📱 App Overview

**Gari Polepole** is a dealer-facing mobile app that allows car dealers in Tanzania to:
- Register their dealership
- List cars with pricing
- Create instalment plans (6, 12, 24 months)
- Process customer orders with **50% upfront + monthly instalments**
- Record and track payments (M-Pesa, Tigo Pesa, Airtel, etc.)
- View financial dashboards

---

## 🏗️ Project Structure

```
gari_polepole/
├── lib/
│   ├── main.dart                    # Entry point + Splash screen
│   ├── utils/
│   │   └── constants.dart           # Theme, colors, formatting, constants
│   ├── models/
│   │   └── models.dart              # Dealer, Car, Order, Payment, Customer
│   ├── services/
│   │   └── supabase_service.dart    # All Supabase DB + Storage calls
│   └── screens/
│       ├── auth/
│       │   ├── login_screen.dart
│       │   └── register_screen.dart  # 2-step dealer onboarding
│       ├── dashboard/
│       │   └── dashboard_screen.dart # Home + stats + nav
│       ├── cars/
│       │   ├── cars_screen.dart      # Car listings
│       │   └── add_car_screen.dart   # Add car form
│       ├── orders/
│       │   ├── orders_screen.dart    # Orders list with tabs
│       │   ├── new_order_screen.dart # 3-step order creation + calculator
│       │   └── order_detail_screen.dart # Order + payment recording
│       └── plans/
│           └── plans_screen.dart     # Instalment plan management
└── supabase/
    └── schema.sql                    # Full DB schema with RLS + triggers
```

---

## ⚙️ Setup Instructions

### 1. Create a Supabase Project

1. Go to [https://supabase.com](https://supabase.com) and create a new project
2. Note your **Project URL** and **Anon Key** from Settings > API

### 2. Run the Database Schema

1. Open **Supabase Dashboard → SQL Editor**
2. Copy the entire contents of `supabase/schema.sql`
3. Paste and run it
4. This creates all tables, functions, triggers, and RLS policies

### 3. Create Storage Buckets

In Supabase Dashboard → Storage, create two **public** buckets:
- `car-images`
- `dealer-logos`

For each bucket, set the policy to allow public reads:
```sql
-- Run in SQL Editor for each bucket
CREATE POLICY "Public read car-images"
ON storage.objects FOR SELECT
USING (bucket_id = 'car-images');

CREATE POLICY "Authenticated upload car-images"
ON storage.objects FOR INSERT
WITH CHECK (bucket_id = 'car-images' AND auth.role() = 'authenticated');
```

### 4. Configure Flutter App

In `lib/utils/constants.dart`, replace the placeholder values:

```dart
static const supabaseUrl = 'https://your-project.supabase.co';
static const supabaseAnonKey = 'your-anon-key-here';
```

### 5. Install Dependencies & Run

```bash
cd gari_polepole
flutter pub get
flutter run
```

---

## 💰 Instalment Logic

| Component | Value |
|-----------|-------|
| Upfront Payment | 50% of car price |
| Remaining | 50% divided over months |
| Duration Options | 6, 12, or 24 months |
| Interest | Configurable per plan (default 0%) |
| Processing Fee | Optional fixed TZS amount |

**Formula:**
```
Monthly Instalment = (Remaining × (1 + interestRate% × months)) / months
```

---

## 📊 Database Tables

| Table | Purpose |
|-------|---------|
| `dealers` | Registered car dealerships |
| `cars` | Car listings with pricing |
| `car_images` | Multiple images per car |
| `instalment_plans` | Dealer's payment plan configs |
| `customers` | Buyer information |
| `orders` | Purchase agreements with financial breakdown |
| `payments` | Individual payment records (upfront + monthly) |

---

## 🔄 Order Lifecycle

```
Pending → Approved → Upfront_Paid → Active → Completed
                                           ↘ Defaulted
```

When an order is **Approved**, the database trigger automatically generates:
- 1 upfront payment record (payment #0)
- N monthly instalment records (payments #1 to #N)

---

## 📱 Payment Methods Supported

- M-Pesa
- Tigo Pesa
- Airtel Money
- Halopesa
- Bank Transfer
- Cash

---

## 🇹🇿 Tanzania-Specific Features

- All 30 Tanzania regions in dropdowns
- TZS currency formatting with comma separators
- Swahili UI labels throughout
- TIN (Tax Identification Number) field for dealers
- National ID field for customers
- Mobile money as primary payment method

---

## 🚀 Next Features to Build

- [ ] Push notifications for overdue payments
- [ ] PDF receipt generation
- [ ] Customer-facing mobile app
- [ ] WhatsApp payment reminders integration
- [ ] Car image upload from camera
- [ ] Analytics charts (fl_chart integration)
- [ ] Multi-dealer admin dashboard
- [ ] Export reports to Excel/PDF
- [ ] Guarantor/co-signer support
- [ ] Loan calculator widget for dealers to share

---

## 🛠️ Tech Stack

| Layer | Technology |
|-------|-----------|
| Frontend | Flutter 3.x (Dart) |
| Backend | Supabase (PostgreSQL) |
| Auth | Supabase Auth |
| Storage | Supabase Storage |
| State | setState + async/await |
| Fonts | Google Fonts (Plus Jakarta Sans + Playfair Display) |
| Currency | TZS (Tanzanian Shilling) |
# gari_polepole
