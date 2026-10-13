FROM quay.io/keycloak/keycloak:26.8.0

LABEL org.opencontainers.image.title="IT610 Keycloak IAM"
LABEL org.opencontainers.image.authors="Muhammed Baran Boybey"
LABEL org.opencontainers.image.description="Single-container IAM lab for IT610"

CMD ["start-dev"]
