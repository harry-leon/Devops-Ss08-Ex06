# Stage 1: Build stage (JDK)
FROM eclipse-temurin:17-jdk-alpine AS builder

WORKDIR /build

# Copy source code
COPY src/main/java/com/example/delivery/Main.java ./src/main/java/com/example/delivery/Main.java

# Compile Java source and package into a runnable JAR
RUN mkdir -p out && \
    javac -d out src/main/java/com/example/delivery/Main.java && \
    jar --create --file app.jar --main-class com.example.delivery.Main -C out .

# Stage 2: Runtime stage (JRE)
FROM eclipse-temurin:17-jre-alpine AS runtime

LABEL org.opencontainers.image.source="https://github.com/harry-leon/Devops-Ss08-Ex06"

WORKDIR /app

# Create non-root user for least privilege
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# Copy only the compiled JAR from builder stage
COPY --from=builder /build/app.jar /app/app.jar

RUN chown -R appuser:appgroup /app

USER appuser

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
