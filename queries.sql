-- Query 1
select
  b.id AS booking_id,
  u.name AS attendee_name,
  e.id AS event_id,
  e.title AS event_title,
  b.tickets_booked,
  b.total_price,
  b.status
from
  bookings b
  inner join users u on b.attendee_id = u.id
  inner join events e on b.event_id = e.id
order by
  booking_id asc;

-- Query 2
select
  e.id AS event_id,
  e.title,
  e.category
from
  events e
where
  not exists (
    select
      1
    from
      bookings b
    where
      b.event_id = e.id
  )
order by
  e.id asc;

-- Query 3
select
  e.id AS event_id,
  e.title,
  e.available_seats,
  e.price
from
  events e
where
  e.category = 'tech'
  and e.available_seats >= 1
  and e.date >= '2027-02-01 09:00:00+06'
order by
  e.date asc,
  e.id asc;

-- Query 4
select
  e.id AS event_id,
  e.title,
  COUNT(b.id) AS confirmed_bookings,
  SUM(b.tickets_booked) AS tickets_sold,
  SUM(b.total_price) AS revenue
from
  events e
  inner join bookings b ON b.event_id = e.id
where
  b.status = 'confirmed'
group by
  e.id,
  e.title
having
  count(b.id) > 2
order by
  revenue desc,
  e.id asc;