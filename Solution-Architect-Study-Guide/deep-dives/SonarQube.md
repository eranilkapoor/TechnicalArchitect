# Deep Dive: Code Quality with SonarQube

> Part of the [Solution Architect Study Guide](../README.md). Background: [chapter 11, CI/CD pipeline design](../11-DevOps-and-Platform-Engineering.md#3-cicd-pipeline-design) and [chapter 09, software supply chain security](../09-Security-Architecture.md#7-software-supply-chain-security).

SonarQube continuously inspects code quality and security. It reports bugs, vulnerabilities, security hotspots, code smells (maintainability issues), duplication and test coverage for many languages, and integrates into CI/CD pipelines and pull requests.

**Editions (2026):**

| Offering | Notes |
| --- | --- |
| **SonarQube Community Build** | Free, self-hosted; main-branch analysis only |
| **SonarQube Server** (Developer, Enterprise, Data Center editions) | Self-hosted, paid; branch and pull request analysis, more languages, security reports, high availability |
| **SonarQube Cloud** (formerly SonarCloud) | SaaS; free for public open-source projects |
| **SonarQube for IDE** (formerly SonarLint) | IDE plug-in that finds issues while you type |

**Why architects care:** quality gates turn maintainability and security standards into **automated fitness functions** ([chapter 02](../02-Architecture-Fundamentals.md#33-architecture-fitness-functions)) instead of review-time opinions.

---

## 1. Install and set up SonarQube

### Option 1: Docker (recommended for local or trial use)

```bash
docker network create sonarnet

docker run -d --name sonarqube-postgres \
  --network sonarnet \
  -e POSTGRES_USER=sonar \
  -e POSTGRES_PASSWORD=sonar \
  -e POSTGRES_DB=sonarqube \
  -v sonarqube_pg:/var/lib/postgresql/data \
  postgres:17

docker run -d --name sonarqube \
  --network sonarnet \
  -e SONAR_JDBC_URL=jdbc:postgresql://sonarqube-postgres:5432/sonarqube \
  -e SONAR_JDBC_USERNAME=sonar \
  -e SONAR_JDBC_PASSWORD=sonar \
  -v sonarqube_data:/opt/sonarqube/data \
  -v sonarqube_extensions:/opt/sonarqube/extensions \
  -v sonarqube_logs:/opt/sonarqube/logs \
  -p 9000:9000 \
  sonarqube:community
```

Open `http://localhost:9000`.

Notes:

- Pin the PostgreSQL major version to one SonarQube supports (check the SonarQube prerequisites page) rather than `latest`.
- On Linux hosts SonarQube's embedded Elasticsearch needs `vm.max_map_count` of at least 524288 (`sysctl -w vm.max_map_count=524288`).
- Use named volumes so data survives container upgrades.
- For production, use Docker Compose, the official Helm chart on Kubernetes, or a managed database; put it behind HTTPS.

### Option 2: Manual installation

1. Install a supported Java runtime (Java 17 or 21) and PostgreSQL.
2. Download SonarQube from the official downloads page and unpack it.
3. Set the database connection in `conf/sonar.properties`.
4. Start it with the `bin` scripts:
   - Windows: `bin\windows-x86-64\StartSonar.bat`
   - Linux/macOS: `bin/linux-x86-64/sonar.sh start` (or the macOS folder)
5. Open `http://localhost:9000`.

---

## 2. Configure SonarQube

1. Log in with the default credentials (`admin` / `admin`) and **change the password immediately**.
2. Create a project (**Projects → Create project**, or import from GitHub, GitLab, Azure DevOps or Bitbucket for pull request decoration).
3. Generate a **project analysis token** (**My Account → Security**) and store it as a CI secret.
4. Choose or create a **quality profile** (the rule set) per language.
5. Choose or create a **quality gate** (the pass/fail conditions, see section 6).

---

## 3. Choose the right scanner

| Project type | Scanner |
| --- | --- |
| Maven / Gradle (Java, Kotlin) | Sonar Maven plug-in (`mvn sonar:sonar`) or Gradle plug-in |
| .NET (C#, VB.NET) | SonarScanner for .NET (`dotnet sonarscanner begin/end`) |
| JavaScript, TypeScript, Python, Go, PHP and others | SonarScanner CLI (`sonar-scanner`) |
| CI platforms | Official GitHub Action, Azure DevOps extension, GitLab CI template, Jenkins plug-in |

---

## 4. Analyse a project with the SonarScanner CLI

1. Install the SonarScanner CLI (or use the `sonarsource/sonar-scanner-cli` Docker image) and add its `bin` folder to your PATH.
2. In the project root, create `sonar-project.properties`:

   ```properties
   sonar.projectKey=my-project-key
   sonar.projectName=My Project
   sonar.sources=src
   sonar.tests=tests
   sonar.exclusions=**/node_modules/**,**/dist/**
   sonar.javascript.lcov.reportPaths=coverage/lcov.info
   ```

3. Run the analysis, passing the server and token as environment variables (never commit the token):

   ```bash
   export SONAR_HOST_URL=http://localhost:9000
   export SONAR_TOKEN=<your-token>
   sonar-scanner
   ```

> `sonar.login` is deprecated; use `sonar.token` or the `SONAR_TOKEN` environment variable. `sonar.language` is no longer needed; SonarQube analyses all supported languages it finds.

### .NET example

```bash
dotnet tool install --global dotnet-sonarscanner
dotnet sonarscanner begin /k:"my-project-key" /d:sonar.host.url="$SONAR_HOST_URL" /d:sonar.token="$SONAR_TOKEN" \
  /d:sonar.cs.opencover.reportsPaths="**/coverage.opencover.xml"
dotnet build --no-incremental
dotnet test --collect:"XPlat Code Coverage;Format=opencover"
dotnet sonarscanner end /d:sonar.token="$SONAR_TOKEN"
```

---

## 5. View the results

The project dashboard shows:

- **Reliability:** bugs, potential runtime errors.
- **Security:** vulnerabilities and **security hotspots** (code that needs a human security review).
- **Maintainability:** code smells and the estimated technical debt.
- **Coverage:** test coverage, especially on **new code**.
- **Duplications:** repeated code blocks.

---

## 6. Integrate into CI/CD

### GitHub Actions

```yaml
name: SonarQube analysis

on:
  push:
    branches: [main]
  pull_request:

jobs:
  sonarqube:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0   # full history improves new-code detection and blame data

      # Build and run tests with coverage here, for example:
      # - run: npm ci && npm test -- --coverage

      - name: SonarQube scan
        uses: SonarSource/sonarqube-scan-action@v5   # pin to the current major version from the Marketplace
        env:
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}

      - name: Fail the build if the quality gate fails
        uses: SonarSource/sonarqube-quality-gate-action@v1
        timeout-minutes: 5
        env:
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}
```

Notes:

- `SONAR_HOST_URL` must be reachable from the CI runner (not `localhost`, unless SonarQube runs on the same machine). For a private server, use a self-hosted runner or expose SonarQube securely.
- Maven, Gradle and .NET projects run their own scanner as a build step instead of the generic action.
- With Developer edition or above, results are posted as **pull request decoration** (comments and status checks).

---

## 7. Best practices

1. **Set a quality gate on new code** ("clean as you code"): for example no new bugs or vulnerabilities, all new security hotspots reviewed, at least 80% coverage on new code, at most 3% duplication on new code. Block merges when the gate fails.
2. **Run a baseline scan** to understand existing technical debt; do not try to fix everything at once.
3. **Scan every pull request**, not only main, so issues are fixed before merging.
4. **Tune quality profiles** to your standards; avoid noisy rules that teams learn to ignore.
5. **Review security hotspots** with developers; they are not automatically vulnerabilities.
6. **Use SonarQube for IDE** (connected mode) so developers see the same rules locally.
7. **Combine with other tools:** SonarQube covers code quality and SAST; still use dependency scanning (SCA), secrets scanning, container and IaC scanning ([chapter 09 section 7](../09-Security-Architecture.md#7-software-supply-chain-security)).
8. **Keep SonarQube itself patched and backed up**, and run it behind HTTPS with SSO.

---

## 8. Self-check

1. What is the difference between a quality profile and a quality gate?
2. Why focus the quality gate on new code rather than overall code?
3. What is a security hotspot, and who should review it?
4. Which other security scans do you still need in the pipeline besides SonarQube?
