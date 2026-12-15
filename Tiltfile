# Lokalt utviklingsmiljø for Team Holmes — watson-admin-api
#
# Kjøremodus: Hybrid
#   - Infrastruktur (postgres, mock-oauth2-server) kjører i kind (k8s)
#   - watson-admin-api kjører som lokal prosess via ./gradlew bootRun
#
# Avhengigheter:
#   kind:    https://kind.sigs.k8s.io/docs/user/quick-start/#installation
#   tilt:    https://docs.tilt.dev/install.html
#   kubectl: https://kubernetes.io/docs/tasks/tools/

# Infrastruktur i kind
k8s_yaml([
    'k8s/watson-admin-api/postgres.yaml',
    'k8s/watson-admin-api/mock-oauth2-server.yaml',
])

k8s_resource(
    'postgres',
    port_forwards=['5432:5432'],
    labels=['infra'],
)

k8s_resource(
    'mock-oauth2-server',
    port_forwards=['8090:8090'],
    labels=['infra'],
)

# watson-admin-api kjører lokalt som long-running prosess.
# Manuell restart via Tilt UI eller: tilt trigger watson-admin-api
local_resource(
    'watson-admin-api',
    serve_cmd='cd repos/watson-admin-api && export JAVA_HOME="$(/usr/libexec/java_home -v 21)" && export PATH="$JAVA_HOME/bin:$PATH" && SPRING_PROFILES_ACTIVE=local ./gradlew bootRun',
    resource_deps=['postgres', 'mock-oauth2-server', 'watson-pdfgen', 'watson-gotenberg'],
    readiness_probe=probe(
        http_get=http_get_action(port=8080, path='/actuator/health'),
        period_secs=5,
        failure_threshold=15,
    ),
    links=[
        link('http://localhost:8080/swagger-ui/index.html', 'Swagger UI'),
        link('http://localhost:8080/actuator/health', 'Health'),
        link('http://localhost:8090', 'mock-oauth2-server'),
    ],
    labels=['backend'],
)

# WireMock-jar: bruk Gradle-cachen hvis den finnes, ellers last ned fra Maven Central
# til .cache/ (gitignorert). Versjonen leses fra nav-persondata-api sin versjonskatalog.
wiremock_version = str(local("sed -n 's/^wiremock = \"\\(.*\\)\"/\\1/p' repos/nav-persondata-api/gradle/libs.versions.toml | head -1", quiet=True)).strip() or '3.13.2'
wiremock_jar_name = 'wiremock-standalone-' + wiremock_version + '.jar'
wiremock_jar = str(local('find ~/.gradle/caches -name "' + wiremock_jar_name + '" 2>/dev/null | head -1', quiet=True)).strip()
if not wiremock_jar:
    wiremock_jar = '.cache/' + wiremock_jar_name
    local('mkdir -p .cache && if [ ! -s ' + wiremock_jar + ' ]; then curl -fsSL -o ' + wiremock_jar + '.tmp https://repo1.maven.org/maven2/org/wiremock/wiremock-standalone/' + wiremock_version + '/' + wiremock_jar_name + ' && mv ' + wiremock_jar + '.tmp ' + wiremock_jar + '; fi')

# WireMock for nav-persondata-api — mocker alle nedstrøms-API-er (PDL, NOM, AAREG, m.fl.)
# nav-persondata-api forventer WireMock på port 7164 (${WIREMOCK_PORT:7164})
# Manuell restart via Tilt UI eller: tilt trigger nav-persondata-api-wiremock
local_resource(
    'nav-persondata-api-wiremock',
    serve_cmd='export JAVA_HOME="$(/usr/libexec/java_home -v 21)" && export PATH="$JAVA_HOME/bin:$PATH" && java -jar ' + wiremock_jar + ' --port 7164 --root-dir repos/nav-persondata-api/src/test/resources',
    resource_deps=['mock-oauth2-server'],
    readiness_probe=probe(
        http_get=http_get_action(port=7164, path='/__admin/health'),
        period_secs=3,
        failure_threshold=20,
    ),
    links=[
        link('http://localhost:7164/__admin/mappings', 'WireMock mappings'),
    ],
    labels=['infra'],
)

# nav-persondata-api kjører lokalt som long-running prosess.
# Manuell restart via Tilt UI eller: tilt trigger nav-persondata-api
local_resource(
    'nav-persondata-api',
    serve_cmd='cd repos/nav-persondata-api && export JAVA_HOME="$(/usr/libexec/java_home -v 21)" && export PATH="$JAVA_HOME/bin:$PATH" && SPRING_PROFILES_ACTIVE=local SERVER_PORT=8081 ./gradlew bootRun',
    resource_deps=['mock-oauth2-server', 'nav-persondata-api-wiremock'],
    readiness_probe=probe(
        http_get=http_get_action(port=8081, path='/actuator/health'),
        period_secs=5,
        failure_threshold=15,
    ),
    links=[
        link('http://localhost:8081/actuator/health', 'Health'),
    ],
    labels=['backend'],
)

# watson-sok kjører lokalt som long-running prosess.
# Token hentes automatisk fra mock-oauth2-server ved oppstart.
# Manuell restart via Tilt UI eller: tilt trigger watson-sok
local_resource(
    'watson-sok',
    serve_cmd='bash scripts/start-sok-frontend.sh',
    resource_deps=['nav-persondata-api', 'mock-oauth2-server'],
    readiness_probe=probe(
        http_get=http_get_action(port=5173, path='/'),
        period_secs=5,
        failure_threshold=15,
    ),
    links=[
        link('http://localhost:5173', 'Watson Søk'),
    ],
    labels=['frontend'],
)

# watson-sak-frontend kjører lokalt som long-running prosess.
# Token hentes automatisk fra mock-oauth2-server ved oppstart.
# Manuell restart via Tilt UI eller: tilt trigger watson-sak-frontend
local_resource(
    'watson-sak-frontend',
    serve_cmd='bash scripts/start-sak-frontend.sh',
    resource_deps=['watson-admin-api'],
    readiness_probe=probe(
        http_get=http_get_action(port=5174, path='/'),
        period_secs=5,
        failure_threshold=15,
    ),
    links=[
        link('http://localhost:5174', 'Watson Sak'),
    ],
    labels=['frontend'],
)

# watson-guide er en statisk veiledning uten backendavhengigheter.
# Manuell restart via Tilt UI eller: tilt trigger watson-guide
local_resource(
    'watson-guide',
    serve_cmd='cd repos/watson-guide && pnpm install --frozen-lockfile && pnpm dev --port 5175 --strictPort',
    readiness_probe=probe(
        http_get=http_get_action(port=5175, path='/'),
        period_secs=5,
        failure_threshold=15,
    ),
    links=[
        link('http://localhost:5175', 'Watson Guide'),
    ],
    labels=['frontend'],
)

# pdfgenrs publiseres bare for linux/amd64. På Mac med Apple Silicon kjører Docker imaget med emulering.
local_resource(
    'watson-pdfgen',
    cmd='cd repos/watson-pdfgen && docker build --platform linux/amd64 --tag watson-pdfgen:local .',
    serve_cmd='docker rm -f watson-pdfgen >/dev/null 2>&1 || true; docker run --rm --platform linux/amd64 --name watson-pdfgen -p 8082:8080 watson-pdfgen:local',
    readiness_probe=probe(
        http_get=http_get_action(port=8082, path='/internal/is_ready'),
        period_secs=5,
        failure_threshold=15,
    ),
    links=[
        link('http://localhost:8082/internal/is_ready', 'Health'),
        link('http://localhost:8082/internal/metrics', 'Metrics'),
    ],
    labels=['backend'],
)

# Gjør opplastede Word-filer om til PDF ved arkivering. Flaggene speiler .nais/gotenberg.yaml i watson-pdfgen.
local_resource(
    'watson-gotenberg',
    cmd='cd repos/watson-pdfgen && docker build --tag watson-gotenberg:local gotenberg',
    serve_cmd='docker rm -f watson-gotenberg >/dev/null 2>&1 || true; docker run --rm --name watson-gotenberg -p 127.0.0.1:8083:8080 watson-gotenberg:local gotenberg --api-port=8080 --api-timeout=55s --api-disable-download-from --webhook-disable --chromium-disable-routes --pdfengines-disable-routes --libreoffice-auto-start=true --libreoffice-deny-public-ips --libreoffice-deny-private-ips',
    readiness_probe=probe(
        http_get=http_get_action(port=8083, path='/health'),
        period_secs=5,
        failure_threshold=30,
    ),
    links=[
        link('http://localhost:8083/health', 'Health'),
    ],
    labels=['backend'],
)

# WireMock for det lokale DSOP-integrasjonsmiljøet.
local_resource(
    'dsop-wiremock',
    serve_cmd='export JAVA_HOME="$(/usr/libexec/java_home -v 21)" && export PATH="$JAVA_HOME/bin:$PATH" && java -jar ' + wiremock_jar + ' --port 7165 --bind-address 127.0.0.1 --root-dir mocks/dsop --disable-request-logging',
    readiness_probe=probe(
        http_get=http_get_action(port=7165, path='/__admin/health'),
        period_secs=3,
        failure_threshold=20,
    ),
    links=[
        link('http://127.0.0.1:7165/__admin/mappings', 'DSOP WireMock mappings'),
    ],
    labels=['infra'],
)

# DSOP PDF-renderer.
local_resource(
    'dsop-pdfgen',
    cmd='docker build --tag dsop-pdfgen:local repos/dsop-kontroll-pdf-generator/pdf',
    serve_cmd='docker run --rm --name dsop-pdfgen -p 127.0.0.1:8070:8080 dsop-pdfgen:local',
    readiness_probe=probe(
        http_get=http_get_action(port=8070, path='/internal/is_alive'),
        period_secs=5,
        failure_threshold=30,
    ),
    links=[
        link('http://127.0.0.1:8070/internal/is_alive', 'DSOP PDF renderer health'),
    ],
    labels=['backend'],
)

# Node-tjenesten for DSOP PDF-generatoren.
local_resource(
    'dsop-kontroll-pdf-generator',
    serve_cmd='bash scripts/start-dsop-pdf.sh',
    resource_deps=['dsop-pdfgen'],
    readiness_probe=probe(
        http_get=http_get_action(port=9000, path='/isReady'),
        period_secs=5,
        failure_threshold=30,
    ),
    links=[
        link('http://127.0.0.1:9000/isReady', 'DSOP PDF generator health'),
    ],
    labels=['backend'],
)

# DSOP-backend med lokale mock-tjenester og lokal PDF-generering.
local_resource(
    'dsop-kontroll',
    serve_cmd='bash scripts/start-dsop-backend.sh',
    resource_deps=['dsop-wiremock', 'mock-oauth2-server', 'dsop-kontroll-pdf-generator'],
    readiness_probe=probe(
        http_get=http_get_action(port=8100, path='/internal/is_ready'),
        period_secs=5,
        failure_threshold=30,
    ),
    links=[
        link('http://127.0.0.1:8100/internal/is_ready', 'DSOP backend health'),
    ],
    labels=['backend'],
)

# DSOP-kontrollfrontend.
local_resource(
    'dsop-kontroll-frontend',
    serve_cmd='bash scripts/start-dsop-frontend.sh',
    resource_deps=['dsop-kontroll', 'mock-oauth2-server'],
    readiness_probe=probe(
        http_get=http_get_action(port=8000, path='/'),
        period_secs=5,
        failure_threshold=30,
    ),
    links=[
        link('http://127.0.0.1:8000', 'DSOP kontroll'),
    ],
    labels=['frontend'],
)

# DSOP-bankfrontend.
local_resource(
    'dsop-kontroll-bank-frontend',
    serve_cmd='bash scripts/start-dsop-bank-frontend.sh',
    resource_deps=['dsop-kontroll', 'mock-oauth2-server'],
    readiness_probe=probe(
        http_get=http_get_action(port=3000, path='/samarbeidspartner/kontoopplysninger/skjema'),
        period_secs=5,
        failure_threshold=30,
    ),
    links=[
        link('http://127.0.0.1:3000/samarbeidspartner/kontoopplysninger/skjema', 'DSOP bank frontend'),
    ],
    labels=['frontend'],
)
