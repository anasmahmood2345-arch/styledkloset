
import firebase_admin
from firebase_admin import credentials, firestore, auth


def initialize_firebase():
    """
    Initialize Firebase Admin SDK once.
    Uses GOOGLE_APPLICATION_CREDENTIALS.
    """
    if not firebase_admin._apps:
        firebase_admin.initialize_app(
            credentials.ApplicationDefault()
        )


def get_firestore_client():
    initialize_firebase()
    return firestore.client()


def verify_firebase_token(id_token: str):
    """
    Verify the Firebase ID token received from Flutter.
    Returns decoded user information if valid.
    """
    initialize_firebase()
    return auth.verify_id_token(id_token)
