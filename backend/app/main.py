
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routes.weather import router as weather_router
from app.routes.recommendations import router as recommendations_router


app = FastAPI(
    title="StyledKloset AI Backend",
    description="Weather and AI fashion recommendation services",
    version="1.0.0",
)

# Allow Flutter Web running locally in Chrome.
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(weather_router)
app.include_router(recommendations_router)


@app.get("/")
def home():
    return {
        "message": "StyledKloset AI Backend is running",
        "status": "success",
    }
