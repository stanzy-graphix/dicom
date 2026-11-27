# Orthanc image with our configuration baked in (no host bind mounts needed).
ARG ORTHANC_IMAGE_TAG=latest
FROM orthancteam/orthanc:${ORTHANC_IMAGE_TAG}
ARG CONFIG=config/orthanc.json
COPY ${CONFIG} /etc/orthanc/orthanc.json
