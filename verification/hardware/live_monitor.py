import serial
import csv
import matplotlib.pyplot as plt
from collections import deque#using a deque to store the last 150 data points for plotting
from datetime import datetime
from pathlib import Path

PORT = "/dev/cu.usbserial-0001"  # Replace with your port
BAUD = 115200

ser = serial.Serial(PORT, BAUD, timeout=3)

Path("data").mkdir(exist_ok=True)

filename = datetime.now().strftime("data/hvac_%Y%m%d_%H%M%S.csv")

time_data = deque(maxlen=150)
temperature = deque(maxlen=150)
humidity = deque(maxlen=150)

plt.ion()
fig, (ax1, ax2) = plt.subplots(2, 1, figsize=(11, 7))

try:
    with open(filename, "w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["Time_s", "Temperature_C", "Humidity_RH"])

        while plt.fignum_exists(fig.number):
            line = ser.readline().decode(errors="ignore").strip()

            try:
                timestamp, temp, hum = map(float, line.split(","))
            except ValueError:
                plt.pause(0.05)
                continue

            t = timestamp / 1000

            time_data.append(t)
            temperature.append(temp)
            humidity.append(hum)

            writer.writerow([t, temp, hum])
            file.flush()

            print(f"{t:.1f}s | {temp:.2f}°C | {hum:.2f}%")

            ax1.clear()
            ax2.clear()

            ax1.plot(time_data, temperature, color="red",
                    label="Measured temperature")
           # ax1.axhline(21, color="green", linestyle="--",
                       # label="Desired temperature")
            ax1.axhline(23, color="orange", linestyle=":")
            ax1.axhline(19, color="orange", linestyle=":")
            ax1.set_ylabel("Temperature (°C)")
            ax1.set_title("HVAC Temperature Monitoring")
            ax1.legend()
            ax1.grid(True)

            ax2.plot(time_data, humidity, color="blue")
            ax2.set_ylabel("Relative humidity (%)")
            ax2.set_xlabel("Time (seconds)")
            ax2.set_title("Humidity Monitoring")
            ax2.grid(True)

            plt.tight_layout()
            plt.pause(0.05)

except KeyboardInterrupt:
    print("Monitoring stopped.")

finally:
    ser.close()
    plt.close()