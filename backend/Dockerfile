# Easy Farm backend: one small container (Cloud Run or any Docker host).
# Build from the repository root so the app's assets/data can seed content:
#   docker build -f backend/Dockerfile -t easy-farm-backend .
FROM dart:stable AS build
WORKDIR /app
COPY backend/pubspec.* ./
RUN dart pub get
COPY backend/ ./
RUN dart pub get --offline && dart compile exe bin/server.dart -o /app/server

FROM debian:stable-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/server /app/server
COPY assets/data /app/seed
ENV SEED_CONTENT_DIR=/app/seed DATA_DIR=/data PORT=8080
EXPOSE 8080
CMD ["/app/server"]
