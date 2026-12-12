# Movie Theater Management System

**Areesha Safeer** · Roll No. 36  
Information Technology (IT), 2nd Semester Section A  
University of Kotli Azad Jammu & Kashmir

## About the project

A database system for managing a movie theater: movies, screens, seats,
showtimes, customers, bookings, payments and concession (snacks) orders.

The system was first built in **Microsoft Access** with role-based forms for
Admin, Staff and Customer users. For the final task, the complete database
was **migrated to Microsoft SQL Server** with all of its objects, and a
**web page interface** was built on the migrated database to perform
CRUD (Create, Read, Update, Delete) operations.

## Features

- 11 related tables with primary keys, foreign keys, and unique/check constraints
- Sample data: 20 customers, 10 movies, 4 screens, 112 seats, 14 showtimes,
  21 bookings and more
- 5 views: total revenue, customer bookings, unpaid bookings, booked seats,
  movie showtimes
- 4 stored procedures: add movie, search movies, customer bookings, delete booking
- Web CRUD interface for every table, with search and dropdown suggestions
  (foreign-key columns show the related record, and free typing is also allowed)
- Referential integrity: a record linked to other records cannot be deleted
  by mistake

## Files

| File | Purpose |
| --- | --- |
| `START_HERE.bat` | Double-click to start everything |
| `SQLServer_Migration.sql` | Creates the `MovieTheaterDB` database on SQL Server: tables, data, keys, constraints, views and stored procedures |
| `run_all.ps1` | Runs the migration and opens the CRUD web page at http://127.0.0.1:5000 |
| `README.md` | This file |

## How to run

1. Install **SQL Server Express LocalDB** (Microsoft SQL Server).
2. Double-click `START_HERE.bat`.
3. The database is created on SQL Server and the row count of every table
   is shown as proof of migration.
4. The web page opens in the browser. Select any table to add, view,
   edit and delete records. Keep the black window open while using it.

> Note: all customer names, emails, phone numbers and login passwords in
> the sample data are demo data created for this student project.

## Database objects

- **Tables:** customers, tableuser, Movie, screens, Seats, showtimes,
  Bookings, Booking_seats, payments, concession_items, snacks_orders
- **Views:** vw_TotalRevenue, vw_CustomerBookings, vw_UnpaidBookings,
  vw_BookedSeats, vw_MovieShowtimes
- **Stored procedures:** sp_AddMovie, sp_SearchMovies,
  sp_CustomerBookings, sp_DeleteBooking

## Technologies

Microsoft Access · Microsoft SQL Server (LocalDB) · T-SQL · HTML/CSS · PowerShell
