# The smoke stage of each target of docker-bake.hcl. The build argument <TARGET>_IMAGE holds the tag of
# the image that the bake step loaded. The default scratch lets a build of one stage ignore the other
# argument. Each stage copies the file of its image and checks it.
ARG ALPHA_IMAGE=scratch
ARG BETA_APP_IMAGE=scratch

FROM ${ALPHA_IMAGE} AS alpha-image
FROM ${BETA_APP_IMAGE} AS beta-app-image

FROM alpine:3.23@sha256:469c9ea410b9215eaee7976ba6c0639039b444be8e5d638f7abbada189971eb2 AS alpha-smoke
COPY --from=alpha-image /hello.txt /hello.txt
RUN grep -q '^hello$' /hello.txt

FROM alpine:3.23@sha256:469c9ea410b9215eaee7976ba6c0639039b444be8e5d638f7abbada189971eb2 AS beta-app-smoke
COPY --from=beta-app-image /hello.txt /hello.txt
RUN grep -q '^hello$' /hello.txt
