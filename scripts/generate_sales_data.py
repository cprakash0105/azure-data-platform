"""
Generate sample retail sales data for the Azure Data Platform project.
Outputs CSV and JSON files to simulate different source formats.
Run: python generate_sales_data.py
"""
import csv
import json
import random
from datetime import datetime, timedelta

PRODUCTS = [
    {"id": "P001", "name": "Wireless Headphones", "category": "Electronics", "price": 79.99},
    {"id": "P002", "name": "Running Shoes", "category": "Sports", "price": 129.99},
    {"id": "P003", "name": "Coffee Maker", "category": "Home", "price": 49.99},
    {"id": "P004", "name": "Yoga Mat", "category": "Sports", "price": 29.99},
    {"id": "P005", "name": "Laptop Stand", "category": "Electronics", "price": 45.00},
    {"id": "P006", "name": "Water Bottle", "category": "Sports", "price": 15.99},
    {"id": "P007", "name": "Desk Lamp", "category": "Home", "price": 34.99},
    {"id": "P008", "name": "Bluetooth Speaker", "category": "Electronics", "price": 59.99},
    {"id": "P009", "name": "Backpack", "category": "Accessories", "price": 69.99},
    {"id": "P010", "name": "Sunglasses", "category": "Accessories", "price": 24.99},
]

REGIONS = ["UK-South", "UK-North", "EU-West", "US-East", "APAC"]
CHANNELS = ["online", "in-store", "marketplace"]


def generate_orders(num_orders=5000):
    orders = []
    start_date = datetime(2024, 1, 1)

    for i in range(1, num_orders + 1):
        product = random.choice(PRODUCTS)
        qty = random.randint(1, 5)
        order_date = start_date + timedelta(
            days=random.randint(0, 180),
            hours=random.randint(0, 23),
            minutes=random.randint(0, 59),
        )
        orders.append({
            "order_id": f"ORD-{i:06d}",
            "order_date": order_date.isoformat(),
            "customer_id": f"CUST-{random.randint(1, 500):04d}",
            "product_id": product["id"],
            "product_name": product["name"],
            "category": product["category"],
            "quantity": qty,
            "unit_price": product["price"],
            "total_amount": round(product["price"] * qty, 2),
            "region": random.choice(REGIONS),
            "channel": random.choice(CHANNELS),
        })
    return orders


def main():
    orders = generate_orders()

    # CSV output (typical batch file landing)
    with open("../data/sales_orders.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=orders[0].keys())
        writer.writeheader()
        writer.writerows(orders)

    # JSON Lines output (simulates API/event dump)
    with open("../data/sales_orders.jsonl", "w", encoding="utf-8") as f:
        for order in orders:
            f.write(json.dumps(order) + "\n")

    print(f"Generated {len(orders)} orders -> data/sales_orders.csv & data/sales_orders.jsonl")


if __name__ == "__main__":
    main()
