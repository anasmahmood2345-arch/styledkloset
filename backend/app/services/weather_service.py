
import requests


OPEN_METEO_URL = "https://api.open-meteo.com/v1/forecast"


def get_weather(latitude: float, longitude: float) -> dict:
    """
    Fetch current weather and hourly forecast from Open-Meteo.
    """

    params = {
        "latitude": latitude,
        "longitude": longitude,
        "current": [
            "temperature_2m",
            "relative_humidity_2m",
            "apparent_temperature",
            "is_day",
            "precipitation",
            "rain",
            "showers",
            "weather_code",
            "wind_speed_10m",
        ],
        "hourly": [
            "temperature_2m",
            "precipitation_probability",
            "precipitation",
            "relative_humidity_2m",
            "apparent_temperature",
            "wind_speed_10m",
        ],
        "forecast_days": 1,
        "timezone": "auto",
    }

    try:
        response = requests.get(
            OPEN_METEO_URL,
            params=params,
            timeout=15,
        )
        response.raise_for_status()
        data = response.json()

    except requests.RequestException as error:
        raise RuntimeError(
            f"Unable to retrieve weather data: {error}"
        ) from error

    current = data.get("current", {})
    hourly = data.get("hourly", {})

    return {
        "location": {
            "latitude": data.get("latitude"),
            "longitude": data.get("longitude"),
            "timezone": data.get("timezone"),
        },
        "current": {
            "time": current.get("time"),
            "temperature": current.get("temperature_2m"),
            "feels_like": current.get("apparent_temperature"),
            "humidity": current.get("relative_humidity_2m"),
            "is_day": current.get("is_day"),
            "precipitation": current.get("precipitation"),
            "rain": current.get("rain"),
            "showers": current.get("showers"),
            "weather_code": current.get("weather_code"),
            "wind_speed": current.get("wind_speed_10m"),
        },
        "hourly": hourly,
        "units": {
            "temperature": data.get("current_units", {}).get(
                "temperature_2m"
            ),
            "wind_speed": data.get("current_units", {}).get(
                "wind_speed_10m"
            ),
            "precipitation": data.get("current_units", {}).get(
                "precipitation"
            ),
        },
    }
