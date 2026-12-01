# syntax=docker/dockerfile:1.7

# ==================================================
# STAGE 1 : ENVIRONNEMENT FLUTTER + ANDROID SDK
# ==================================================

FROM dart:3.7.0 AS flutter-base

ENV FLUTTER_VERSION=3.27.4
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64

ENV PATH="/root/flutter/bin:${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${PATH}"

ENV FLUTTER_SUPPRESS_ANALYTICS=true
ENV CI=true

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
    openjdk-17-jdk-headless \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 \
    --branch "${FLUTTER_VERSION}" \
    https://github.com/flutter/flutter.git \
    /root/flutter

RUN flutter config --no-analytics

RUN mkdir -p "${ANDROID_HOME}/cmdline-tools"

RUN cd /tmp && \
    curl -fSL \
    https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip \
    -o commandlinetools.zip && \
    unzip -q commandlinetools.zip -d /tmp/android-tools && \
    mv /tmp/android-tools/cmdline-tools \
       "${ANDROID_HOME}/cmdline-tools/latest" && \
    rm -rf /tmp/android-tools /tmp/commandlinetools.zip

RUN yes | sdkmanager \
    --sdk_root="${ANDROID_HOME}" \
    --licenses

RUN sdkmanager \
    --sdk_root="${ANDROID_HOME}" \
    "cmdline-tools;latest" \
    "platform-tools" \
    "platforms;android-34" \
    "build-tools;34.0.0"

RUN flutter precache --android --web

RUN flutter --version && \
    dart --version && \
    java -version


# ==================================================
# STAGE 2 : PRÉPARATION DU PROJET
# ==================================================

FROM flutter-base AS project-base

WORKDIR /app

COPY pubspec.yaml pubspec.lock ./

RUN --mount=type=cache,id=flutter-pub,target=/root/.pub-cache,sharing=locked \
    flutter pub get

COPY . .

RUN test -f android/app/build.gradle || \
    test -f android/app/build.gradle.kts

RUN test -f android/app/src/main/AndroidManifest.xml

RUN sed -n 's/^version:[[:space:]]*//p' pubspec.yaml \
    | head -1 \
    | tr -d '[:space:]' \
    > /app_version.txt

RUN test -s /app_version.txt


# ==================================================
# STAGE 3 : COMPILATION WEB
# ==================================================

FROM project-base AS web-builder

RUN --mount=type=cache,id=flutter-pub,target=/root/.pub-cache,sharing=locked \
    flutter build web \
    --release \
    --no-pub \
    --base-href=/app/


# ==================================================
# STAGE 4 : COMPILATION ANDROID
# ==================================================

FROM project-base AS android-builder

RUN --mount=type=cache,id=flutter-pub,target=/root/.pub-cache,sharing=locked \
    --mount=type=cache,id=gradle-cache,target=/root/.gradle,sharing=locked \
    flutter build apk \
    --release \
    --no-pub

RUN echo "===== PLUGINS FLUTTER =====" && \
    cat /app/.flutter-plugins-dependencies

RUN echo "===== FILE SAVER ANDROID =====" && \
    grep -Rni "file_saver" \
      /app/android \
      /app/build \
      /app/.dart_tool \
      2>/dev/null | head -100

# ==================================================
# STAGE 5 : PRODUCTION NGINX
# ==================================================

FROM nginx:alpine AS production

RUN rm -rf /usr/share/nginx/html/* && \
    mkdir -p /usr/share/nginx/html/download

COPY --from=project-base /app_version.txt /tmp/app_version.txt

COPY static/index.html /tmp/landing/index.html

RUN sed -i \
    -e "s|__APP_VERSION__|$(cat /tmp/app_version.txt)|g" \
    -e "s|__APP_NAME__|Graines de Liberté - Hadoù ar Frankiz Ventes|g" \
    /tmp/landing/index.html && \
    cp /tmp/landing/index.html /usr/share/nginx/html/index.html

COPY --from=web-builder \
    /app/build/web \
    /usr/share/nginx/html/app

COPY --from=android-builder \
    /app/build/app/outputs/flutter-apk/app-release.apk \
    /tmp/app-release.apk

RUN mv /tmp/app-release.apk \
    /usr/share/nginx/html/download/gdlhaf-v$(cat /tmp/app_version.txt).apk

COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
