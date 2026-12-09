FROM rust:1-bookworm AS builder
WORKDIR /app
COPY Cargo.toml Cargo.lock* ./
COPY src ./src
RUN cargo build --release

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y ca-certificates libsqlite3-0 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=builder /app/target/release/flowboards-api /usr/local/bin/flowboards-api
RUN mkdir -p /data
ENV PORT=3000
ENV DATABASE_URL=sqlite:/data/flowboards.db?mode=rwc
EXPOSE 3000
CMD ["flowboards-api"]
