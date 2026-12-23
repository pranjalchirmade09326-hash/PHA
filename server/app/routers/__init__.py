"""BFF API routers."""
from fastapi import APIRouter

from .auth import router as auth_router
from .care import router as care_router
from .chat import router as chat_router
from .clinical import router as clinical_router
from .devices import router as devices_router
from .manager import router as manager_router
from .records import router as records_router
from .video import router as video_router

v1_router = APIRouter(prefix="/v1")
v1_router.include_router(auth_router)
v1_router.include_router(records_router)
v1_router.include_router(chat_router)
v1_router.include_router(care_router)
v1_router.include_router(devices_router)
v1_router.include_router(manager_router)
v1_router.include_router(video_router)
v1_router.include_router(clinical_router)
