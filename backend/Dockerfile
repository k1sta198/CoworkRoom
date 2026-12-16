FROM dart:stable AS build
WORKDIR /app
COPY pubspec.yaml ./
RUN dart pub get
COPY bin/ bin/
RUN dart compile exe bin/server.dart -o /app/server
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/server /usr/local/bin/server
USER 10001
EXPOSE 8081
CMD ["/usr/local/bin/server"]
