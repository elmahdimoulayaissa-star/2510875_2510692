# Jenkins → Docker Hub → local Docker deployment

## Files
- `Dockerfile`: multi-stage Maven build and Java 25 runtime.
- `Jenkinsfile`: tests, builds, pushes versioned + `latest` images, and deploys locally.
- `compose.yaml`: runs the application as `springboot-app` on host port 8080 by default.
- `.dockerignore`: excludes build output and local IDE/Git files from the image context.

## Jenkins host prerequisites
1. Docker Engine is installed and running.
2. The Jenkins service account can run Docker commands (`docker ps`).
3. Docker Compose v2 is available (`docker compose version`).
4. The Jenkins job is configured as a Pipeline from SCM and points to this repository.
5. Add a Jenkins credential of type **Username with password**:
   - ID: `dockerhub-creds`
   - Username: your Docker Hub username
   - Password: a Docker Hub access token (recommended), not your account password.

The Jenkins agent needs access to the host Docker daemon because the target is the same machine as Jenkins. If Jenkins itself runs in a container, configure access to the Docker daemon deliberately; do not assume the Docker socket is available.

## Docker Hub
The pipeline publishes:
- `<dockerhub-username>/2510875_2510692:<build-number>`
- `<dockerhub-username>/2510875_2510692:latest`

Create that repository in Docker Hub first, or ensure your account can create/push it. If you want another image repository name, change `DOCKERHUB_IMAGE` in the Jenkinsfile.

## Application port
The default mapping is host `8080` → container `8080`. If the application listens on a different internal port, update the right-hand `8080` in `compose.yaml` and the `EXPOSE` instruction in the Dockerfile. If host port 8080 is occupied, set `APP_PORT` in the Jenkinsfile to another host port.

After deployment, check:
```bash
docker compose ps
docker logs -f springboot-app
```
Then open `http://localhost:8080` (or the configured host port). A 404 at `/` can still mean the server is running if the application has no root route; test a real endpoint.

## Notes
- The test stage runs `mvn test` inside a Java 25 Maven container.
- The Docker image build packages the application with tests skipped because the pipeline has already run them.
- This setup assumes the project creates one executable Spring Boot JAR under `target/`. The Dockerfile uses a wildcard so it does not depend on the exact patch version in the JAR filename.
- For production, add an application health endpoint and use a Docker health check; the current verification checks that the container is running, not that an HTTP endpoint is healthy.
