ARG NODE_BASE=docker.io/library/node:22-alpine
FROM ${NODE_BASE}
WORKDIR /app
ARG READY=yes
ARG REVISION=unknown
LABEL org.opencontainers.image.revision="${REVISION}"
RUN case "$READY" in yes|no) printf '%s\n' "$READY" > ready.txt ;; *) exit 2 ;; esac
COPY app/server.mjs .
USER 10001
EXPOSE 8080
ENTRYPOINT ["node", "/app/server.mjs"]
