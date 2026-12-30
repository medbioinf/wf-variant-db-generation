#!/usr/bin/env bash
# Builds the two local images the pipeline uses, from the main branch of each tool.
set -euo pipefail

build_bpcsr2fasta() {
    docker build --no-cache \
        -f bin/Docker/bpcsr2fasta.Dockerfile \
        -t bpcsr2fasta:dev \
        bin/Docker
}

build_variants2uniprot() {
    docker build --no-cache \
        -f bin/Docker/variants2uniprot.Dockerfile \
        -t variants2uniprot:dev \
        bin/Docker
}

case "${1:-all}" in
    bpcsr2fasta)      build_bpcsr2fasta ;;
    variants2uniprot) build_variants2uniprot ;;
    all)              build_bpcsr2fasta && build_variants2uniprot ;;
    *)                echo "Usage: $0 [bpcsr2fasta|variants2uniprot|all]" && exit 1 ;;
esac
