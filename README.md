# QuickCart API — Containerised Spring Boot Application

> CodeAlpha DevOps Internship — Docker Project

## Project Outcome

Successfully containerised a Spring Boot REST API using Docker and Docker Compose.

### Key Achievements

* Packaged a Spring Boot application into a Docker image
* Deployed the application as a container
* Configured Docker Compose orchestration
* Implemented container health checks
* Exposed application services on port 8080
* Diagnosed and resolved Docker build-context issues
* Demonstrated the deployment stage of a modern DevOps pipeline

### Application Endpoints

```text
http://localhost:8080/health
http://localhost:8080/products
```

---

# Project Overview

QuickCart is a fictional grocery-commerce platform used throughout my CodeAlpha DevOps Internship to demonstrate modern software delivery practices.

This repository focuses on the deployment phase of the application lifecycle.

The application source code was built separately using Gradle, producing a deployable JAR artifact. This Docker project consumes that artifact and packages it into a portable runtime environment that can run consistently across machines.

---

# Where This Project Fits

This project is one component of a larger QuickCart DevOps journey:

```text
Gradle Project
      ↓
Build Artifact (.jar)

Jenkins Project
      ↓
Automated Build & Test Validation

Docker Project (This Repository)
      ↓
Docker Image
      ↓
Running Container

Azure CI/CD Project
      ↓
Cloud Deployment
```

---

# Architecture

```mermaid
flowchart TD

A[Spring Boot Source Code]
--> B[Gradle Build]

B --> C[quickcart-api-1.0.0.jar]

C --> D[Docker Image]

D --> E[Docker Container]

E --> F[localhost:8080]
```

The Gradle project generates the deployable artifact.

This Docker project packages that artifact into a container image and runs it as an isolated service.

---

# Technology Stack

| Technology                    | Purpose                   |
| ----------------------------- | ------------------------- |
| Java 17                       | Application Runtime       |
| Spring Boot 3.4.5             | Backend Framework         |
| Gradle                        | Build Automation          |
| Docker                        | Containerisation          |
| Docker Compose                | Container Orchestration   |
| Eclipse Temurin JRE 17 Alpine | Lightweight Runtime Image |

---

# Project Structure

```text
codealpha-docker-webserver/
│
├── Dockerfile
├── docker-compose.yml
├── .dockerignore
├── .gitignore
├── jar/
│   └── quickcart-api-1.0.0.jar
│
├── docs/
│   ├── docker-build-success.png
│   ├── docker-ps.png
│   ├── docker-logs.png
│   ├── health-endpoint.png
│   ├── products-endpoint.png
│   └── docker-context-fix.png
│
└── README.md
```

---

# Understanding the Deployment Flow

### Step 1 — Build the Application

The application is compiled and packaged using Gradle:

```bash
./gradlew clean build
```

Output:

```text
build/libs/quickcart-api-1.0.0.jar
```

---

### Step 2 — Package the Artifact

The generated JAR is copied into this repository:

```text
jar/quickcart-api-1.0.0.jar
```

Docker then packages this artifact into an image.

---

### Step 3 — Build the Docker Image

```bash
docker compose build --no-cache
```

Docker:

1. Pulls the Java runtime image
2. Copies the JAR into the container
3. Creates a runnable image

---

### Step 4 — Start the Container

```bash
docker compose up -d
```

The application becomes available at:

```text
http://localhost:8080
```

---

# Dockerfile Walkthrough

```dockerfile
FROM eclipse-temurin:17-jre-alpine

WORKDIR /app

COPY jar/quickcart-api-1.0.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
```

### Base Image

Provides a lightweight Java Runtime Environment.

### WORKDIR

Creates the application directory inside the container.

### COPY

Copies the Spring Boot JAR into the image.

### EXPOSE

Documents that the application listens on port 8080.

### ENTRYPOINT

Starts the application automatically when the container launches.

---

# Docker Compose Configuration

```yaml
services:
  quickcart-api:
    build:
      context: .
      dockerfile: Dockerfile

    container_name: quickcart-api

    ports:
      - "8080:8080"

    environment:
      SPRING_PROFILES_ACTIVE: production

    restart: unless-stopped

    healthcheck:
      test: ["CMD-SHELL", "wget --spider -q http://localhost:8080/health || exit 1"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
```

### Why `context: .` Matters

The Docker build context determines which files Docker can access during image creation.

Using:

```yaml
context: .
```

ensures Docker can locate:

```text
jar/quickcart-api-1.0.0.jar
```

inside the current repository.

---

# Running the Project

## Build

```bash
docker compose build --no-cache
```

## Start

```bash
docker compose up -d
```

## Verify

```bash
docker ps
```

## View Logs

```bash
docker logs quickcart-api
```

## Stop

```bash
docker compose down
```

---

# API Verification

## Health Endpoint

```http
GET /health
```

Expected Response:

```json
{
  "status": "UP"
}
```

---

## Products Endpoint

```http
GET /products
```

Returns available products from the QuickCart API.

---

# Challenges Encountered

## Challenge 1 — Docker Could Not Find the JAR

### Problem

Docker repeatedly failed with:

```text
jar/quickcart-api-1.0.0.jar not found
```

### Root Cause

The Docker Compose build context pointed to the Gradle repository rather than the Docker repository.

```yaml
context: ../codealpha-gradle-build
```

As a result, Docker could not see the JAR stored inside the Docker project.

### Resolution

Updated the configuration to:

```yaml
context: .
```

allowing Docker to access all required files.

### Lesson Learned

Docker can only access files inside its build context.

Understanding build contexts is critical when packaging applications.

---

## Challenge 2 — Separating Build and Deployment Responsibilities

### Problem

Initial attempts focused on building the application inside Docker.

### Resolution

The Gradle project remained responsible for producing the artifact, while Docker remained responsible for packaging and deployment.

```text
Source Code
      ↓
Gradle Build
      ↓
Artifact (.jar)
      ↓
Docker Image
      ↓
Container
```

### Lesson Learned

Separating responsibilities creates a cleaner and more maintainable deployment workflow.

---

# Screenshots

The following screenshots should accompany this project:

| Screenshot               | Purpose                            |
| ------------------------ | ---------------------------------- |
| docker-build-success.png | Successful image build             |
| docker-ps.png            | Running container                  |
| docker-logs.png          | Application startup logs           |
| health-endpoint.png      | Health endpoint verification       |
| products-endpoint.png    | API functionality verification     |
| docker-context-fix.png   | Final Docker Compose configuration |

---

# Future Improvements

* Automate artifact transfer using Jenkins
* Build Docker images directly from CI/CD pipelines
* Push images to Docker Hub
* Deploy containers to Azure
* Introduce Kubernetes orchestration
* Implement automated deployment workflows

---

# Learning Outcomes

Through this project I gained practical experience with:

* Docker fundamentals
* Containerisation concepts
* Docker Compose
* Container networking
* Health checks
* Docker build contexts
* Runtime environment isolation
* Packaging deployable artifacts
* Understanding the relationship between source code, artifacts, images, and containers

---

# Author

**Mex**
CodeAlpha DevOps Internship

### Related Projects

* codealpha-gradle-build
* codealpha-jenkins-remoting
* codealpha-docker-webserver
* Azure CI/CD Pipeline (Upcoming)
