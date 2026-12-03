"""Central registration for the IrisLab HTTP middleware."""

import os

from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from slowapi.middleware import SlowAPIMiddleware
from slowapi.util import get_remote_address

from .jwt_middleware import jwt_auth_middleware
from .metrics_middleware import metrics_middleware
from .security_middleware import create_moderation_guard, security_middleware

# =========================================
# Configure FastAPI middleware for rate limiting, authentication, moderation, and metrics.

def _configure_ratelimit_middleware(app) -> None:
    """
    Configure the FastAPI application with rate limiting middleware.

    :param app: The FastAPI application instance to configure rate limiting for.
    """

    # Apply a per-IP default limit to every route using SlowAPI's memory storage.
    app.state.limiter = Limiter(
        key_func=get_remote_address,
        default_limits=[os.getenv("IRISLAB_API_RATE_LIMIT", "100/minute")],
    )
    app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)
    app.add_middleware(SlowAPIMiddleware)


def configure_middleware(app) -> None:
    """
    Configure the FastAPI application with rate limiting, security, and metrics middleware.

    :param app: The FastAPI application instance to configure middleware for.
    """

    # Create and assign the image moderation guard to the application state.
    app.state.moderation_guard = create_moderation_guard()

    _configure_ratelimit_middleware(app)

    # Authentication runs before moderation so unauthenticated uploads are not inspected.
    app.middleware("http")(security_middleware)
    app.middleware("http")(jwt_auth_middleware)
    app.middleware("http")(metrics_middleware)


