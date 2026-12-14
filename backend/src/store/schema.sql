CREATE TABLE IF NOT EXISTS users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name varchar(120) NOT NULL,
  email varchar(254) NOT NULL,
  password_hash text NOT NULL,
  role varchar(20) NOT NULL DEFAULT 'student' CHECK (role IN ('student', 'admin')),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_unique ON users (lower(email));

CREATE TABLE IF NOT EXISTS trips (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  bus_number varchar(20) NOT NULL UNIQUE,
  bus_name varchar(120) NOT NULL,
  fare integer NOT NULL CHECK (fare > 0),
  total_seats integer NOT NULL CHECK (total_seats > 0),
  available_seats integer NOT NULL CHECK (available_seats BETWEEN 0 AND total_seats),
  rating double precision NOT NULL CHECK (rating BETWEEN 0 AND 5),
  is_ac boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS trip_stops (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  trip_id uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  position integer NOT NULL CHECK (position >= 0),
  name varchar(160) NOT NULL,
  time varchar(20) NOT NULL,
  minutes_from_start integer NOT NULL CHECK (minutes_from_start >= 0),
  is_university boolean NOT NULL DEFAULT false,
  UNIQUE (trip_id, position)
);

CREATE INDEX IF NOT EXISTS trip_stops_trip_idx ON trip_stops (trip_id, position);

CREATE TABLE IF NOT EXISTS reservations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  trip_id uuid NOT NULL REFERENCES trips(id) ON DELETE RESTRICT,
  boarding_stop varchar(160) NOT NULL,
  destination_university varchar(160) NOT NULL,
  total_price integer NOT NULL CHECK (total_price > 0),
  status varchar(30) NOT NULL DEFAULT 'pending_payment'
    CHECK (status IN ('pending_payment', 'confirmed', 'cancelled', 'expired', 'completed')),
  payment_status varchar(30) NOT NULL DEFAULT 'unpaid'
    CHECK (payment_status IN ('unpaid', 'paid')),
  confirmation_code varchar(20) NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS reservations_user_created_idx ON reservations (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS reservations_expiry_idx ON reservations (status, expires_at);

CREATE TABLE IF NOT EXISTS payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reservation_id uuid NOT NULL UNIQUE REFERENCES reservations(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  provider varchar(30) NOT NULL,
  tracker varchar(160),
  amount bigint NOT NULL CHECK (amount > 0),
  currency char(3) NOT NULL,
  status varchar(30) NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'succeeded', 'failed')),
  checkout_url text,
  raw_payload jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS payments_tracker_unique ON payments (tracker) WHERE tracker IS NOT NULL;
CREATE INDEX IF NOT EXISTS payments_user_idx ON payments (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS webhook_events (
  event_id varchar(200) PRIMARY KEY,
  provider varchar(30) NOT NULL,
  payload jsonb NOT NULL,
  processed boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS webhook_events_unprocessed_idx ON webhook_events (processed, created_at);

-- Push notifications: one row per (device token, account) pair, because a
-- single device can stay registered for multiple accounts.
CREATE TABLE IF NOT EXISTS device_tokens (
  token text NOT NULL,
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  platform varchar(20) NOT NULL DEFAULT 'android',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (token, user_id)
);

-- Password reset one-time codes (hashed, 10-minute lifetime, 5 attempts).
CREATE TABLE IF NOT EXISTS password_resets (
  email text PRIMARY KEY,
  otp_hash text NOT NULL,
  expires_at timestamptz NOT NULL,
  attempts integer NOT NULL DEFAULT 0,
  sent_at timestamptz NOT NULL DEFAULT now()
);

-- Complaints and suggestions submitted from the app, read by admins.
CREATE TABLE IF NOT EXISTS feedback (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  message text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS feedback_created_idx ON feedback (created_at DESC);

-- The API connects directly as the database owner. Supabase's public Data API
-- must not expose these tables without policies, so deny it by default.
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE trips ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_stops ENABLE ROW LEVEL SECURITY;
ALTER TABLE reservations ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE webhook_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE password_resets ENABLE ROW LEVEL SECURITY;
ALTER TABLE feedback ENABLE ROW LEVEL SECURITY;

-- Seed the five demo routes (mirrors the original mock data).
INSERT INTO trips (bus_number, bus_name, fare, total_seats, available_seats, rating, is_ac)
SELECT * FROM (VALUES
  ('U-01', 'North City Line', 120, 40, 12, 4.8::double precision, true),
  ('U-02', 'West Connector', 90, 32, 8, 4.6::double precision, false),
  ('U-03', 'South Link', 100, 36, 16, 4.7::double precision, true),
  ('U-04', 'Market Express', 80, 28, 5, 4.5::double precision, false),
  ('U-05', 'DAWOOO', 100, 36, 16, 4.7::double precision, true)
) AS seed(bus_number, bus_name, fare, total_seats, available_seats, rating, is_ac)
WHERE NOT EXISTS (SELECT 1 FROM trips);

INSERT INTO trip_stops (trip_id, position, name, time, minutes_from_start, is_university)
SELECT t.id, s.position, s.name, s.time, s.minutes_from_start, s.is_university
FROM (VALUES
  ('U-01', 0, 'Central Terminal', '6:00 AM', 0, false),
  ('U-01', 1, 'Market Stop', '6:15 AM', 15, false),
  ('U-01', 2, 'Waddu Stop', '6:30 AM', 30, false),
  ('U-01', 3, 'City University', '6:55 AM', 55, true),
  ('U-01', 4, 'Technology University', '7:15 AM', 75, true),
  ('U-01', 5, 'Medical University', '7:30 AM', 90, true),
  ('U-02', 0, 'West Gate', '6:05 AM', 0, false),
  ('U-02', 1, 'Waddu Stop', '6:25 AM', 20, false),
  ('U-02', 2, 'Market Stop', '6:40 AM', 35, false),
  ('U-02', 3, 'Arts University', '7:05 AM', 60, true),
  ('U-02', 4, 'City University', '7:20 AM', 75, true),
  ('U-03', 0, 'South Terminal', '6:20 AM', 0, false),
  ('U-03', 1, 'Waddu Stop', '6:45 AM', 25, false),
  ('U-03', 2, 'City University', '7:10 AM', 50, true),
  ('U-03', 3, 'Medical University', '7:25 AM', 65, true),
  ('U-04', 0, 'Waddu Stop', '7:20 AM', 0, false),
  ('U-04', 1, 'Market Stop', '7:35 AM', 15, false),
  ('U-04', 2, 'Technology University', '8:00 AM', 40, true),
  ('U-04', 3, 'City University', '8:15 AM', 55, true),
  ('U-05', 0, 'Central Terminal', '6:20 AM', 0, false),
  ('U-05', 1, 'Waddu Stop', '6:45 AM', 25, false),
  ('U-05', 2, 'West Gate', '7:00 AM', 40, false),
  ('U-05', 3, 'Medical University', '7:10 AM', 50, true)
) AS s(bus_number, position, name, time, minutes_from_start, is_university)
JOIN trips t ON t.bus_number = s.bus_number
WHERE NOT EXISTS (
  SELECT 1 FROM trip_stops ts WHERE ts.trip_id = t.id AND ts.position = s.position
);
