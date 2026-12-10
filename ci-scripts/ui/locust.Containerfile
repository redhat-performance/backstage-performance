FROM registry.access.redhat.com/ubi9/python-312:latest

USER root

ARG CFT_VERSION=159.0.8154.59
ARG CFT_BASE=https://storage.googleapis.com/chrome-for-testing-public
ARG LOCUST_VERSION=
ARG SELENIUM_VERSION=4.55.0
ARG TARGETARCH

RUN dnf install -y --nodocs \
  alsa-lib atk at-spi2-atk at-spi2-core cups-libs dbus-libs gtk3 libdrm \
  libX11 libXcomposite libXdamage libXext libXfixes libXrandr libxcb libxkbcommon \
  libxshmfence libXtst mesa-libgbm nss nspr \
  fontconfig dejavu-sans-fonts \
  unzip \
  && dnf clean all \
  && rm -rf /var/cache/dnf /var/lib/dnf/repos

RUN set -eux; \
  arch="${TARGETARCH:-$(uname -m)}"; \
  case "${arch}" in \
    amd64|x86_64) platform=linux64 ;; \
    arm64|aarch64) platform=linux-arm64 ;; \
    *) echo "unsupported architecture: ${arch}" >&2; exit 1 ;; \
  esac; \
  curl -fsSL "${CFT_BASE}/${CFT_VERSION}/${platform}/chrome-${platform}.zip" -o /tmp/chrome.zip; \
  curl -fsSL "${CFT_BASE}/${CFT_VERSION}/${platform}/chromedriver-${platform}.zip" -o /tmp/driver.zip; \
  unzip -q /tmp/chrome.zip -d /opt/; \
  unzip -q /tmp/driver.zip -d /opt/; \
  rm -f /tmp/chrome.zip /tmp/driver.zip; \
  chmod -R a+rx "/opt/chrome-${platform}" "/opt/chromedriver-${platform}"; \
  ln -sf "/opt/chrome-${platform}/chrome" /usr/local/bin/chromium; \
  ln -sf "/opt/chromedriver-${platform}/chromedriver" /usr/local/bin/chromedriver; \
  chromium --version; \
  chromedriver --version

RUN python3 -m pip install --no-cache-dir --upgrade pip \
  && if [ -z "${LOCUST_VERSION}" ]; then \
       python3 -m pip install --upgrade --no-cache-dir locust "selenium==${SELENIUM_VERSION}"; \
     else \
       python3 -m pip install --no-cache-dir "locust==${LOCUST_VERSION}" "selenium==${SELENIUM_VERSION}"; \
     fi

ENV CHROME_BIN=/usr/local/bin/chromium \
  CHROMEDRIVER_PATH=/usr/local/bin/chromedriver \
  CHROME_SINGLE_PROCESS=0

USER 1001

WORKDIR /opt/app-root/src

EXPOSE 8089 5557

ENTRYPOINT ["locust"]
