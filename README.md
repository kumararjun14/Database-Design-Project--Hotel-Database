# Hotel Reservation System
CMPSC 430- Database Design | Penn State Harrisburg

A hotel reservation website based on Sleep Inn & Suites Harrisburg- Hershey North. This project connects a Flask website to a relational database so room availability, reservations, customer records, and administrative operations work together. 

The original website displayed fixed room counts. The integrated application checks stored reservations for the requested dates, assigns a physical room, and updates availability when a reservation is created, edited, or cancelled. 

Hotel Website: https://hotel-website-production-68e26de7.up.railway.app/

| Member | Main project responsibilities |
| --- | --- |
| Arjun Kumar | Python/database integration, deployment|
| Vu My H Tran | Entity–relationship diagrams and relational schema |
| Faheem Iman Mohammad | SQL queries and query presentation |

**Features**

Guests and registered users
- Browse room types, amenities, images, and hotel information.
- View availability for selected check-in and check-out dates.
- Reserve a room with or without an account.
- Receive a unique confirmation number and private booking access key.
- Look up a guest reservation using the reservation name, confirmation number, and access key.
- Link a guest reservation to an account with the matching email after proving access to the booking.
- View linked reservations in My stays.
- Edit or cancel an authorized reservation.

Administrators
- Search reservations by guest name, confirmation number, check-in date, or check-out date.
- Modify and cancel reservations.
- Create a personal booking or choose to book for a guest.
- Update individual rooms to Available, Dirty, or Out of Service.
- Review contact messages.

## Technologies and Database Support

- **Application:** Python, Flask, and Jinja templates
- **Interface:** HTML, CSS, and JavaScript
- **Database:** Oracle support through `python-oracledb`; SQLite for the local and Railway classroom demonstration
- **Hosting:** Railway with Gunicorn

The SQL schema is written for Oracle. The database setup code adapts supported schema statements for the SQLite demonstration.

## Database Design

The database organizes users, rooms, room types, bookings, and receipts into related tables. Primary keys identify records, while foreign keys maintain relationships between them.

The ER diagram and relational schema document these relationships. Database constraints help enforce valid dates, positive guest counts, and unique reservation confirmation numbers.

## SQL Operations

The queries in `HotelQueries.sql` support the main reservation operations:

- Find available rooms for a selected date range.
- Retrieve customer and reservation information.
- Create a reservation and assign an available room.
- Search reservations by customer name or confirmation number.
- Check availability when modifying an existing reservation.
- Update reservation details.
- Cancel a reservation while preserving its record.

These operations were adapted into the Python application to connect the database queries with the website.

## Availability and Reservation Logic

Room availability is calculated using the requested check-in and check-out dates. Rooms with overlapping confirmed reservations are excluded from the available inventory.

Modifying a reservation checks the new selection without treating the original booking as a conflict with itself. Cancelling a reservation changes its status, allowing the room to become available again for those dates.

Room capacity is checked separately from availability so that changing the guest count does not change the physical room inventory.

## Project Scope

This project was developed for CMPSC 430 to demonstrate relational database design, SQL queries, and application integration.


The website is a classroom demonstration and does not process real payments. The hosted demonstration may be taken offline after grading.


