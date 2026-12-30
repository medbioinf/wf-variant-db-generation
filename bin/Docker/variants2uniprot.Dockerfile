# variants2uniprot, built from the main branch.
# The version is the tool's own: `variants2uniprot --version`.
# Builder and runtime on the same Debian release, so the binary finds the glibc it was
# linked against.
FROM rust:1-bookworm AS builder
WORKDIR /app
RUN git clone --depth 1 https://github.com/Sengenhoff-tim/variants2uniprot .
RUN cargo build --release --locked

FROM debian:bookworm-slim
WORKDIR /work
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates procps \
    && rm -rf /var/lib/apt/lists/*
COPY --from=builder /app/target/release/variants2uniprot /usr/local/bin/
