-- check_in/check_out are DATEs at midnight. Stays use [check_in, check_out):
-- overlap iff existing.check_in < requested.check_out AND existing.check_out > requested.check_in
-- for race-safe insert/update, lock the target ROOM row, recheck conflicts, write,
-- and commit in the SAME transaction

-- 1. Available counts by room type
-- Inputs: :p_check_in DATE, :p_check_out DATE
-- Returns: room_type_id, room_type_name, available_room_count (including zero)
SELECT rt.room_type_id, rt.name AS room_type_name, COUNT(r.room_id) AS available_room_count
FROM room_type rt
LEFT JOIN room r ON r.room_type_id = rt.room_type_id
 AND LOWER(TRIM(r.status)) = 'available'
 AND NOT EXISTS (SELECT 1 FROM booking b WHERE b.room_id = r.room_id
   AND LOWER(TRIM(b.status)) = 'confirmed'
   AND b.check_in < :p_check_out AND b.check_out > :p_check_in)
WHERE :p_check_out > :p_check_in
GROUP BY rt.room_type_id, rt.name ORDER BY rt.name;

-- 2. Find one available physical room of a selected type
-- Inputs: :p_room_type_id NUMBER, :p_check_in DATE, :p_check_out DATE
-- Returns: room_id, room_number, floor, room_type_id, no rows means none available
SELECT r.room_id, r.room_number, r.floor, r.room_type_id
FROM room r WHERE r.room_type_id = :p_room_type_id
 AND LOWER(TRIM(r.status)) = 'available' AND :p_check_out > :p_check_in
 AND NOT EXISTS (SELECT 1 FROM booking b WHERE b.room_id = r.room_id
   AND LOWER(TRIM(b.status)) = 'confirmed'
   AND b.check_in < :p_check_out AND b.check_out > :p_check_in)
ORDER BY r.room_number FETCH FIRST 1 ROW ONLY;

-- 3. Check whether a customer exists by email (case/outer-space insensitive)
-- Input: :p_email VARCHAR2. Returns exists_flag (1/0)
SELECT CASE WHEN EXISTS (SELECT 1 FROM app_user u WHERE u.role = 'customer'
 AND LOWER(TRIM(u.email)) = LOWER(TRIM(:p_email))) THEN 1 ELSE 0 END AS exists_flag FROM dual;
-- If exists_flag=1, retrieve the matching record:
SELECT user_id, full_name, email FROM app_user
WHERE role = 'customer' AND LOWER(TRIM(email)) = LOWER(TRIM(:p_email));

-- 4. Insert customer (password hash may be NULL for guest checkout)
-- Inputs: :p_full_name VARCHAR2, :p_email VARCHAR2, :p_password_hash VARCHAR2 or NULL
-- Returns generated user_id, full_name, email. Handle ORA-00001 by looking up email again.
INSERT INTO app_user (full_name, email, password_hash, role)
VALUES (:p_full_name, :p_email, :p_password_hash, 'customer')
RETURNING user_id, full_name, email INTO :out_user_id, :out_full_name, :out_email;

-- 5. Insert reservation and return its confirmation number
-- Inputs: :p_confirmation_number VARCHAR2 (generate in Python), :p_access_key_hash VARCHAR2,
-- :p_user_id NUMBER, :p_room_id NUMBER, :p_check_in DATE, :p_check_out DATE,
-- :p_num_guests NUMBER, :p_stay_notes VARCHAR2 or NULL
-- First, in the same transaction, lock target room, require one row:
SELECT room_id FROM room WHERE room_id = :p_room_id
 AND LOWER(TRIM(status)) = 'available' FOR UPDATE;
-- Then recheck, proceed only when count=0 and check_out > check_in:
SELECT COUNT(*) AS conflicting_booking_count FROM booking b
WHERE b.room_id = :p_room_id AND LOWER(TRIM(b.status)) = 'confirmed'
 AND b.check_in < :p_check_out AND b.check_out > :p_check_in;
INSERT INTO booking (confirmation_number, access_key_hash, user_id, room_id,
 check_in, check_out, num_guests, stay_notes, status)
VALUES (:p_confirmation_number, :p_access_key_hash, :p_user_id, :p_room_id,
 :p_check_in, :p_check_out, :p_num_guests, :p_stay_notes, 'confirmed')
RETURNING booking_id, confirmation_number INTO :out_booking_id, :out_confirmation_number;

-- 6. Find reservation by confirmation number AND exact guest name
-- Inputs: :p_confirmation_number VARCHAR2, :p_guest_name VARCHAR2
-- Returns booking, guest, and room details, no rows means no match
SELECT b.booking_id, b.confirmation_number, b.check_in, b.check_out, b.num_guests,
 b.stay_notes, b.status, u.user_id, u.full_name, u.email, r.room_id, r.room_number, r.room_type_id
FROM booking b JOIN app_user u ON u.user_id = b.user_id JOIN room r ON r.room_id = b.room_id
WHERE UPPER(TRIM(b.confirmation_number)) = UPPER(TRIM(:p_confirmation_number))
 AND UPPER(TRIM(u.full_name)) = UPPER(TRIM(:p_guest_name));

-- 7. Search reservations by partial guest name
-- Input: :p_guest_name VARCHAR2. Returns all matching reservations and room details
SELECT b.booking_id, b.confirmation_number, b.check_in, b.check_out, b.num_guests,
 b.stay_notes, b.status, u.user_id, u.full_name, u.email, r.room_id, r.room_number, r.room_type_id
FROM booking b JOIN app_user u ON u.user_id = b.user_id JOIN room r ON r.room_id = b.room_id
WHERE UPPER(u.full_name) LIKE '%' || UPPER(TRIM(:p_guest_name)) || '%'
ORDER BY b.check_in DESC, b.booking_id DESC;

-- 8. Search by exact confirmation number
-- Input: :p_confirmation_number VARCHAR2. Returns matching reservation and room details
SELECT b.booking_id, b.confirmation_number, b.check_in, b.check_out, b.num_guests,
 b.stay_notes, b.status, u.user_id, u.full_name, u.email, r.room_id, r.room_number, r.room_type_id
FROM booking b JOIN app_user u ON u.user_id = b.user_id JOIN room r ON r.room_id = b.room_id
WHERE UPPER(TRIM(b.confirmation_number)) = UPPER(TRIM(:p_confirmation_number));

-- 9. Check rooms available while editing, ignore the edited booking in overlap checks
-- Inputs: :p_room_type_id NUMBER, :p_check_in DATE, :p_check_out DATE, :p_booking_id NUMBER
-- Returns available physical rooms of that type, no rows means none
SELECT r.room_id, r.room_number, r.floor, r.room_type_id FROM room r
WHERE r.room_type_id = :p_room_type_id AND LOWER(TRIM(r.status)) = 'available'
 AND :p_check_out > :p_check_in
 AND NOT EXISTS (SELECT 1 FROM booking b WHERE b.room_id = r.room_id
   AND b.booking_id <> :p_booking_id AND LOWER(TRIM(b.status)) = 'confirmed'
   AND b.check_in < :p_check_out AND b.check_out > :p_check_in)
ORDER BY r.room_number;

-- 10. Update confirmed reservation, preserving its confirmation number
-- Inputs: :p_booking_id NUMBER, :p_room_id NUMBER, :p_check_in DATE, :p_check_out DATE,
-- :p_num_guests NUMBER, :p_stay_notes VARCHAR2 or NULL
-- Same transaction: lock target room with query 5's SELECT FOR UPDATE, recheck with
-- query 9's overlap predicate restricted to :p_room_id, continue only if count=0
-- Returns updated row, zero affected rows means missing/cancelled booking or invalid dates
UPDATE booking b SET room_id = :p_room_id, check_in = :p_check_in, check_out = :p_check_out,
 num_guests = :p_num_guests, stay_notes = :p_stay_notes, updated_at = SYSTIMESTAMP
WHERE booking_id = :p_booking_id AND LOWER(TRIM(status)) = 'confirmed'
 AND :p_check_out > :p_check_in
RETURNING booking_id, confirmation_number, room_id, check_in, check_out, status
INTO :out_booking_id, :out_confirmation_number, :out_room_id, :out_check_in, :out_check_out, :out_status;

-- 11. Cancel reservation. Cancelled bookings stop blocking their room automatically
-- Input: :p_confirmation_number VARCHAR2. Returns changed row if 0 rows, distinguish
-- nonexistent/already cancelled by running query 8 and checking its status
UPDATE booking b SET status = 'cancelled', updated_at = SYSTIMESTAMP
WHERE UPPER(TRIM(confirmation_number)) = UPPER(TRIM(:p_confirmation_number))
 AND LOWER(TRIM(status)) = 'confirmed'
RETURNING booking_id, confirmation_number, status, updated_at
INTO :out_booking_id, :out_confirmation_number, :out_status, :out_updated_at;
