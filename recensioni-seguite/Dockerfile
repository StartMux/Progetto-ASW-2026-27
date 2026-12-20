FROM eclipse-temurin:21-jdk AS build
WORKDIR /project
COPY . .
RUN sh gradlew --no-daemon --max-workers=2 bootJar

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
COPY --from=build /project/recensioni-seguite/build/libs/*.jar app.jar
ENTRYPOINT ["java", "-jar", "app.jar"]
