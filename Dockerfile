# Build Stage
FROM maven:3.9.6-eclipse-temurin-21 AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
# Build the Fat JAR (dependencies included)
RUN mvn clean package -DskipTests

# Run Stage (Distroless or Slim JRE)
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
# Copy the built artifact from the build stage
COPY --from=build /app/target/high-volume-elt-1.0-SNAPSHOT.jar app.jar

# Copy SQL scripts for potential debugging or init (optional in prod)
COPY src/main/resources/schema.sql /app/schema.sql
COPY src/main/resources/elt_pkg.sql /app/elt_pkg.sql

# Expose Metrics Port
EXPOSE 8080

# Run the application
ENTRYPOINT ["java", "-jar", "app.jar"]
