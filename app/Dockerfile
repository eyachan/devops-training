# syntax=docker/dockerfile:1

# ---------- Stage 1: build the jar ----------
FROM maven:3.10.0-eclipse-temurin-27 AS build
WORKDIR /src

# Copy the pom first: dependencies are cached as long as pom.xml does not change
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 mvn -B -q dependency:go-offline

COPY src ./src
# Tests run in CI (mvn verify) before the image is built, so they are skipped here
RUN --mount=type=cache,target=/root/.m2 mvn -B -q package -DskipTests

# ---------- Stage 2: small runtime image ----------
FROM eclipse-temurin:21-jre

# Numeric non-root user: Kubernetes "runAsNonRoot" can only verify a numeric UID
RUN groupadd --system --gid 10001 app \
 && useradd --system --uid 10001 --gid app --no-create-home --shell /usr/sbin/nologin app

WORKDIR /app
COPY --from=build --chown=10001:10001 /src/target/task-api.jar app.jar

USER 10001
EXPOSE 8080

# Let the JVM size its heap from the container memory limit
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75 -XX:+ExitOnOutOfMemoryError"

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
