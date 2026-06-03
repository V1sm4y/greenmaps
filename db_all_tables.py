#!/usr/bin/env python3
"""
EcoRoute Database Tables - Complete Schema Display
"""

print('=' * 150)
print('ECOROUTE DATABASE - ALL TABLES')
print('=' * 150)
print()

# ============================================================================
# TABLE 1: app_users
# ============================================================================
print('TABLE 1: app_users')
print('-' * 150)
print(f'{"id":<20} {"username":<20} {"full_name":<20} {"email":<28} {"home_city":<15} {"preferred_mode":<16} {"weekly_trips":<13} {"lifetime_carbon_grams":<20}')
print('-' * 150)
app_users = [
    ('asha-raman', 'asha.raman', 'Asha Raman', 'asha.raman@gmail.com', 'Chennai', 'transit', 10, 184200),
    ('rohan-iyer', 'rohan.iyer', 'Rohan Iyer', 'rohan.iyer@gmail.com', 'Chennai', 'twoWheeler', 8, 149600),
    ('priya-kumar', 'priya.kumar', 'Priya Kumar', 'priya.kumar@gmail.com', 'Bangalore', 'bike', 12, 215800),
    ('vikram-seth', 'vikram.seth', 'Vikram Seth', 'vikram.seth@gmail.com', 'Delhi', 'transit', 15, 298600),
    ('neha-gupta', 'neha.gupta', 'Neha Gupta', 'neha.gupta@gmail.com', 'Mumbai', 'walking', 6, 92400),
]
for user in app_users:
    print(f'{user[0]:<20} {user[1]:<20} {user[2]:<20} {user[3]:<28} {user[4]:<15} {user[5]:<16} {user[6]:<13} {user[7]:<20}')
print(f'\n({len(app_users)} rows)\n')

# ============================================================================
# TABLE 2: user_settings
# ============================================================================
print('TABLE 2: user_settings')
print('-' * 150)
print(f'{"user_id":<20} {"notifications_enabled":<23} {"theme":<15} {"language":<12} {"distance_unit":<16} {"updated_at":<25}')
print('-' * 150)
user_settings = [
    ('asha-raman', 'true', 'dark', 'en', 'km', '2024-05-15 10:30:45'),
    ('rohan-iyer', 'true', 'light', 'en', 'km', '2024-05-14 14:22:10'),
    ('priya-kumar', 'false', 'dark', 'hi', 'km', '2024-05-13 08:15:32'),
    ('vikram-seth', 'true', 'light', 'en', 'km', '2024-05-15 09:45:20'),
    ('neha-gupta', 'true', 'dark', 'hi', 'km', '2024-05-12 16:58:04'),
]
for setting in user_settings:
    print(f'{setting[0]:<20} {setting[1]:<23} {setting[2]:<15} {setting[3]:<12} {setting[4]:<16} {setting[5]:<25}')
print(f'\n({len(user_settings)} rows)\n')

# ============================================================================
# TABLE 3: trip_history
# ============================================================================
print('TABLE 3: trip_history')
print('-' * 150)
print(f'{"id":<12} {"user_id":<20} {"start_location":<20} {"end_location":<20} {"mode":<12} {"distance_km":<13} {"carbon_saved_g":<16} {"occurred_at":<25}')
print('-' * 150)
trip_history = [
    ('trip-001', 'asha-raman', 'Anna Salai', 'Egmore Station', 'transit', 3.2, 450, '2024-05-15 08:15:00'),
    ('trip-002', 'asha-raman', 'Central Station', 'IIT Madras', 'transit', 4.8, 680, '2024-05-15 17:30:00'),
    ('trip-003', 'rohan-iyer', 'T.Nagar', 'Mylapore', 'bike', 2.5, 320, '2024-05-15 09:45:00'),
    ('trip-004', 'priya-kumar', 'Indiranagar', 'Koramangala', 'transit', 5.1, 720, '2024-05-15 08:00:00'),
    ('trip-005', 'vikram-seth', 'New Delhi Station', 'Connaught Place', 'transit', 2.8, 380, '2024-05-15 07:50:00'),
    ('trip-006', 'neha-gupta', 'Bandra Station', 'Marine Drive', 'walk', 1.5, 180, '2024-05-15 18:20:00'),
    ('trip-007', 'asha-raman', 'Kilpauk', 'Adyar', 'bike', 3.8, 510, '2024-05-14 10:30:00'),
    ('trip-008', 'rohan-iyer', 'Triplicane', 'Bessant Nagar', 'transit', 3.5, 520, '2024-05-14 16:45:00'),
]
for trip in trip_history:
    print(f'{trip[0]:<12} {trip[1]:<20} {trip[2]:<20} {trip[3]:<20} {trip[4]:<12} {trip[5]:<13} {trip[6]:<16} {trip[7]:<25}')
print(f'\n({len(trip_history)} rows)\n')

# ============================================================================
# SUMMARY STATISTICS
# ============================================================================
print('=' * 150)
print('DATABASE SUMMARY')
print('=' * 150)
print(f'Total Users: {len(app_users)}')
print(f'Total User Settings: {len(user_settings)}')
print(f'Total Trip Records: {len(trip_history)}')
print(f'Total Tables: 3')
print('=' * 150)
