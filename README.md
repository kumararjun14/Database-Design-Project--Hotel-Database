# Hotel Reservation System
CMPSC 430- Database Design | Penn State Harrisburg

A hotel reservation website based on Sleep Inn & Suites Harrisburg- Hershey North. This project connects a Flask website to a relational database so room availability, reservations, customer records, and administrative operations work together. 

The original website displayed fixed room counts. The integrated application checks stored reservations for the requested dates, assigns a physical room, and updates availability when a reservation is created, edited, or cancelled. 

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

**Technologies and database support**
- Application: Python, Flask, Jinja templates
- Interface: HTML, CSS, JavaScript
- Database: Oracle support through python-oracledb; SQLite for the local and Railway classroom demo
- Hosting: Railway with Gunicorn
The SQL schema targets Oracle. The database setup code adapts supported schema statements for the SQLite demo. The Railway classroom configuration uses SQLite on a persistent volume; hosting the website on Railway does not mean it is connected to the university Oracle server.
