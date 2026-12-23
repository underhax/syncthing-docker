FROM syncthing/syncthing:2.2.0@sha256:49a99e4b6c1304ecd7b726a0fc04c6481a51aa47b5b1cecfb7b595f2ef4f9078 AS donor

FROM golang:1.27.5-alpine3.25@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS go-builder

WORKDIR /build

COPY go.mod ./
COPY probe/ ./probe/

RUN mkdir -p /out/var/syncthing/config /out/data /out/tmp /out/etc/ssl/certs && \
    chmod 0755 /out/var /out/var/syncthing /out/etc /out/etc/ssl /out/etc/ssl/certs && \
    chmod 0700 /out/var/syncthing/config /out/data && \
    chmod 1777 /out/tmp && \
    cp /etc/ssl/certs/ca-certificates.crt /out/etc/ssl/certs/ca-certificates.crt && \
    chmod 0444 /out/etc/ssl/certs/ca-certificates.crt && \
    CGO_ENABLED=0 go build -ldflags="-s -w" -trimpath -o /out/probe ./probe

FROM scratch

ENV HOME=/var/syncthing \
    STGUIADDRESS=0.0.0.0:8384 \
    STHOMEDIR=/var/syncthing/config \
    STNOUPGRADE=1

COPY --from=go-builder /out/etc /etc
COPY --from=go-builder /out/var /var
COPY --from=go-builder /out/data /data
COPY --from=go-builder /out/tmp /tmp
COPY --from=donor --chmod=0555 /bin/syncthing /usr/local/bin/syncthing
COPY --from=go-builder --chmod=0555 /out/probe /usr/local/bin/probe

ENTRYPOINT ["/usr/local/bin/syncthing"]
