# EventHive — Event Management & Ticket Booking Database

- **ERD (DrawSQL):** [EventHive DrawSQL ERD](https://drawsql.app/teams/learn-sql-7/diagrams/eventhive-b8a3)
- **Viva Video (Google Drive):** [EventHive Viva Video Folder](https://drive.google.com/drive/folders/1fduxi0FyK9Wf0e2NdjtPGlwdHrAS5KD_?usp=sharing)

## Project Overview
EventHive is a PostgreSQL database project designed for an event management and ticket booking platform.  
It models users (organizers and attendees), events, and bookings, and answers practical reporting questions such as full booking history, events with no booking history, upcoming available tech events, and confirmed ticket sales and revenue.

The project demonstrates relational database design (primary keys, foreign keys, unique constraints, defaults, and check rules) alongside four core SQL query patterns: `INNER JOIN`, `NOT EXISTS`, `WHERE` filtering, and `GROUP BY` / `HAVING` aggregation.

---

## Design Considerations
- The database consists of three tables: `users`, `events`, and `bookings`.
- A user can hold the role of `attendee` (default) or `organizer`. Both roles can book tickets, though an organizer can only book tickets for events organized by someone else.
- Multiple events can share the same `title`, so events are uniquely identified by `id` rather than title.
- Event capacity (`total_seats`) must be positive, and `available_seats` always stays between `0` and `total_seats` (starting equal to `total_seats`).
- Monetary values (`price` and `total_price`) allow `0.00` or greater and are stored with two decimal places (`NUMERIC(10, 2)`).
- A booking stores `total_price` as `tickets_booked * price` **at the time of booking**, so later ticket price changes do not affect historical booking totals.
- Cancelling a booking updates its `status` from `confirmed` to `cancelled`, restores `available_seats`, and preserves the row in booking history.
- Passwords are stored as hashes, never as plain text.
- Every table has an auto-generated primary key `id` and `created_at` / `updated_at` timestamps (`updated_at` refreshed on updates).

---

## Database Tables

### Users Table
Stores all registered accounts (both attendees and organizers).

Attributes:
- `id` (Primary Key, auto-generated)
- `name` (required)
- `email` (Unique, required)
- `password` (required, hashed)
- `role` (`attendee` or `organizer`, default `attendee`, required)
- `created_at`, `updated_at` (required, auto-populated)

---

### Events Table
Stores events created by organizers.

Attributes:
- `id` (Primary Key, auto-generated)
- `title` (required; different events can share a title)
- `description` (required)
- `category` (required)
- `date` (required, date and time with timezone)
- `location` (required)
- `total_seats` (required, greater than `0`)
- `available_seats` (required, between `0` and `total_seats` inclusive)
- `price` (required, `0.00` or more, two decimal places)
- `organizer_id` (Foreign Key referencing `users.id`, required)
- `created_at`, `updated_at` (required, auto-populated)

---

### Bookings Table
Stores ticket reservations made by users for events and acts as the junction table for attendance.

Attributes:
- `id` (Primary Key, auto-generated)
- `event_id` (Foreign Key referencing `events.id`, required)
- `attendee_id` (Foreign Key referencing `users.id`, required)
- `tickets_booked` (required, at least `1`)
- `total_price` (required, `0.00` or more, snapshot at booking time)
- `status` (`confirmed` or `cancelled`, default `confirmed`, required)
- `created_at`, `updated_at` (required, auto-populated)

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| User organizes events | 1:N | N:1 | An organizer can run zero or more events. Each event has one organizer (`events.organizer_id -> users.id`). |
| User makes bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user (`bookings.attendee_id -> users.id`). |
| Event receives bookings | 1:N | N:1 | An event can have zero or more bookings. Each booking is for one event (`bookings.event_id -> events.id`). |
| Users ↔ Events (Attendance) | M:N | M:N | A user can attend many events, and an event can have many attendees. Modeled through the `bookings` table, separate from the organizer relationship. |

---

## ERD
[EventHive DrawSQL ERD](https://drawsql.app/teams/learn-sql-7/diagrams/eventhive-b8a3)

---

## `queries.sql` Explanation

All four PostgreSQL queries are placed in [queries.sql](queries.sql) in order, each labeled with `-- Query 1` through `-- Query 4`.

---

### Query 1: Booking History (`INNER JOIN`)
**Requirement:**  
Return the booking ID, attendee’s name, event ID, event title, ticket quantity, original booking total, and status for every booking (including `cancelled` bookings), ordered by booking ID ascending.

**Explanation:**  
`bookings` is joined to `users` via `attendee_id = users.id` to retrieve the attendee's name, and to `events` via `event_id = events.id` to retrieve the event ID and title. Both use `INNER JOIN` because every booking references a valid attendee and event. No `WHERE` filter is applied so cancelled bookings remain included, and `ORDER BY booking_id ASC` sorts from lowest to highest.

---

### Query 2: Events With No Booking History (`NOT EXISTS`)
**Requirement:**  
Find events that have never received a booking (events with only cancelled bookings still count as booked), ordered by event ID ascending.

**Explanation:**  
For each event, the correlated subquery checks `bookings` for any row with `b.event_id = e.id`. `NOT EXISTS` keeps only events with zero matching rows in `bookings`. Because `status` is not filtered in the subquery, an event with only cancelled bookings is still treated as having booking history and excluded.

---

### Query 3: Available Tech Events (`WHERE`, `AND`, `ORDER BY`)
**Requirement:**  
Find `tech` events with at least one available seat starting on or after `2027-02-01 09:00:00+06` (Dhaka time), sorted by start time ascending, then event ID ascending.

**Explanation:**  
Three conditions are combined with `AND`: `e.category = 'tech'`, `e.available_seats >= 1`, and `e.date >= '2027-02-01 09:00:00+06'`. Using `>=` with the explicit `+06` timezone offset includes events starting exactly at the cutoff regardless of server timezone. Results are ordered by `e.date ASC, e.id ASC`.

---

### Query 4: Ticket Sales and Revenue (`WHERE`, `GROUP BY`, `HAVING`, `COUNT`, `SUM`)
**Requirement:**  
Report events with more than two confirmed bookings, showing event ID, title, confirmed booking count, total tickets sold, and confirmed revenue, keeping events with the same title separate, sorted by highest revenue first and smaller event ID on ties.

**Explanation:**  
`WHERE b.status = 'confirmed'` filters out cancelled bookings before aggregation. Grouping by `e.id, e.title` ensures separate events with the same title remain distinct rows. `HAVING COUNT(b.id) > 2` keeps only events with more than two confirmed bookings. `SUM(b.total_price)` uses the historical booking totals rather than current event prices. Finally, `ORDER BY revenue DESC, e.id ASC` orders by highest revenue and breaks ties by smaller event ID.

---

## Key Features
- Clean three-table PostgreSQL schema with PKs, FKs, unique constraints, defaults, and check rules
- Historical booking price snapshot (`total_price`) preserved across event price updates
- Queries using `INNER JOIN`, `NOT EXISTS`, `WHERE`/`AND`, `GROUP BY`, `HAVING`, `COUNT`, and `SUM`

---

## Viva Video
[EventHive Viva Video Folder (Google Drive)](https://drive.google.com/drive/folders/1fduxi0FyK9Wf0e2NdjtPGlwdHrAS5KD_?usp=sharing)
