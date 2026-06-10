# QuickCart API — Containerised Web Server with Docker

> **CodeAlpha DevOps Internship | Task 4 of 4**
> Part of a 4-task pipeline series: Gradle → Jenkins → Docker → Azure CI/CD

---

## The Business Problem

QuickCart's API now builds and tests automatically with Jenkins. But a new problem appears at deployment time.

The application works perfectly in Jenkins. It works on every developer's machine. But when it's deployed to the production server, it crashes. The server has a different OS, a different Java version, and different configuration.

> *"It works on my machine"* — the most expensive sentence in software engineering.

Docker solves this by bundling the application together with everything it needs to run — the OS, the Java runtime, the configuration — into a single portable image. That image runs identically on any machine that has Docker installed.

---

## What This Repository Demonstrates

- How to containerise a Spring Boot application using a multi-stage Dockerfile
- How to separate the **build environment** from the **runtime environment**
- How to run a containerised web server with Docker Compose
- How containers eliminate environment inconsistency

---

## Architecture

```
Developer pushes code
        │
        ▼
Jenkins pulls code and runs gradle clean build
        │
        ▼
Docker builds a container image
  ┌─────────────────────────────────┐
  │  Stage 1: BUILD (eclipse-temurin:17-jdk)   │
  │  ./gradlew clean build          │
  │  → produces quickcart-api-1.0.0.jar         │
  └─────────────┬───────────────────┘
                │  COPY --from=builder
  ┌─────────────▼───────────────────┐
  │  Stage 2: RUN (eclipse-temurin:17-jre)      │
  │  java -jar app.jar              │
  │  Listening on port 8080         │
  └─────────────────────────────────┘
        │
        ▼
http://localhost:8080/products  ← accessible anywhere
```

---

## Technology Stack

| Tool | Version | Role |
|---|---|---|
| Docker | 24+ | Container engine |
| Docker Compose | v2 | Multi-container orchestration |
| Eclipse Temurin | 17-jdk | Build stage Java runtime |
| Eclipse Temurin | 17-jre | Runtime stage (slim) |
| Spring Boot | 3.4.5 | Application framework |
| Gradle | 9.5.1 | Build tool (via wrapper) |

---

## Project Structure

```
codealpha-docker-webserver/
├── Dockerfile          # Multi-stage build: compile then package slim image
├── docker-compose.yml  # Runs the container as a web server on port 8080
├── .dockerignore       # Excludes unnecessary files from the build context
├── .gitignore          # Excludes logs and secrets from Git
├── docs/               # Screenshots of working endpoints
└── README.md           # This file
```

The `Dockerfile` references the source code from `../codealpha-gradle-build/` — the Gradle project built in Task 3.

---

## Prerequisites

- Docker Desktop installed and running
- Port 8080 free on your machine
- `codealpha-gradle-build/` cloned to the same parent folder as this repo

---

## Setup and Run

**Step 1 — Clone both repositories side by side:**
```bash
git clone https://github.com/Mexcelcloud/codealpha-gradle-build.git
git clone https://github.com/Mexcelcloud/codealpha-docker-webserver.git
```

**Step 2 — Start the container:**
```bash
cd codealpha-docker-webserver
docker-compose up -d
```

Docker will:
1. Pull the base images
2. Copy the source code into the build container
3. Run `./gradlew clean build` to compile and package the JAR
4. Copy only the JAR into a slim runtime image
5. Start the web server on port 8080

**Step 3 — Verify it's running:**
```bash
docker ps
```

**Step 4 — Test the endpoints:**

| Endpoint | URL | Expected Response |
|---|---|---|
| Health check | http://localhost:8080/health | `{"status":"UP"}` |
| Product catalogue | http://localhost:8080/products | JSON array of products |

---

## Understanding the Dockerfile

```dockerfile
FROM eclipse-temurin:17-jdk-jammy AS builder    # Full JDK for compilation
WORKDIR /app
COPY gradlew gradlew.bat ./                      # Copy wrapper first (layer caching)
COPY gradle/ gradle/
COPY build.gradle settings.gradle ./
COPY src/ src/
RUN chmod +x gradlew && ./gradlew clean build -x test --no-daemon
```

**Stage 1 — BUILD:** Uses a full JDK image. Copies source code in dependency-cached layers (Gradle wrapper and config before source — so rebuilds are faster when only code changes). Compiles and packages the JAR.

```dockerfile
FROM eclipse-temurin:17-jre-jammy               # Slim JRE — no compiler needed
WORKDIR /app
COPY --from=builder /app/build/libs/quickcart-api-1.0.0.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
```

**Stage 2 — RUN:** Starts fresh from a slim JRE (not the full JDK). Copies only the compiled JAR from Stage 1. The final image contains no source code, no build tools, no compiler — only what's needed to run. This is why multi-stage builds exist.

**Why two stages?**

| | JDK image (build) | JRE image (run) |
|---|---|---|
| Size | ~400MB | ~220MB |
| Contains | Compiler, tools, full SDK | Runtime only |
| Used for | Building | Deployed to production |

Shipping the full JDK to production would be like deploying a construction crane to a completed building. The JRE is the finished building. The JDK is the crane — needed to build it, not to live in it.

---

## Docker Compose Explained

```yaml
services:
  quickcart-api:
    build:
      context: ../codealpha-gradle-build    # Where the source code lives
      dockerfile: ../codealpha-docker-webserver/Dockerfile
    ports:
      - "8080:8080"          # host:container port mapping
    environment:
      - SPRING_PROFILES_ACTIVE=production
    restart: unless-stopped  # Auto-restart on failure
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
```

`ports: "8080:8080"` means: forward requests arriving at port 8080 on your machine into port 8080 inside the container. Change the left number to run on a different host port without modifying the application.

`restart: unless-stopped` means the container recovers automatically if it crashes — standard for production services.

`healthcheck` means Docker periodically calls `/health` and marks the container unhealthy if it stops responding. Orchestrators like Kubernetes use this signal to restart or replace broken containers.

---

## API Endpoints

**GET /products**
```json
[
  {"id": 1, "name": "Rice (5kg)", "price": 8500.0, "category": "Grains"},
  {"id": 2, "name": "Beans (2kg)", "price": 3200.0, "category": "Legumes"},
  {"id": 3, "name": "Milk (1L)", "price": 1200.0, "category": "Dairy"}
]
```

**GET /health**
```json
{"status": "UP"}
```

---

## Results

![Running Container](docs/docker-ps.png)
*Container running, port 8080 mapped*

![Products Endpoint](docs/products-endpoint.png)
*Live product catalogue served from inside a Docker container*

![Health Endpoint](docs/health-endpoint.png)
*Health check confirming the application is running*

---

## Challenges Encountered

### Challenge 1: Multi-stage build — why not just one stage?

**What happened:** The initial approach was to build the JAR on the local machine first, then COPY it into the Dockerfile. This works but defeats part of the purpose — the build should happen inside the container so it's reproducible anywhere.

**Why it matters:** If you pre-build the JAR on your Windows laptop and COPY it in, someone running this on a Linux CI server would be running a Windows-compiled artifact. Multi-stage builds solve this by doing the compilation inside a Linux container from the start.

**Solution:** Used a two-stage Dockerfile — Stage 1 compiles using the full JDK, Stage 2 runs using a slim JRE. The compilation happens inside Docker, not on the host machine.

### Challenge 2: Layer caching order matters

**What happened:** The Dockerfile initially copied all files before running the build. This meant every code change triggered a full dependency download.

**Why it matters:** Docker caches each layer. If you copy `build.gradle` and `gradle/` files before copying `src/`, Gradle dependency downloads are cached and only re-run when the build configuration changes — not when source code changes.

**Solution:** Copy dependency files first, source code last. This reduced rebuild time significantly after the first build.

### Challenge 3: JDK vs JRE in production

**What happened:** The first version used `eclipse-temurin:17-jdk` for the runtime stage. This works but ships a 400MB image with the full compiler to production.

**Why it matters:** Production images should be as small as possible — faster to pull, smaller attack surface, less to go wrong.

**Solution:** Changed the runtime stage to `eclipse-temurin:17-jre` — the Java Runtime Environment without the compiler. The final image is ~180MB smaller.

---

## How This Fits in the QuickCart Pipeline

```
Task 3 — Gradle        : Source code → quickcart-api-1.0.0.jar
Task 2 — Jenkins       : Automated build trigger + test gate
Task 4 — Docker        : JAR + environment → portable container image  ← YOU ARE HERE
Task 1 — Azure CI/CD   : Container → deployed to production cloud
```

Docker is the packaging layer. Jenkins produced the artifact. Docker wraps it in a consistent, portable runtime. Azure deploys it to the world.

---

## Container vs Traditional Deployment

| | Traditional (JAR on server) | Docker (container) |
|---|---|---|
| Java version mismatch | Crashes in production | Impossible — Java is inside the image |
| "Works on my machine" | Common | Eliminated |
| Deploy to new server | Install Java, configure OS | Install Docker, run image |
| Rollback | Reinstall previous JAR | `docker pull image:previous-version` |
| Scale | Manual server setup | `docker-compose scale` |

---

## Container Tooling Landscape

Docker is the most widely used container platform, but the same concept runs across the industry:

| Tool | Role |
|---|---|
| Docker | Build images, run containers locally |
| Kubernetes | Orchestrate containers at scale in production |
| Docker Compose | Run multi-container applications locally |
| Podman | Docker-compatible, daemonless alternative |
| containerd | Container runtime used by Kubernetes under the hood |

A DevOps engineer doesn't specialise in Docker. You specialise in the concept:

> *Package the application with its dependencies → Ship the image → Run identically anywhere*

Docker is the most common implementation of that concept. The thinking transfers directly to Kubernetes, ECS, Cloud Run, and any container platform you encounter in production.

---

## Learning Outcomes

Through this task I understand:

- Why Docker exists — the "works on my machine" problem and how containers eliminate it
- How a multi-stage Dockerfile separates build concerns from runtime concerns
- Why the JRE runtime image is smaller and more appropriate for production than the JDK build image
- How Docker layer caching works and how to structure a Dockerfile to maximise cache reuse
- How `docker-compose.yml` maps ports, sets environment variables, and configures health checks
- How containers fit into the larger CI/CD pipeline between Jenkins (build) and Azure (deploy)

---

## Author

Built by **Mex** as part of the CodeAlpha DevOps Internship.
This is Task 4 of a 4-part DevOps pipeline series built around QuickCart, a fictional grocery startup.

[GitHub Profile](https://github.com/Mexcelcloud) | [Gradle Repo](https://github.com/Mexcelcloud/codealpha-gradle-build) | [Jenkins Repo](https://github.com/Mexcelcloud/codealpha-jenkins-remoting)