
# Construction de MinIO depuis son code source officiel
FROM golang:1.25-bookworm AS builder

RUN CGO_ENABLED=0 go install github.com/minio/minio@latest

# Image finale
FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /go/bin/minio /usr/local/bin/minio

EXPOSE 9000 9001

ENTRYPOINT ["minio"]
CMD ["server", "/data", "--console-address", ":9001"]
