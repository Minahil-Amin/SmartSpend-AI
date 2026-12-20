"""Creates the training dataset: expense text -> category."""
import csv
import random

random.seed(42)  # same "random" data every time we run

# Local merchants and keywords for each category
MERCHANTS = {
    "Food": [
        "KFC", "McDonald's", "Foodpanda", "Cheezious", "Pizza Hut",
        "Domino's", "Savour Foods", "Hardee's", "Subway", "Burger Lab",
        "Kababjees", "OPTP", "Gloria Jeans", "Tea Stall", "Bundu Khan",
        "Monal", "Bakery", "Chai Wala", "Butt Karahi", "Biryani Centre",
    ],
    "Transport": [
        "Careem", "Uber", "inDrive", "Bykea", "Yango",
        "PSO Petrol", "Shell Fuel", "Total Parco", "Metro Bus",
        "Daewoo Express", "Faisal Movers", "Orange Line", "Parking Fee",
        "Motorway Toll", "Rickshaw", "Qingqi", "PIA", "Airblue",
        "Railway Ticket", "Car Wash",
    ],
    "Shopping": [
        "Daraz", "Khaadi", "Gul Ahmed", "Sapphire", "Outfitters",
        "Bata", "Servis", "Ideas", "Alkaram", "Limelight",
        "Breakout", "Junaid Jamshed", "Imtiaz Super Market", "Carrefour",
        "Al-Fatah", "Metro Cash and Carry", "Chase Up", "Hyperstar",
        "Naheed", "Sweater",
    ],
    "Bills": [
        "K-Electric", "LESCO", "IESCO", "PTCL", "Sui Gas",
        "SNGPL", "Jazz Load", "Zong Package", "Telenor Bundle",
        "Ufone Recharge", "Nayatel", "StormFiber", "Water Bill", "WAPDA",
        "House Rent", "Internet Bill", "Electricity Bill", "Gas Bill",
        "Mobile Package", "Maintenance Fee",
    ],
    "Health": [
        "Dawaai", "Shaheen Chemist", "D. Watson", "Fazal Din Pharma",
        "Clinitech", "Chughtai Lab", "Excel Lab", "Shaukat Khanum",
        "Aga Khan Hospital", "Doctor Fee", "Dentist", "Pharmacy",
        "Medicine", "Eye Clinic", "Gym Membership", "Physiotherapy",
        "Lab Test", "Vitamins", "Panadol", "Hospital",
    ],
    "Education": [
        "University Fee", "COMSATS Fee", "Academy", "Tuition", "Books",
        "Udemy", "Coursera", "Stationery", "Paramount Books",
        "Liberty Books", "Exam Fee", "Notes Printing", "Photocopy",
        "School Fee", "Course", "Library", "Training", "Workshop",
        "Registration Fee", "Online Course",
    ],
    "Entertainment": [
        "Cinepax", "Nueplex", "Cinestar", "Universal Cinemas",
        "Steam Games", "PlayStation Store", "PUBG UC", "Free Fire Diamonds",
        "Netflix", "Spotify", "YouTube Premium", "Bowling", "Arcade",
        "Joyland", "Sindbad", "Concert Ticket", "Theme Park",
        "Snooker Club", "Go Karting", "Escape Room",
    ],
    "Other": [
        "Gift", "Donation", "Charity", "Wedding Gift", "Eidi",
        "Salon", "Barber", "Laundry", "Dry Cleaner", "Tailor",
        "TCS Courier", "Leopards Courier", "Pet Food", "Plumber",
        "Electrician", "Bank Fee", "ATM Fee", "Misc", "Friend Loan",
        "Cash Withdrawal",
    ],
}

# Different ways people write the same expense
TEMPLATES = [
    "{m}",
    "{m} payment",
    "Paid at {m}",
    "{m} order",
    "{m} purchase",
    "bought from {m}",
    "{m} transaction",
]

rows = []
for category, merchants in MERCHANTS.items():
    for m in merchants:
        for template in random.sample(TEMPLATES, 3):
            text = template.format(m=m)
            if random.random() < 0.3:
                text = text.lower()  # people often type in lowercase
            rows.append((text, category))

random.shuffle(rows)

with open("data.csv", "w", newline="", encoding="utf-8") as f:
    writer = csv.writer(f)
    writer.writerow(["text", "category"])
    writer.writerows(rows)

print(f"Saved {len(rows)} rows to data.csv")