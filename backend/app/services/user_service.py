
from app.services.firebase_service import get_firestore_client


def get_user_preferences(uid: str) -> dict:
    """
    Retrieve the authenticated user's profile preferences
    from users/{uid} in Firestore.
    """

    db = get_firestore_client()

    user_document = (
        db.collection("users")
        .document(uid)
        .get()
    )

    if not user_document.exists:
        raise ValueError("User profile not found.")

    data = user_document.to_dict() or {}

    onboarding = data.get("onboarding", {})
    style_preferences = data.get("stylePreferences", {})

    if not isinstance(onboarding, dict):
        onboarding = {}

    if not isinstance(style_preferences, dict):
        style_preferences = {}

    # Match the preference merging order used by Flutter.
    preferences = {
        **onboarding,
        **style_preferences,
    }

    return {
        "uid": uid,
        "name": data.get("name"),
        "gender": preferences.get("gender"),
        "heightCm": preferences.get("heightCm"),
        "clothingSize": (
            preferences.get("clothingSize")
            or preferences.get("topSize")
        ),
        "topSize": preferences.get("topSize"),
        "bottomSize": preferences.get("bottomSize"),
        "preferredColors": preferences.get("preferredColors", []),
        "avoidedColors": preferences.get("avoidedColors", []),
        "clothingStyles": preferences.get("clothingStyles", []),
        "preferredFit": preferences.get("preferredFit"),
        "preferredFabrics": preferences.get("preferredFabrics", []),
        "preferredOccasions": preferences.get("preferredOccasions", []),
        "styleMood": preferences.get("styleMood"),
        "modestyPreference": preferences.get("modestyPreference"),
        "budgetRange": preferences.get("budgetRange"),
        "otherStyle": preferences.get("otherStyle"),
    }
