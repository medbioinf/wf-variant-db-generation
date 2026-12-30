# bpcsr2fasta and recover_metadata, built from the main branch.
# The version is the tool's own: `bpcsr2fasta --version`.
# Builder and runtime on the same Debian release, so the binaries find the glibc they
# were linked against.
FROM rust:1-bookworm AS builder
WORKDIR /app
RUN git clone --depth 1 https://github.com/Sengenhoff-tim/bpcsr2FASTA .
RUN cargo build --release --locked

FROM debian:bookworm-slim
WORKDIR /work
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates procps \
    && rm -rf /var/lib/apt/lists/*
COPY --from=builder /app/target/release/bpcsr2fasta /app/target/release/recover_metadata /usr/local/bin/
