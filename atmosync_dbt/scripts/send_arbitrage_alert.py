
import os
import yaml
import smtplib
from email.message import EmailMessage
from dotenv import load_dotenv
import snowflake.connector

# Load Gmail credentials
PROJECT_DIR = os.path.dirname(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
)
load_dotenv(os.path.join(PROJECT_DIR, ".env"))

GMAIL_ADDRESS = os.getenv("GMAIL_ADDRESS")
GMAIL_APP_PASSWORD = os.getenv("GMAIL_APP_PASSWORD", "").replace(" ", "")
ALERT_RECEIVER = os.getenv("ALERT_RECEIVER")

if not all([GMAIL_ADDRESS, GMAIL_APP_PASSWORD, ALERT_RECEIVER]):
    raise ValueError("Missing Gmail settings in the project .env file")

# Read existing dbt Snowflake configuration
profile_path = os.path.expanduser("~/.dbt/profiles.yml")

with open(profile_path, "r") as file:
    profiles = yaml.safe_load(file)

config = profiles["atmosync_dbt"]["outputs"]["dev"]

# Connect to Snowflake
connection = snowflake.connector.connect(
    account=config["account"],
    user=config["user"],
    password=config["password"],
    warehouse=config["warehouse"],
    database=config["database"],
    schema=config["schema"],
    role=config["role"]
)

try:
    cursor = connection.cursor()

    query = """
        SELECT
            ROUTE_DATE,
            ORIGIN,
            DESTINATION,
            COMMODITY,
            ORIGIN_PRICE,
            DESTINATION_PRICE,
            POTENTIAL_PRICE_DIFFERENCE,
            CURRENCY,
            CONTAINER_RISK_LEVEL
        FROM ATMOSYNC_DB.DBT_DEV.ARBITRAGE_ANALYSIS
        WHERE ARBITRAGE_STATUS = 'Positive Price Opportunity'
        ORDER BY POTENTIAL_PRICE_DIFFERENCE DESC
    """

    cursor.execute(query)
    opportunities = cursor.fetchall()

finally:
    cursor.close()
    connection.close()

# Do not send an email if there are no opportunities
if not opportunities:
    print("No positive price opportunities found. No email sent.")
    raise SystemExit(0)

# Build the email
message = EmailMessage()
message["Subject"] = (
    f"AtmoSync Alert: {len(opportunities)} Potential Opportunities Found"
)
message["From"] = GMAIL_ADDRESS
message["To"] = ALERT_RECEIVER

body = [
    "ATMOSYNC - ARBITRAGE OPPORTUNITY ALERT",
    "=" * 45,
    "",
    f"Potential opportunities detected: {len(opportunities)}",
    "",
    "The following routes have positive price differences:",
    ""
]

for row in opportunities:
    (
        route_date, origin, destination, commodity,
        origin_price, destination_price, difference,
        currency, risk
    ) = row

    body.extend([
        f"Commodity: {commodity}",
        f"Route: {origin} -> {destination}",
        f"Route date: {route_date}",
        f"Origin price: {origin_price} {currency}",
        f"Destination price: {destination_price} {currency}",
        f"Potential price difference: {difference} {currency}",
        f"Container risk: {risk}",
        "!" * 35 if risk == "Critical" else "-" * 35,
        ""
    ])

body.extend([
    "IMPORTANT:",
    "These figures represent potential gross price differences.",
    "Transport, handling, storage and other costs are not deducted.",
    "Critical-risk routes require additional review.",
    "",
    "Generated automatically by AtmoSync."
])

message.set_content("\n".join(body))

# Send email using Gmail SMTP
with smtplib.SMTP_SSL("smtp.gmail.com", 465) as smtp:
    smtp.login(GMAIL_ADDRESS, GMAIL_APP_PASSWORD)
    smtp.send_message(message)

print(f"SUCCESS: Alert email sent to {ALERT_RECEIVER}")
print(f"Opportunities included: {len(opportunities)}")


