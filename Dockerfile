FROM node:26-alpine AS web-build

WORKDIR /src

# Node 25+ no longer ships corepack; keep in sync with web/package.json packageManager.
RUN npm install -g pnpm@12.29.0

COPY web/package.json web/pnpm-lock.yaml web/pnpm-workspace.yaml ./web/
WORKDIR /src/web
RUN pnpm install --frozen-lockfile

WORKDIR /src
COPY web ./web
COPY internal/frontend ./internal/frontend
RUN pnpm --dir web build

FROM golang:1.27.5-alpine AS go-build

WORKDIR /src

RUN apk add --no-cache ca-certificates

COPY go.mod go.sum ./
RUN go mod download

COPY cmd ./cmd
COPY internal ./internal
COPY tools ./tools
COPY --from=web-build /src/internal/frontend/dist ./internal/frontend/dist

RUN CGO_ENABLED=0 GOOS=linux go build -o /out/tailor ./cmd/tailor

FROM alpine:3.25

RUN apk add --no-cache ca-certificates

COPY --from=go-build /out/tailor /usr/local/bin/tailor

EXPOSE 8080
ENV TAILOR_ADDR=:8080
ENV TAILOR_TAILSCALE_MODE=auto

ENTRYPOINT ["/usr/local/bin/tailor"]
