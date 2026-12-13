FROM mcr.microsoft.com/dotnet/sdk:10.0 AS dotnet-sdk
FROM dart:3.14.3 AS dart-sdk
FROM mcr.microsoft.com/dotnet/runtime-deps:8.0-jammy

ARG DEBIAN_FRONTEND=noninteractive
ARG JULIA_VERSION=1.11.6
ARG ZIG_VERSION=0.16.0
ARG NODE_VERSION=22.16.0
ARG SCALA_CLI_VERSION=1.8.1
ARG NIM_VERSION=2.2.4
ARG CRYSTAL_VERSION=1.16.3-1
ARG SWIFT_VERSION=6.0.3
ARG ODIN_VERSION=dev-2026-12

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV PATH="/opt/node/bin:/opt/julia/bin:/opt/zig:/opt/vlang:/opt/nim/bin:/opt/crystal/bin:/opt/swift/usr/bin:/opt/odin:/usr/share/dotnet:${PATH}" \
    DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    COURSIER_REPOSITORIES=https://repo.maven.apache.org/maven2 \
    CARGO_REGISTRIES_CRATES_IO_PROTOCOL=sparse

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        build-essential ca-certificates cargo curl fp-compiler gfortran ghc git \
        gnat-12 golang-go ldc libcurl4 libedit2 libevent-dev libgc-dev libgmp-dev \
        libncurses-dev libpcre3-dev libsqlite3-0 libxml2-dev libyaml-dev \
        lua5.4 openjdk-11-jdk-headless php-cli php-opcache pkg-config python3 ruby zlib1g-dev && \
    for command in gnatmake gnatbind gnatlink gnatls; do \
        ln -s "/usr/bin/${command}-12" "/usr/local/bin/${command}"; \
    done && \
    rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/{node,julia,zig,nim,crystal,swift,odin} && \
    curl -fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" \
        | tar -xJ -C /opt/node --strip-components=1 && \
    npm install -g typescript@5.9.3

RUN curl -fsSL "https://julialang-s3.julialang.org/bin/linux/x64/${JULIA_VERSION%.*}/julia-${JULIA_VERSION}-linux-x86_64.tar.gz" \
        | tar -xz -C /opt/julia --strip-components=1 && \
    curl -fsSL "https://ziglang.org/download/${ZIG_VERSION}/zig-x86_64-linux-${ZIG_VERSION}.tar.xz" \
        | tar -xJ -C /opt/zig --strip-components=1 && \
    curl -fsSL "https://nim-lang.org/download/nim-${NIM_VERSION}-linux_x64.tar.xz" \
        | tar -xJ -C /opt/nim --strip-components=1

RUN curl -fsSL "https://github.com/VirtusLab/scala-cli/releases/download/v${SCALA_CLI_VERSION}/scala-cli-x86_64-pc-linux.gz" \
        | gzip -dc > /opt/scala-cli && chmod +x /opt/scala-cli && \
    ln -s /opt/scala-cli /usr/local/bin/scala &&\
    curl -fsSL "https://github.com/crystal-lang/crystal/releases/download/${CRYSTAL_VERSION%-*}/crystal-${CRYSTAL_VERSION}-linux-x86_64-bundled.tar.gz" \
        | tar -xz -C /opt/crystal --strip-components=1 && \
    git clone --depth 1 https://github.com/vlang/v /opt/vlang && make -C /opt/vlang

RUN curl -fsSL "https://download.swift.org/swift-${SWIFT_VERSION}-release/ubuntu2204/swift-${SWIFT_VERSION}-RELEASE/swift-${SWIFT_VERSION}-RELEASE-ubuntu22.04.tar.gz" \
        | tar -xz -C /opt/swift --strip-components=1 && \
    curl -fsSL "https://github.com/odin-lang/Odin/releases/download/${ODIN_VERSION}/odin-linux-amd64-${ODIN_VERSION}.tar.gz" \
        | tar -xz -C /opt/odin --strip-components=1

ARG JRUBY_VERSION=9.4.16.1
ARG KOTLIN_VERSION=2.2.21
ENV PATH="/opt/kotlin-native/bin:/opt/kotlinc/bin:${PATH}"

RUN mkdir -p /opt/kotlin-native && \
    curl -fsSL "https://repo.maven.apache.org/maven2/org/jruby/jruby-complete/${JRUBY_VERSION}/jruby-complete-${JRUBY_VERSION}.jar" \
        -o /opt/jruby-complete.jar && \
    printf '%s\n' '#!/bin/sh' 'exec java -jar /opt/jruby-complete.jar "$@"' > /usr/local/bin/jruby && \
    chmod +x /usr/local/bin/jruby && \
    curl -fsSL "https://repo.maven.apache.org/maven2/org/jetbrains/kotlin/kotlin-native-prebuilt/${KOTLIN_VERSION}/kotlin-native-prebuilt-${KOTLIN_VERSION}-linux-x86_64.tar.gz" \
        | tar -xz -C /opt/kotlin-native --strip-components=1

ARG LUAJIT_COMMIT=b82d612fe6d4d9901e63cb9fb9d7ddd201b03180

# Jammy's LuaJIT package crashes when tracing this renderer.
RUN mkdir /tmp/luajit && \
    curl -fsSL "https://codeload.github.com/LuaJIT/LuaJIT/tar.gz/${LUAJIT_COMMIT}" \
        | tar -xz -C /tmp/luajit --strip-components=1 && \
    make -C /tmp/luajit -j2 && make -C /tmp/luajit install && \
    rm -rf /tmp/luajit

RUN curl -fsSL "https://github.com/JetBrains/kotlin/releases/download/v${KOTLIN_VERSION}/kotlin-compiler-${KOTLIN_VERSION}.zip" \
        -o /tmp/kotlinc.zip && \
    (cd /opt && jar xf /tmp/kotlinc.zip) && \
    chmod +x /opt/kotlinc/bin/kotlinc && \
    rm /tmp/kotlinc.zip

WORKDIR /src
COPY --from=dotnet-sdk /usr/share/dotnet /usr/share/dotnet
COPY . .

# The Crystal bundle retains its release directory under /opt/crystal.
ENV PATH="/opt/crystal/crystal-${CRYSTAL_VERSION}/bin:${PATH}"

RUN dotnet build tools/Tools.csproj && \
    kotlinc-native kotlin/Renderer.kt kotlin-native/RayTracer.kt -opt -o /tmp/kotlin-raytracer && rm /tmp/kotlin-raytracer.kexe

ARG FREEBASIC_VERSION=1.10.1
RUN mkdir -p /tmp/freebasic /usr/local/include/freebasic /usr/local/lib/freebasic && \
    curl -fsSL "https://github.com/freebasic/fbc/releases/download/${FREEBASIC_VERSION}/FreeBASIC-${FREEBASIC_VERSION}-source-bootstrap.tar.xz" \
        | tar -xJ -C /tmp/freebasic --strip-components=1 && \
    make -C /tmp/freebasic -j4 bootstrap-minimal && \
    install -m 755 /tmp/freebasic/bin/fbc /usr/local/bin/fbc && \
    cp -a /tmp/freebasic/inc/. /usr/local/include/freebasic/ && \
    cp -a /tmp/freebasic/lib/freebasic/. /usr/local/lib/freebasic/ && \
    rm -rf /tmp/freebasic

COPY --from=dart-sdk /usr/lib/dart /usr/lib/dart
ENV PATH="/usr/lib/dart/bin:${PATH}"

RUN sed 's|http://|https://|g' /etc/apt/sources.list > /tmp/ocaml-sources.list && \
    apt-get -o Dir::Etc::sourcelist=/tmp/ocaml-sources.list update && \
    apt-get -o Dir::Etc::sourcelist=/tmp/ocaml-sources.list install -y --no-install-recommends ocaml && \
    rm /tmp/ocaml-sources.list && \
    rm -rf /var/lib/apt/lists/*

ARG MOJO_VERSION=1.2.0
RUN curl -fsSL https://astral.sh/uv/0.11.28/install.sh | env UV_UNMANAGED_INSTALL=/tmp/uv sh && \
    /tmp/uv/uv venv --python /usr/bin/python3 /opt/mojo && \
    /tmp/uv/uv --no-cache pip install --python /opt/mojo/bin/python "mojo==${MOJO_VERSION}" && \
    rm -rf /tmp/uv
ENV PATH="/opt/mojo/bin:${PATH}"

ENTRYPOINT ["sh", "ray.sh"]
CMD ["time-all"]
