FROM alpine:3.23
# The extras package includes the small BusyBox HTTP server.
RUN apk upgrade --no-cache && apk add --no-cache busybox-extras
USER 1000:1000
CMD ["httpd", "-f", "-p", "8080", "-h", "/site"]
