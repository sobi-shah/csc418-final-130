# Stage 1: Build the JAR with Maven and JDK 17
FROM maven:3.9-eclipse-temurin-17-alpine AS build
WORKDIR /app

COPY pom.xml .
COPY src ./src
RUN mvn -B clean package -DskipTests

# Stage 2: Run the JAR on a slim Java 17 JRE runtime
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

RUN addgroup -S shopcalc && adduser -S shopcalc -G shopcalc
COPY --from=build /app/target/shopcalc.jar /app/shopcalc.jar

ENV REG_NO=unknown
EXPOSE 8080

USER shopcalc
ENTRYPOINT ["java", "-jar", "/app/shopcalc.jar"]
