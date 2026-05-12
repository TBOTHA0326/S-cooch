-- Add fuel consumption and price settings to user profiles
ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS fuel_consumption      NUMERIC(5,2),  -- L/100km
  ADD COLUMN IF NOT EXISTS fuel_price_per_litre  NUMERIC(6,2);  -- R per litre

COMMENT ON COLUMN profiles.fuel_consumption     IS 'Vehicle fuel consumption in L/100km, used for auto trip cost calculation';
COMMENT ON COLUMN profiles.fuel_price_per_litre IS 'Driver preferred fuel price per litre in ZAR, used as default for trip cost calculation';
