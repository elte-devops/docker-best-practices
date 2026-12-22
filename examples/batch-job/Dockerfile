FROM alpine:3.23
RUN apk upgrade --no-cache && apk add --no-cache imagemagick
WORKDIR /work
ENTRYPOINT ["magick"]
CMD ["/input.ppm", "-scale", "240x240", "output.png"]
