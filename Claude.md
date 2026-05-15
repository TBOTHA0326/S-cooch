# S’cooch

## Overview

S’cooch is a mobile lift club (carpooling) application designed to help people in South Africa reduce commuting costs by connecting users who travel similar routes to work, school, or other regular destinations.

The goal of S’cooch is simple:
Make commuting cheaper, easier, and more social by enabling people to “scooch in” together.

Instead of driving alone and wasting fuel, users can find and join shared rides with others heading in the same direction.

The app focuses on **route-based matching without map functionality (for now)**, using structured location inputs and schedule preferences instead of GPS navigation.

---

## Tech Stack

- **Frontend:** Flutter (Android + iOS)
- **Backend:** Supabase
  - Authentication (Supabase Auth)
  - Database (PostgreSQL)
  - Real-time subscriptions (for ride updates & requests)
  - Storage (for receipts, profile images, documents)
  - Edge Functions (optional for cost splitting logic & notifications)

---

## Core Concept

Users create profiles with:
- Home area / pickup location (text-based or predefined zones)
- Destination (e.g. office, city hub, school, etc.)
- Travel times (morning / afternoon / custom schedules)
- Role preference:
  - Driver
  - Passenger
  - Both

The system matches users based on:
- Similar departure areas
- Similar destinations
- Overlapping time windows

No map integration is used at this stage — matching is purely logic + structured data.

---

## Key Features

### 1. User Profiles
- Basic profile setup
- Role selection (driver / passenger)
- Work or daily commute schedule
- Vehicle info (for drivers)

---

### 2. Route Matching (No Maps)
- Users define routes using:
  - Area names / suburbs / landmarks
- System matches users with similar:
  - Start location
  - End location
  - Time of travel

---

### 3. Ride Groups
- Users can form or join recurring lift clubs
- Group chat or message thread per ride group
- Driver manages group members

---

### 4. Ride Requests
- Passengers can request to join a driver’s route
- Driver accepts or declines requests
- Optional recurring approval for daily commutes

---

### 5. Cost Sharing & Invoice Feature (Key Feature)
Drivers can:
- Record trip cost (fuel, tolls, etc.)
- Generate a **digital receipt / invoice**
- Share it with all passengers in the ride group

Passengers can:
- View cost breakdown
- Mark payment as completed
- Track payment history

Possible enhancements:
- Auto-split cost per passenger
- Support equal split or custom split
- Payment status tracking (paid / pending)

---

### 6. Notifications
- Ride request updates
- New match found
- Payment reminders
- Daily commute reminders

(Supabase Realtime + push notifications via Flutter services)

---

### 7. Ratings & Trust System (Future Feature)
- Rate drivers and passengers
- Build trust score for safer ride matching

---

### 8. Ride Streaks & Badges
- Track consecutive days of shared commuting
- Award fun badges like:
  - **"Shotgun Legend"** — 30-day streak as a passenger
  - **"Petrol Hero"** — saved X litres of fuel across all trips
  - **"Social Butterfly"** — rode with 10+ different people
  - **"Early Bird"** — always on time for morning pickups
- Shareable streak cards for WhatsApp / social media

---

### 9. Fuel Saved / CO₂ Counter
- Show users exactly how much fuel and CO₂ emissions they've saved vs. driving solo
- Group stats: "Your lift club saved 120L of fuel this month"
- Cumulative personal carbon footprint reduction tracker
- Motivational milestones ("You've saved enough fuel to drive to Durban and back!")

---

### 10. Lift Club Leaderboard
- Friendly group competition within a lift club
- Stats like: most rides shared, most money saved, best on-time record
- Weekly / monthly resets to keep it fresh
- Optional — groups can opt in or out

---

### 11. "Scooch Mood" Status
- Lightweight daily status passengers can set before a ride:
  - "Silent ride please 🤫"
  - "Let's chat! 💬"
  - "Music is fine 🎵"
  - "Running late, please wait ⏱️"
- Helps set expectations and reduces awkward commutes

---

### 12. Fun Nicknames & Avatars
- Users can pick a fun commuter nickname (e.g. "The Sandton Shuttle", "Northcliff Navigator")
- Themed avatar stickers instead of plain profile photos
- Adds personality without requiring real photos

---

## Future Features (Post-MVP)

- Map integration (Google Maps or Mapbox)
- Live location sharing during rides
- In-app payments (EFT, PayShap, or card integration)
- Corporate lift clubs (companies managing staff commutes)
- Fuel cost estimation per route
- AI-based smarter matching system
- Verified driver badge system
- Referral system — invite friends, unlock exclusive badges
- "Ride Roulette" — spontaneous one-off ride matching for non-regular routes
- Spotify / podcast mood syncing for shared music vibes during the ride

---

## Design Philosophy

S’cooch is designed to be:
- Fast to use (minimal onboarding friction)
- Social but safe
- Lightweight (no heavy map dependency initially)
- Practical for real-world commuting in South Africa

The app prioritizes **real usability over complex features in early stages**.

---

## MVP Goal

The first version of S’cooch should allow users to:
1. Register and define a commute route
2. Get matched with others
3. Join or create a lift group
4. Share and split travel costs via invoice
5. Communicate within the group

---

## Summary

S’cooch is a community-driven lift club platform that reduces commuting costs by connecting people with similar daily travel routes.

It replaces solo driving with shared, structured, and cost-efficient commuting — starting simple, and scaling into a full mobility ecosystem over time.