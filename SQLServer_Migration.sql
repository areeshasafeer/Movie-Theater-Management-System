/* =====================================================================
   MOVIE THEATER MANAGEMENT SYSTEM
   MS Access -> SQL Server MIGRATION SCRIPT
   ---------------------------------------------------------------------
   This script creates the complete database on SQL Server:
   11 tables, primary keys, foreign keys, unique and check
   constraints, and all sample data (20 customers, 25 users,
   10 movies, 112 seats, 14 showtimes, 21 bookings, payments, snacks).
   How to run: open this file in SSMS and press Execute (F5),
   or run START_HERE.bat.
   Running the script again recreates a fresh database.
   ===================================================================== */

IF DB_ID('MovieTheaterDB') IS NULL
    CREATE DATABASE MovieTheaterDB;
GO
USE MovieTheaterDB;
GO

/* Drop old tables (if any) in reverse order so foreign keys do not block */
DROP TABLE IF EXISTS dbo.snacks_orders;
DROP TABLE IF EXISTS dbo.payments;
DROP TABLE IF EXISTS dbo.Booking_seats;
DROP TABLE IF EXISTS dbo.Bookings;
DROP TABLE IF EXISTS dbo.showtimes;
DROP TABLE IF EXISTS dbo.Seats;
DROP TABLE IF EXISTS dbo.screens;
DROP TABLE IF EXISTS dbo.Movie;
DROP TABLE IF EXISTS dbo.tableuser;
DROP TABLE IF EXISTS dbo.customers;
DROP TABLE IF EXISTS dbo.concession_items;
GO

/* ============================ TABLES ============================ */

CREATE TABLE dbo.customers (
    customer_id   INT IDENTITY(1,1) NOT NULL,
    full_name     NVARCHAR(100) NOT NULL,
    email         NVARCHAR(100) NOT NULL,
    phone_number  NVARCHAR(20)  NOT NULL,
    address       NVARCHAR(255) NULL,
    created_date  DATE NULL,
    CONSTRAINT PK_customers PRIMARY KEY (customer_id),
    CONSTRAINT UQ_customers_email UNIQUE (email),
    CONSTRAINT CK_customers_email CHECK (email LIKE '%@%.%')
);

CREATE TABLE dbo.tableuser (
    User_ID      NVARCHAR(50)  NOT NULL,
    [Password]   NVARCHAR(50)  NOT NULL,
    Full_Name    NVARCHAR(100) NOT NULL,
    Role         NVARCHAR(20)  NOT NULL,
    Customer_ID  INT NULL,
    Is_Active    BIT NOT NULL CONSTRAINT DF_tableuser_active DEFAULT (1),
    Created_Date DATE NULL,
    CONSTRAINT PK_tableuser PRIMARY KEY (User_ID),
    CONSTRAINT CK_tableuser_role CHECK (Role IN ('Admin','Staff','Customer')),
    CONSTRAINT FK_tableuser_customer FOREIGN KEY (Customer_ID)
        REFERENCES dbo.customers(customer_id) ON UPDATE CASCADE
);

CREATE TABLE dbo.Movie (
    Movie_ID         INT IDENTITY(1,1) NOT NULL,
    Title            NVARCHAR(150) NOT NULL,
    Genre            NVARCHAR(50)  NOT NULL,
    Duration_minutes INT NOT NULL,
    Rating           NVARCHAR(10) NULL,
    Language         NVARCHAR(50) NULL,
    Release_Date     DATE NULL,
    CONSTRAINT PK_Movie PRIMARY KEY (Movie_ID),
    CONSTRAINT CK_Movie_duration CHECK (Duration_minutes > 0),
    CONSTRAINT CK_Movie_rating CHECK (Rating IN ('G','PG','PG-13','R','U','U/A'))
);

CREATE TABLE dbo.screens (
    screen_ID   INT IDENTITY(1,1) NOT NULL,
    Screen_name NVARCHAR(50) NOT NULL,
    total_seats INT NOT NULL,
    screen_type NVARCHAR(30) NULL,
    CONSTRAINT PK_screens PRIMARY KEY (screen_ID),
    CONSTRAINT UQ_screens_name UNIQUE (Screen_name),
    CONSTRAINT CK_screens_seats CHECK (total_seats > 0)
);

CREATE TABLE dbo.Seats (
    seat_id     INT IDENTITY(1,1) NOT NULL,
    screen_id   INT NOT NULL,
    row_number  NVARCHAR(5)  NOT NULL,
    seat_number NVARCHAR(10) NOT NULL,
    seat_type   NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_Seats PRIMARY KEY (seat_id),
    CONSTRAINT UQ_Seats_unique UNIQUE (screen_id, row_number, seat_number),
    CONSTRAINT FK_Seats_screen FOREIGN KEY (screen_id)
        REFERENCES dbo.screens(screen_ID) ON UPDATE CASCADE
);

CREATE TABLE dbo.showtimes (
    Showtime_id   INT IDENTITY(1,1) NOT NULL,
    movie_id      INT NOT NULL,
    screen_id     INT NOT NULL,
    show_date     DATE NOT NULL,
    Start_time    TIME NOT NULL,
    End_time      TIME NULL,
    Tickets_price DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_showtimes PRIMARY KEY (Showtime_id),
    CONSTRAINT UQ_showtimes_unique UNIQUE (screen_id, show_date, Start_time),
    CONSTRAINT CK_showtimes_price CHECK (Tickets_price >= 0),
    CONSTRAINT FK_showtimes_movie FOREIGN KEY (movie_id)
        REFERENCES dbo.Movie(Movie_ID) ON UPDATE CASCADE,
    CONSTRAINT FK_showtimes_screen FOREIGN KEY (screen_id)
        REFERENCES dbo.screens(screen_ID) ON UPDATE CASCADE
);

CREATE TABLE dbo.Bookings (
    Booking_id     INT IDENTITY(1,1) NOT NULL,
    customer_id    INT NOT NULL,
    showtime_id    INT NOT NULL,
    booking_date   DATETIME2 NOT NULL,
    total_amount   DECIMAL(10,2) NOT NULL,
    booking_status NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_Bookings PRIMARY KEY (Booking_id),
    CONSTRAINT CK_Bookings_amount CHECK (total_amount >= 0),
    CONSTRAINT CK_Bookings_status CHECK (booking_status IN ('Confirmed','Cancelled','Pending')),
    CONSTRAINT FK_Bookings_customer FOREIGN KEY (customer_id)
        REFERENCES dbo.customers(customer_id) ON UPDATE CASCADE,
    CONSTRAINT FK_Bookings_showtime FOREIGN KEY (showtime_id)
        REFERENCES dbo.showtimes(Showtime_id) ON UPDATE CASCADE
);

CREATE TABLE dbo.Booking_seats (
    booking_seat_id INT IDENTITY(1,1) NOT NULL,
    booking_id      INT NOT NULL,
    seat_id         INT NOT NULL,
    CONSTRAINT PK_Booking_seats PRIMARY KEY (booking_seat_id),
    CONSTRAINT UQ_Booking_seats_unique UNIQUE (booking_id, seat_id),
    CONSTRAINT FK_Booking_seats_booking FOREIGN KEY (booking_id)
        REFERENCES dbo.Bookings(Booking_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT FK_Booking_seats_seat FOREIGN KEY (seat_id)
        REFERENCES dbo.Seats(seat_id) ON UPDATE NO ACTION
);

CREATE TABLE dbo.payments (
    payment_id     INT IDENTITY(1,1) NOT NULL,
    booking_id     INT NOT NULL,
    amount         DECIMAL(10,2) NOT NULL,
    payment_date   DATETIME2 NULL,
    payment_method NVARCHAR(20) NULL,
    status         NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_payments PRIMARY KEY (payment_id),
    CONSTRAINT UQ_payments_booking UNIQUE (booking_id),
    CONSTRAINT CK_payments_amount CHECK (amount >= 0),
    CONSTRAINT CK_payments_method CHECK (payment_method IN ('Cash','Card','Online','Wallet')),
    CONSTRAINT CK_payments_status CHECK (status IN ('Paid','Pending','Refunded')),
    CONSTRAINT FK_payments_booking FOREIGN KEY (booking_id)
        REFERENCES dbo.Bookings(Booking_id) ON UPDATE CASCADE
);

CREATE TABLE dbo.concession_items (
    item_id        INT IDENTITY(1,1) NOT NULL,
    item_name      NVARCHAR(100) NOT NULL,
    category       NVARCHAR(50)  NOT NULL,
    unit_price     DECIMAL(10,2) NOT NULL,
    stock_quantity INT NOT NULL,
    is_available   BIT NOT NULL CONSTRAINT DF_items_avail DEFAULT (1),
    CONSTRAINT PK_concession_items PRIMARY KEY (item_id),
    CONSTRAINT UQ_concession_items_name UNIQUE (item_name),
    CONSTRAINT CK_items_price CHECK (unit_price >= 0),
    CONSTRAINT CK_items_stock CHECK (stock_quantity >= 0)
);

CREATE TABLE dbo.snacks_orders (
    snack_order_id INT IDENTITY(1,1) NOT NULL,
    booking_id     INT NOT NULL,
    item_id        INT NOT NULL,
    quantity       INT NOT NULL,
    subtotal       DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_snacks_orders PRIMARY KEY (snack_order_id),
    CONSTRAINT UQ_snacks_orders_unique UNIQUE (booking_id, item_id),
    CONSTRAINT CK_snacks_qty CHECK (quantity >= 1),
    CONSTRAINT CK_snacks_subtotal CHECK (subtotal >= 0),
    CONSTRAINT FK_snacks_booking FOREIGN KEY (booking_id)
        REFERENCES dbo.Bookings(Booking_id) ON UPDATE CASCADE,
    CONSTRAINT FK_snacks_item FOREIGN KEY (item_id)
        REFERENCES dbo.concession_items(item_id) ON UPDATE CASCADE
);
GO

/* ============================ DATA ============================ */

SET IDENTITY_INSERT dbo.customers ON;
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (1, 'Ali Raza', 'ali.raza@example.com', '0321-5550101', 'Lahore', '2026-11-01');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (2, 'Fatima Noor', 'fatima.noor@example.com', '0321-5550102', 'Karachi', '2026-11-02');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (3, 'Ahmed Khan', 'ahmed.khan@example.com', '0321-5550103', 'Islamabad', '2026-11-03');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (4, 'Zara Sheikh', 'zara.sheikh@example.com', '0321-5550104', 'Faisalabad', '2026-11-04');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (5, 'Bilal Hussain', 'bilal.hussain@example.com', '0321-5550105', 'Multan', '2026-11-05');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (6, 'Ayesha Malik', 'ayesha.malik@example.com', '0321-5550106', 'Lahore', '2026-11-06');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (7, 'Usman Tariq', 'usman.tariq@example.com', '0321-5550107', 'Karachi', '2026-11-07');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (8, 'Mahnoor Fatima', 'mahnoor.fatima@example.com', '0321-5550108', 'Islamabad', '2026-11-08');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (9, 'Hamza Ali', 'hamza.ali@example.com', '0321-5550109', 'Faisalabad', '2026-11-09');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (10, 'Iqra Shahid', 'iqra.shahid@example.com', '0321-5550110', 'Multan', '2026-11-10');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (11, 'Omar Farooq', 'omar.farooq@example.com', '0321-5550111', 'Lahore', '2026-11-11');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (12, 'Sana Javed', 'sana.javed@example.com', '0321-5550112', 'Karachi', '2026-11-12');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (13, 'Daniyal Ahmad', 'daniyal.ahmad@example.com', '0321-5550113', 'Islamabad', '2026-11-13');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (14, 'Hira Nawaz', 'hira.nawaz@example.com', '0321-5550114', 'Faisalabad', '2026-11-14');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (15, 'Talha Mehmood', 'talha.mehmood@example.com', '0321-5550115', 'Multan', '2026-11-15');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (16, 'Anum Khalid', 'anum.khalid@example.com', '0321-5550116', 'Lahore', '2026-11-16');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (17, 'Shahzaib Raza', 'shahzaib.raza@example.com', '0321-5550117', 'Karachi', '2026-11-17');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (18, 'Nimra Aslam', 'nimra.aslam@example.com', '0321-5550118', 'Islamabad', '2026-11-18');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (19, 'Fahad Mustafa', 'fahad.mustafa@example.com', '0321-5550119', 'Faisalabad', '2026-11-19');
INSERT INTO dbo.customers (customer_id, full_name, email, phone_number, address, created_date) VALUES (20, 'Mahira Khan', 'mahira.khan@example.com', '0321-5550120', 'Multan', '2026-11-20');
SET IDENTITY_INSERT dbo.customers OFF;
GO

INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('admin', 'admin123', 'System Administrator', 'Admin', NULL, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('admin2', 'admin123', 'Duty Manager', 'Admin', NULL, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('staff1', 'staff123', 'Box Office Staff', 'Staff', NULL, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('staff2', 'staff123', 'Concession Staff', 'Staff', NULL, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('staff3', 'staff123', 'Ticket Counter Staff', 'Staff', NULL, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('ali.raza', 'cust123', 'Ali Raza', 'Customer', 1, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('fatima.noor', 'cust123', 'Fatima Noor', 'Customer', 2, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('ahmed.khan', 'cust123', 'Ahmed Khan', 'Customer', 3, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('zara.sheikh', 'cust123', 'Zara Sheikh', 'Customer', 4, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('bilal.hussain', 'cust123', 'Bilal Hussain', 'Customer', 5, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('ayesha.malik', 'cust123', 'Ayesha Malik', 'Customer', 6, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('usman.tariq', 'cust123', 'Usman Tariq', 'Customer', 7, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('mahnoor.fatima', 'cust123', 'Mahnoor Fatima', 'Customer', 8, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('hamza.ali', 'cust123', 'Hamza Ali', 'Customer', 9, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('iqra.shahid', 'cust123', 'Iqra Shahid', 'Customer', 10, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('omar.farooq', 'cust123', 'Omar Farooq', 'Customer', 11, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('sana.javed', 'cust123', 'Sana Javed', 'Customer', 12, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('daniyal.ahmad', 'cust123', 'Daniyal Ahmad', 'Customer', 13, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('hira.nawaz', 'cust123', 'Hira Nawaz', 'Customer', 14, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('talha.mehmood', 'cust123', 'Talha Mehmood', 'Customer', 15, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('anum.khalid', 'cust123', 'Anum Khalid', 'Customer', 16, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('shahzaib.raza', 'cust123', 'Shahzaib Raza', 'Customer', 17, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('nimra.aslam', 'cust123', 'Nimra Aslam', 'Customer', 18, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('fahad.mustafa', 'cust123', 'Fahad Mustafa', 'Customer', 19, 1, '2026-11-01');
INSERT INTO dbo.tableuser (User_ID, [Password], Full_Name, Role, Customer_ID, Is_Active, Created_Date) VALUES ('mahira.khan', 'cust123', 'Mahira Khan', 'Customer', 20, 1, '2026-11-01');
GO

SET IDENTITY_INSERT dbo.Movie ON;
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (1, 'Dune: Part Two', 'Sci-Fi', 166, 'PG-13', 'English', '2024-03-01');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (2, 'Inside Out 2', 'Animation', 96, 'PG', 'English', '2024-06-14');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (3, 'The Legend of Maula Jatt', 'Action', 153, 'U/A', 'Punjabi', '2022-10-13');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (4, 'Kung Fu Panda 4', 'Animation', 94, 'PG', 'English', '2024-03-08');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (5, 'Avengers: Endgame', 'Action', 181, 'PG-13', 'English', '2019-04-26');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (6, 'Spider-Man: No Way Home', 'Action', 148, 'PG-13', 'English', '2021-12-17');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (7, 'John Wick: Chapter 4', 'Action', 169, 'R', 'English', '2023-03-24');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (8, 'Oppenheimer', 'Drama', 180, 'R', 'English', '2023-07-21');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (9, 'Barbie', 'Comedy', 114, 'PG-13', 'English', '2023-07-21');
INSERT INTO dbo.Movie (Movie_ID, Title, Genre, Duration_minutes, Rating, Language, Release_Date) VALUES (10, 'Jawan', 'Action', 169, 'U/A', 'Hindi', '2023-09-07');
SET IDENTITY_INSERT dbo.Movie OFF;
GO

SET IDENTITY_INSERT dbo.screens ON;
INSERT INTO dbo.screens (screen_ID, Screen_name, total_seats, screen_type) VALUES (1, 'Screen 1', 50, 'Standard');
INSERT INTO dbo.screens (screen_ID, Screen_name, total_seats, screen_type) VALUES (2, 'Screen 2', 32, 'Standard');
INSERT INTO dbo.screens (screen_ID, Screen_name, total_seats, screen_type) VALUES (3, 'Screen 3', 18, 'Premium');
INSERT INTO dbo.screens (screen_ID, Screen_name, total_seats, screen_type) VALUES (4, 'Screen 4', 12, 'VIP');
SET IDENTITY_INSERT dbo.screens OFF;
GO

SET IDENTITY_INSERT dbo.Seats ON;
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (1, 1, 'A', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (2, 1, 'A', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (3, 1, 'A', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (4, 1, 'A', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (5, 1, 'A', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (6, 1, 'A', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (7, 1, 'A', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (8, 1, 'A', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (9, 1, 'A', '9', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (10, 1, 'A', '10', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (11, 1, 'B', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (12, 1, 'B', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (13, 1, 'B', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (14, 1, 'B', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (15, 1, 'B', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (16, 1, 'B', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (17, 1, 'B', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (18, 1, 'B', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (19, 1, 'B', '9', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (20, 1, 'B', '10', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (21, 1, 'C', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (22, 1, 'C', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (23, 1, 'C', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (24, 1, 'C', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (25, 1, 'C', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (26, 1, 'C', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (27, 1, 'C', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (28, 1, 'C', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (29, 1, 'C', '9', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (30, 1, 'C', '10', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (31, 1, 'D', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (32, 1, 'D', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (33, 1, 'D', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (34, 1, 'D', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (35, 1, 'D', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (36, 1, 'D', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (37, 1, 'D', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (38, 1, 'D', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (39, 1, 'D', '9', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (40, 1, 'D', '10', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (41, 1, 'E', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (42, 1, 'E', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (43, 1, 'E', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (44, 1, 'E', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (45, 1, 'E', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (46, 1, 'E', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (47, 1, 'E', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (48, 1, 'E', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (49, 1, 'E', '9', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (50, 1, 'E', '10', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (51, 2, 'A', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (52, 2, 'A', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (53, 2, 'A', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (54, 2, 'A', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (55, 2, 'A', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (56, 2, 'A', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (57, 2, 'A', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (58, 2, 'A', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (59, 2, 'B', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (60, 2, 'B', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (61, 2, 'B', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (62, 2, 'B', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (63, 2, 'B', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (64, 2, 'B', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (65, 2, 'B', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (66, 2, 'B', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (67, 2, 'C', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (68, 2, 'C', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (69, 2, 'C', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (70, 2, 'C', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (71, 2, 'C', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (72, 2, 'C', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (73, 2, 'C', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (74, 2, 'C', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (75, 2, 'D', '1', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (76, 2, 'D', '2', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (77, 2, 'D', '3', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (78, 2, 'D', '4', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (79, 2, 'D', '5', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (80, 2, 'D', '6', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (81, 2, 'D', '7', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (82, 2, 'D', '8', 'Regular');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (83, 3, 'A', '1', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (84, 3, 'A', '2', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (85, 3, 'A', '3', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (86, 3, 'A', '4', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (87, 3, 'A', '5', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (88, 3, 'A', '6', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (89, 3, 'B', '1', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (90, 3, 'B', '2', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (91, 3, 'B', '3', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (92, 3, 'B', '4', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (93, 3, 'B', '5', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (94, 3, 'B', '6', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (95, 3, 'C', '1', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (96, 3, 'C', '2', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (97, 3, 'C', '3', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (98, 3, 'C', '4', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (99, 3, 'C', '5', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (100, 3, 'C', '6', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (101, 4, 'A', '1', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (102, 4, 'A', '2', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (103, 4, 'A', '3', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (104, 4, 'A', '4', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (105, 4, 'A', '5', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (106, 4, 'A', '6', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (107, 4, 'B', '1', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (108, 4, 'B', '2', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (109, 4, 'B', '3', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (110, 4, 'B', '4', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (111, 4, 'B', '5', 'Recliner');
INSERT INTO dbo.Seats (seat_id, screen_id, row_number, seat_number, seat_type) VALUES (112, 4, 'B', '6', 'Recliner');
SET IDENTITY_INSERT dbo.Seats OFF;
GO

SET IDENTITY_INSERT dbo.showtimes ON;
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (1, 1, 1, '2026-12-10', '18:00:00', '20:46:00', 800);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (2, 2, 2, '2026-12-10', '15:00:00', '16:36:00', 600);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (3, 3, 3, '2026-12-11', '20:00:00', '22:33:00', 1500);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (4, 4, 1, '2026-12-12', '12:00:00', '13:34:00', 500);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (5, 1, 2, '2026-12-12', '21:00:00', '23:46:00', 700);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (6, 5, 1, '2026-12-11', '14:00:00', '17:01:00', 900);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (7, 6, 3, '2026-12-12', '17:00:00', '19:28:00', 1600);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (8, 7, 2, '2026-12-13', '19:00:00', '21:49:00', 850);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (9, 8, 1, '2026-12-13', '20:30:00', '23:30:00', 950);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (10, 9, 2, '2026-12-14', '13:00:00', '14:54:00', 650);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (11, 10, 4, '2026-12-14', '18:30:00', '21:19:00', 1800);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (12, 3, 1, '2026-12-14', '21:30:00', '00:03:00', 1000);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (13, 5, 4, '2026-12-13', '15:00:00', '18:01:00', 1700);
INSERT INTO dbo.showtimes (Showtime_id, movie_id, screen_id, show_date, Start_time, End_time, Tickets_price) VALUES (14, 8, 3, '2026-12-14', '16:00:00', '19:00:00', 1400);
SET IDENTITY_INSERT dbo.showtimes OFF;
GO

SET IDENTITY_INSERT dbo.concession_items ON;
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (1, 'Popcorn (Large)', 'Snacks', 450, 100, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (2, 'Popcorn (Regular)', 'Snacks', 300, 120, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (3, 'Cold Drink', 'Drinks', 200, 200, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (4, 'Mineral Water', 'Drinks', 100, 150, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (5, 'Nachos', 'Snacks', 550, 60, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (6, 'Chocolate Bar', 'Snacks', 250, 80, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (7, 'Loaded Fries', 'Snacks', 400, 90, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (8, 'Coffee', 'Drinks', 350, 70, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (9, 'Ice Cream', 'Snacks', 300, 110, 1);
INSERT INTO dbo.concession_items (item_id, item_name, category, unit_price, stock_quantity, is_available) VALUES (10, 'Cheese Popcorn', 'Snacks', 500, 75, 1);
SET IDENTITY_INSERT dbo.concession_items OFF;
GO

SET IDENTITY_INSERT dbo.Bookings ON;
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (1, 1, 1, '2026-12-08 10:15:00', 2000, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (2, 1, 2, '2026-12-09 11:15:00', 3100, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (3, 2, 1, '2026-12-08 12:15:00', 1700, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (4, 3, 3, '2026-12-09 13:15:00', 6550, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (5, 4, 4, '2026-12-08 14:15:00', 1400, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (6, 5, 5, '2026-12-09 15:15:00', 1700, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (7, 6, 6, '2026-12-08 16:15:00', 3600, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (8, 7, 7, '2026-12-09 17:15:00', 3700, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (9, 8, 8, '2026-12-08 10:15:00', 3450, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (10, 9, 9, '2026-12-09 11:15:00', 2400, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (11, 10, 10, '2026-12-08 12:15:00', 1500, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (12, 11, 11, '2026-12-09 13:15:00', 4300, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (13, 12, 12, '2026-12-08 14:15:00', 3450, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (14, 13, 3, '2026-12-09 15:15:00', 3400, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (15, 14, 6, '2026-12-08 16:15:00', 2000, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (16, 15, 1, '2026-12-09 17:15:00', 2200, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (17, 16, 7, '2026-12-08 10:15:00', 5650, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (18, 17, 9, '2026-12-09 11:15:00', 3450, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (19, 18, 5, '2026-12-08 12:15:00', 1400, 'Cancelled');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (20, 19, 2, '2026-12-09 13:15:00', 1700, 'Confirmed');
INSERT INTO dbo.Bookings (Booking_id, customer_id, showtime_id, booking_date, total_amount, booking_status) VALUES (21, 20, 4, '2026-12-08 14:15:00', 1400, 'Confirmed');
SET IDENTITY_INSERT dbo.Bookings OFF;
GO

SET IDENTITY_INSERT dbo.Booking_seats ON;
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (1, 1, 1);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (2, 1, 2);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (3, 2, 51);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (4, 2, 52);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (5, 2, 53);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (6, 3, 3);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (7, 3, 4);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (8, 4, 83);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (9, 4, 84);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (10, 4, 85);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (11, 4, 86);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (12, 5, 5);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (13, 5, 6);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (14, 6, 54);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (15, 6, 55);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (16, 7, 7);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (17, 7, 8);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (18, 7, 9);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (19, 8, 87);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (20, 8, 88);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (21, 9, 56);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (22, 9, 57);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (23, 9, 58);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (24, 10, 10);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (25, 10, 11);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (26, 11, 59);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (27, 11, 60);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (28, 12, 101);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (29, 12, 102);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (30, 13, 12);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (31, 13, 13);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (32, 13, 14);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (33, 14, 89);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (34, 14, 90);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (35, 15, 15);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (36, 15, 16);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (37, 16, 17);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (38, 16, 18);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (39, 17, 91);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (40, 17, 92);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (41, 17, 93);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (42, 18, 19);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (43, 18, 20);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (44, 18, 21);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (45, 19, 61);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (46, 19, 62);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (47, 20, 63);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (48, 20, 64);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (49, 21, 22);
INSERT INTO dbo.Booking_seats (booking_seat_id, booking_id, seat_id) VALUES (50, 21, 23);
SET IDENTITY_INSERT dbo.Booking_seats OFF;
GO

SET IDENTITY_INSERT dbo.snacks_orders ON;
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (1, 1, 3, 2, 400);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (2, 2, 1, 2, 900);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (3, 2, 3, 2, 400);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (4, 3, 4, 1, 100);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (5, 4, 5, 1, 550);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (6, 5, 3, 2, 400);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (7, 6, 2, 1, 300);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (8, 7, 2, 3, 900);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (9, 8, 6, 2, 500);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (10, 9, 1, 2, 900);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (11, 10, 6, 2, 500);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (12, 11, 4, 2, 200);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (13, 12, 8, 2, 700);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (14, 13, 1, 1, 450);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (15, 14, 3, 2, 400);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (16, 15, 3, 1, 200);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (17, 16, 2, 2, 600);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (18, 17, 1, 1, 450);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (19, 17, 3, 2, 400);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (20, 18, 9, 2, 600);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (21, 20, 10, 1, 500);
INSERT INTO dbo.snacks_orders (snack_order_id, booking_id, item_id, quantity, subtotal) VALUES (22, 21, 7, 1, 400);
SET IDENTITY_INSERT dbo.snacks_orders OFF;
GO

SET IDENTITY_INSERT dbo.payments ON;
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (1, 1, 2000, '2026-12-08 10:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (2, 2, 3100, '2026-12-09 11:15:00', 'Online', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (3, 3, 1700, NULL, 'Cash', 'Pending');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (4, 4, 6550, '2026-12-09 13:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (5, 5, 1400, '2026-12-08 14:15:00', 'Cash', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (6, 6, 1700, '2026-12-09 15:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (7, 7, 3600, '2026-12-08 16:15:00', 'Online', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (8, 8, 3700, '2026-12-09 17:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (9, 9, 3450, NULL, 'Online', 'Pending');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (10, 10, 2400, '2026-12-09 11:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (11, 11, 1500, '2026-12-08 12:15:00', 'Cash', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (12, 12, 4300, '2026-12-09 13:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (13, 13, 3450, '2026-12-08 14:15:00', 'Online', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (14, 14, 3400, '2026-12-09 15:15:00', 'Cash', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (15, 15, 2000, NULL, 'Card', 'Pending');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (16, 16, 2200, '2026-12-09 17:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (17, 17, 5650, '2026-12-08 10:15:00', 'Online', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (18, 18, 3450, '2026-12-09 11:15:00', 'Card', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (19, 19, 1400, '2026-12-08 12:15:00', 'Card', 'Refunded');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (20, 20, 1700, '2026-12-09 13:15:00', 'Cash', 'Paid');
INSERT INTO dbo.payments (payment_id, booking_id, amount, payment_date, payment_method, status) VALUES (21, 21, 1400, '2026-12-08 14:15:00', 'Online', 'Paid');
SET IDENTITY_INSERT dbo.payments OFF;
GO


/* ============================================================
   ACCESS QUERIES / REPORTS  ->  SQL SERVER VIEWS
   (Access saved queries and reports are now Views)
   ============================================================ */
GO
CREATE OR ALTER VIEW dbo.vw_TotalRevenue AS
SELECT CAST(payment_date AS DATE) AS RevenueDate,
       COUNT(*) AS TotalPayments,
       SUM(amount) AS TotalRevenue
FROM dbo.payments
WHERE status = 'Paid'
GROUP BY CAST(payment_date AS DATE);
GO
CREATE OR ALTER VIEW dbo.vw_CustomerBookings AS
SELECT c.customer_id, c.full_name, b.Booking_id, m.Title AS MovieTitle,
       s.screen_ID, st.show_date, st.Start_time, b.total_amount, b.booking_status
FROM dbo.Bookings b
JOIN dbo.customers c ON c.customer_id = b.customer_id
JOIN dbo.showtimes st ON st.Showtime_id = b.showtime_id
JOIN dbo.Movie m ON m.Movie_ID = st.movie_id
JOIN dbo.screens s ON s.screen_ID = st.screen_id;
GO
CREATE OR ALTER VIEW dbo.vw_UnpaidBookings AS
SELECT b.Booking_id, c.full_name, m.Title AS MovieTitle, st.show_date,
       b.total_amount, p.status AS PaymentStatus
FROM dbo.Bookings b
JOIN dbo.customers c ON c.customer_id = b.customer_id
JOIN dbo.showtimes st ON st.Showtime_id = b.showtime_id
JOIN dbo.Movie m ON m.Movie_ID = st.movie_id
JOIN dbo.payments p ON p.booking_id = b.Booking_id
WHERE p.status = 'Pending';
GO
CREATE OR ALTER VIEW dbo.vw_BookedSeats AS
SELECT b.Booking_id, m.Title AS MovieTitle, st.show_date, st.Start_time,
       sc.Screen_name, se.row_number, se.seat_number, se.seat_type
FROM dbo.Booking_seats bs
JOIN dbo.Bookings b ON b.Booking_id = bs.booking_id
JOIN dbo.showtimes st ON st.Showtime_id = b.showtime_id
JOIN dbo.Movie m ON m.Movie_ID = st.movie_id
JOIN dbo.Seats se ON se.seat_id = bs.seat_id
JOIN dbo.screens sc ON sc.screen_ID = se.screen_id
WHERE b.booking_status = 'Confirmed';
GO
CREATE OR ALTER VIEW dbo.vw_MovieShowtimes AS
SELECT m.Movie_ID, m.Title, m.Genre, sc.Screen_name, st.show_date,
       st.Start_time, st.End_time, st.Tickets_price
FROM dbo.showtimes st
JOIN dbo.Movie m ON m.Movie_ID = st.movie_id
JOIN dbo.screens sc ON sc.screen_ID = st.screen_id;
GO

/* ============================================================
   STORED PROCEDURES (CRUD examples)
   ============================================================ */
CREATE OR ALTER PROCEDURE dbo.sp_AddMovie
    @Title NVARCHAR(150), @Genre NVARCHAR(50), @Duration INT,
    @Rating NVARCHAR(10), @Language NVARCHAR(50), @ReleaseDate DATE
AS
BEGIN
    INSERT INTO dbo.Movie (Title, Genre, Duration_minutes, Rating, Language, Release_Date)
    VALUES (@Title, @Genre, @Duration, @Rating, @Language, @ReleaseDate);
    SELECT SCOPE_IDENTITY() AS NewMovieID;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_SearchMovies
    @Keyword NVARCHAR(100)
AS
BEGIN
    SELECT * FROM dbo.Movie WHERE Title LIKE '%' + @Keyword + '%';
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_CustomerBookings
    @CustomerID INT
AS
BEGIN
    SELECT * FROM dbo.vw_CustomerBookings WHERE customer_id = @CustomerID;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DeleteBooking
    @BookingID INT
AS
BEGIN
    DELETE FROM dbo.snacks_orders WHERE booking_id = @BookingID;
    DELETE FROM dbo.payments WHERE booking_id = @BookingID;
    DELETE FROM dbo.Booking_seats WHERE booking_id = @BookingID;
    DELETE FROM dbo.Bookings WHERE Booking_id = @BookingID;
END;
GO

/* ========================= VERIFICATION ========================= */
SELECT 'customers' AS TableName, COUNT(*) AS TotalRows FROM dbo.customers
UNION ALL SELECT 'tableuser', COUNT(*) FROM dbo.tableuser
UNION ALL SELECT 'Movie', COUNT(*) FROM dbo.Movie
UNION ALL SELECT 'screens', COUNT(*) FROM dbo.screens
UNION ALL SELECT 'Seats', COUNT(*) FROM dbo.Seats
UNION ALL SELECT 'showtimes', COUNT(*) FROM dbo.showtimes
UNION ALL SELECT 'Bookings', COUNT(*) FROM dbo.Bookings
UNION ALL SELECT 'Booking_seats', COUNT(*) FROM dbo.Booking_seats
UNION ALL SELECT 'payments', COUNT(*) FROM dbo.payments
UNION ALL SELECT 'concession_items', COUNT(*) FROM dbo.concession_items
UNION ALL SELECT 'snacks_orders', COUNT(*) FROM dbo.snacks_orders;

PRINT 'MovieTheaterDB is ready - migration complete.';
GO
