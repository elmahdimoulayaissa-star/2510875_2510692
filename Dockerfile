# Build the Spring Boot executable JAR
FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /workspace

COPY pom.xml .
COPY src ./src

RUN mvn -B -DskipTests package \
    && test -n "$(find target -maxdepth 1 -type f -name '*.jar' ! -name '*.original' -print -quit)"

# Small runtime image: Maven and source code are not included
FROM eclipse-temurin:25-jre
WORKDIR /app

COPY --from=build /workspace/target/*.jar /app/app.jar

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
