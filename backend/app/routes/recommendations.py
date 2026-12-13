
from fastapi import APIRouter, HTTPException, Header

from firebase_admin import auth

from app.services.recommendation_service import get_dataset_summary
from app.services.firebase_service import verify_firebase_token
from app.services.user_service import get_user_preferences


router = APIRouter(
    prefix="/recommendations",
    tags=["AI Fashion Recommendations"],
)


def get_authenticated_user(authorization: str | None):
    """
    Verify the Firebase ID token sent by Flutter.
    """

    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(
            status_code=401,
            detail="Authentication token is required.",
        )

    token = authorization.split(" ", 1)[1].strip()

    if not token:
        raise HTTPException(
            status_code=401,
            detail="Authentication token is empty.",
        )

    try:
        return verify_firebase_token(token)

    except auth.InvalidIdTokenError:
        raise HTTPException(
            status_code=401,
            detail="Invalid authentication token.",
        )

    except auth.ExpiredIdTokenError:
        raise HTTPException(
            status_code=401,
            detail="Authentication token has expired.",
        )

    except Exception:
        raise HTTPException(
            status_code=401,
            detail="Authentication failed.",
        )


@router.get("/health")
def recommendation_health():
    return {
        "status": "success",
        "message": "Fashion recommendation service is ready",
    }


@router.get("/dataset-summary")
def dataset_summary():
    try:
        return {
            "status": "success",
            "dataset": get_dataset_summary(),
        }

    except Exception as error:
        raise HTTPException(
            status_code=500,
            detail=str(error),
        )


@router.get("/my-preferences")
def my_preferences(
    authorization: str | None = Header(default=None),
):
    decoded_token = get_authenticated_user(authorization)

    uid = decoded_token.get("uid")

    if not uid:
        raise HTTPException(
            status_code=401,
            detail="User identity could not be verified.",
        )

    try:
        preferences = get_user_preferences(uid)

        return {
            "status": "success",
            "preferences": preferences,
        }

    except ValueError as error:
        raise HTTPException(
            status_code=404,
            detail=str(error),
        )

    except Exception:
        raise HTTPException(
            status_code=500,
            detail="Unable to retrieve user preferences.",
        )
