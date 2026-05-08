# S'cooch - New Features & Improvements Plan

## Overview
Major UX improvements to guide users through the app, fix navigation bugs, and build a comprehensive trip planning system for drivers.

---

## 1. Role-Based Onboarding After First Login

### Problem
Users auto-login as "Passenger" and have no guidance on how to use the app. Confusing UX.

### Solution
After first login (before `/setup`), show a dedicated role selection & feature guide screen.

### Flow
1. **Role Selection Screen** (new route: `/onboarding/role`)
   - Large cards for "Driver" vs "Passenger"
   - Small text: "You can change this later in settings"
   - Selection updates profile immediately
   
2. **Feature Guide Screen** (contextual, based on role)
   - **Passenger Guide**: How to find rides, request to join groups, track payments
   - **Driver Guide**: How to create a trip, manage schedule, track costs
   - 3-4 screens with animations, "Next" buttons
   - "Skip" option available

### Implementation
- New files:
  - `screens/onboarding/role_selection_screen.dart`
  - `screens/onboarding/feature_guide_screen.dart`
- Router: add `/onboarding/role` before `/setup` in the redirect flow
- Update `profile_setup_screen.dart` to skip role selection (already chosen)

---

## 2. Fix Navigation Bugs

### Issue A: Profile Button (Top Right Home) Does Nothing
- **Root Cause**: Icon button with no `onPressed`
- **Fix**: Add `onPressed: () => context.go('/profile')`

### Issue B: "View all" Button by Quick Actions
- **Root Cause**: Button with no action
- **Fix**: Add `onPressed: () => context.go('/matches')` (for passengers) or `/groups` (for drivers)

---

## 3. Advanced Trip Planning System for Drivers

### Problem
Current flow is too basic. Drivers need:
- Schedule flexibility (daily, weekly, monthly, custom days)
- Auto cost calculation based on fuel consumption
- Distance calculation (km's between locations)
- Fuel type, tank capacity, consumption rate management

### Solution: Multi-Step Trip Planner

#### New Route: `/driver/trip-planner`
A comprehensive 5-step wizard for drivers to create/manage recurring trips.

#### Step 1: Trip Basics
- Trip name (e.g., "Monday-Friday to Office")
- Pickup location (text input, searchable)
- Destination (text input, searchable)
- **NEW**: Distance lookup via Google Maps API (no map UI, just distance + duration)
  - When user enters both locations, auto-fetch distance via Google Directions API
  - Display: "15 km away, ~25 min drive"

#### Step 2: Schedule
- Recurring pattern selector:
  - Every day
  - Weekdays (Mon-Fri)
  - Specific days (checkbox: Mon, Tue, Wed, etc.)
  - Weekly (pick days)
  - Monthly (pick date)
  - Custom (date range)
- Departure time & return time
- Start date & end date (optional)

#### Step 3: Vehicle & Fuel Settings
- **Vehicle Info** (optional, can skip)
  - Vehicle make/model (auto-fill from profile if exists)
  - Tank capacity (liters, e.g., 60L)
  - Fuel type (Petrol 95, Diesel, E10, etc.)
  
- **Fuel Consumption** (optional, can skip)
  - Estimated consumption (L/100km, e.g., 8.5)
  - OR let user manually input cost per trip
  
- **Auto Cost Calculation Toggle**
  - If ON: system calculates fuel cost = (km × consumption ÷ 100) × fuel_price
  - Fetch current fuel prices from API (or use defaults from constants)
  - Display estimated cost breakdown

#### Step 4: Costs & Pricing
- **Option A: Auto-calculated** (if fuel data provided)
  - Estimated fuel cost (read-only, calculated)
  - Tolls (manual input)
  - Parking/other (manual input)
  - Total = fuel + tolls + other
  - Cost per passenger = total ÷ (max_seats + 1)
  
- **Option B: Manual entry** (if no fuel data)
  - Direct cost input
  - Cost per passenger

#### Step 5: Finalize
- Review all details
- Set max passengers
- Option to recurring approval (auto-accept requests from past passengers)
- **Create Trip** button

### Updated Models
```dart
// trips.dart
class Trip {
  final String id;
  final String driverId;
  final String name;
  final String homeArea;
  final String destination;
  final double distanceKm;
  final String schedule; // 'daily', 'weekdays', 'custom_days', 'weekly', 'monthly'
  final List<String> scheduleDays; // ['Mon', 'Tue'] or []
  final TimeOfDay departureTime;
  final TimeOfDay returnTime;
  final DateTime startDate;
  final DateTime? endDate;
  final String vehicleMake;
  final String vehicleModel;
  final int tankCapacityL;
  final String fuelType;
  final double consumptionLper100km;
  final bool useAutoCalc;
  final double fuelCost;
  final double tollsCost;
  final double otherCost;
  final double totalCost;
  final double costPerPassenger;
  final int maxPassengers;
  final bool recurringApproval;
  final bool isActive;
  final DateTime createdAt;
}
```

### New Services
- `google_maps_service.dart` - distance & duration lookup
- `fuel_pricing_service.dart` - fetch current fuel prices (optional, use defaults for MVP)

### UI Components
- `trip_planner_step_indicator.dart` - progress bar showing which step
- `location_search_field.dart` - searchable location picker with distance display
- `schedule_builder.dart` - flexible schedule selector
- `vehicle_fuel_form.dart` - vehicle & fuel consumption inputs
- `cost_calculator_widget.dart` - live cost breakdown display

---

## 4. Updated Routes & Navigation

### New Routes
```
/onboarding/role              → Role selection
/onboarding/guide/:role       → Feature guide (passenger or driver)
/driver/trip-planner          → Trip planner (5-step wizard)
/driver/trip-planner/:id      → Edit existing trip
/driver/trips                 → List all driver's trips
/driver/trip/:id/analytics    → Trip stats (riders, revenue, etc.)
```

### Updated Redirects
```
Auth + no profile → /onboarding/role
After role selection → /onboarding/guide/:role
After guide completion → /home
```

---

## 5. Implementation Checklist

### Phase 1: Bug Fixes (URGENT)
- [ ] Fix profile button navigation
- [ ] Fix "View all" quick action buttons
- [ ] Test navigation

### Phase 2: Role-Based Onboarding
- [ ] Create `role_selection_screen.dart`
- [ ] Create `feature_guide_screen.dart` (passenger & driver versions)
- [ ] Add routes to router
- [ ] Update `AuthProvider` to track `onboardingComplete`
- [ ] Update profile setup to skip role selection

### Phase 3: Trip Planner (MVP)
- [ ] Create `Trip` model
- [ ] Extend Supabase schema with `trips` table
- [ ] Create trip planner screens (5 steps)
- [ ] Implement manual cost entry only (skip Google Maps & auto-calc for MVP)
- [ ] Create `TripService` with CRUD
- [ ] Add driver trip list & management screens

### Phase 4: Advanced Features
- [ ] Google Maps Directions API integration
- [ ] Fuel consumption & auto-cost calculation
- [ ] Fuel price API (or use constants)
- [ ] Trip analytics dashboard

---

## 6. Database Schema Additions

### trips table
```sql
create table if not exists public.trips (
  id uuid primary key default gen_random_uuid(),
  driver_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  home_area text not null,
  destination text not null,
  distance_km numeric(10,2),
  schedule text not null check (schedule in ('daily', 'weekdays', 'custom_days', 'weekly', 'monthly')),
  schedule_days text[], -- JSON array ['Mon', 'Tue']
  departure_time text not null,
  return_time text not null,
  start_date date not null,
  end_date date,
  vehicle_make text,
  vehicle_model text,
  tank_capacity_l integer,
  fuel_type text,
  consumption_l_per_100km numeric(5,2),
  use_auto_calc boolean default false,
  fuel_cost numeric(10,2) default 0,
  tolls_cost numeric(10,2) default 0,
  other_cost numeric(10,2) default 0,
  total_cost numeric(10,2) generated always as (fuel_cost + tolls_cost + other_cost) stored,
  cost_per_passenger numeric(10,2),
  max_passengers integer not null default 3,
  recurring_approval boolean default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
```

---

## 7. Priority & Timeline

**High Priority (Week 1)**
- [ ] Phase 1: Fix navigation bugs
- [ ] Phase 2: Role onboarding & feature guide
- [ ] Basic trip planner (manual cost entry only)

**Medium Priority (Week 2)**
- [ ] Google Maps integration
- [ ] Auto cost calculation
- [ ] Trip analytics

**Low Priority (Future)**
- [ ] Fuel price API
- [ ] Advanced scheduling UI
- [ ] Mobile-optimized trip planner

---

## 8. Notes

- All new screens should follow S'cooch design system (teal/navy/lime, Inter font, 14px radius corners)
- Trip planner is complex — consider breaking into multiple commits
- Google Maps API key must be stored in secrets (not in code)
- Tests needed for trip scheduling logic (recurring dates calculation)
