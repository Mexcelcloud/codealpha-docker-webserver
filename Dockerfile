# ─────────────────────────────────────────────
# Single stage: Copy pre-built JAR into runtime image
# JAR is already built by Gradle locally
# ─────────────────────────────────────────────
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

# Copy the pre-built JAR from the Gradle project
COPY jar/quickcart-api-1.0.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]